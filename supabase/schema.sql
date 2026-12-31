-- ============================================================
-- doki doki – Supabase schema (chạy 1 lần trong SQL Editor)
-- ============================================================

create extension if not exists pgcrypto;

-- 1) Hồ sơ người dùng (vai trò giáo viên / học sinh)
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null default '',
  role text not null default 'student' check (role in ('teacher', 'student')),
  created_at timestamptz not null default now()
);

-- 2) Đề kiểm tra do giáo viên tạo
create table if not exists public.exams (
  id uuid primary key default gen_random_uuid(),
  teacher_id uuid not null references public.profiles(id) on delete cascade,
  title text not null,
  subject text not null default 'Khác',
  duration_seconds integer not null check (duration_seconds between 60 and 86400),
  questions jsonb not null check (jsonb_typeof(questions) = 'array' and jsonb_array_length(questions) > 0),
  published boolean not null default true,
  created_at timestamptz not null default now()
);

-- 3) Bài nộp của học sinh
create table if not exists public.submissions (
  id uuid primary key default gen_random_uuid(),
  exam_id uuid not null references public.exams(id) on delete cascade,
  student_id uuid not null references public.profiles(id) on delete cascade,
  answers jsonb not null default '[]'::jsonb,
  correct integer not null default 0,
  total integer not null default 0,
  score numeric(4, 1) not null default 0,
  elapsed integer not null default 0,
  created_at timestamptz not null default now()
);

-- Cài đặt đề (đảo câu/đáp án, xem đáp án, làm lại, hạn nộp)
alter table public.exams
  add column if not exists shuffle_questions boolean not null default false,
  add column if not exists shuffle_options boolean not null default false,
  add column if not exists show_answers boolean default true,
  add column if not exists allow_retry boolean default true,
  add column if not exists due_at timestamptz;

-- Lưu thứ tự câu/đáp án đã đảo của từng bài nộp để xem lại bài làm
alter table public.submissions
  add column if not exists question_order jsonb not null default '[]'::jsonb,
  add column if not exists option_orders jsonb not null default '[]'::jsonb;

create index if not exists exams_teacher_idx on public.exams (teacher_id);
create index if not exists submissions_exam_idx on public.submissions (exam_id);
create index if not exists submissions_student_idx on public.submissions (student_id);

-- 4) Tự tạo hồ sơ khi đăng ký tài khoản
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_role text := coalesce(new.raw_user_meta_data->>'role', 'student');
  v_name text := coalesce(
    nullif(new.raw_user_meta_data->>'full_name', ''),
    split_part(coalesce(new.email, ''), '@', 1)
  );
begin
  if v_role not in ('teacher', 'student') then
    v_role := 'student';
  end if;
  insert into public.profiles (id, full_name, role)
  values (new.id, v_name, v_role)
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
after insert on auth.users
for each row execute function public.handle_new_user();

-- 5) Bổ sung hồ sơ cho tài khoản đã tồn tại trước đó (nếu có)
insert into public.profiles (id, full_name, role)
select
  id,
  coalesce(nullif(raw_user_meta_data->>'full_name', ''), split_part(coalesce(email, ''), '@', 1)),
  case when raw_user_meta_data->>'role' = 'teacher' then 'teacher' else 'student' end
from auth.users
on conflict (id) do nothing;

-- 6) Phân quyền (RLS)
alter table public.profiles enable row level security;
alter table public.exams enable row level security;
alter table public.submissions enable row level security;

grant select, insert, update, delete on public.profiles to authenticated;
grant select, insert, update, delete on public.exams to authenticated;
grant select, insert, delete on public.submissions to authenticated;

-- profiles: đọc tất cả (hiển thị tên), chỉ sửa hồ sơ của mình
drop policy if exists "profiles_select_authenticated" on public.profiles;
create policy "profiles_select_authenticated"
  on public.profiles for select
  to authenticated using (true);

drop policy if exists "profiles_insert_own" on public.profiles;
create policy "profiles_insert_own"
  on public.profiles for insert
  to authenticated with check (id = auth.uid());

drop policy if exists "profiles_update_own" on public.profiles;
create policy "profiles_update_own"
  on public.profiles for update
  to authenticated using (id = auth.uid()) with check (id = auth.uid());

-- exams: học sinh xem đề đã xuất bản; giáo viên xem/sửa/xoá đề của mình
drop policy if exists "exams_select" on public.exams;
create policy "exams_select"
  on public.exams for select
  to authenticated using (published or teacher_id = auth.uid());

drop policy if exists "exams_insert_teacher" on public.exams;
create policy "exams_insert_teacher"
  on public.exams for insert
  to authenticated with check (
    teacher_id = auth.uid()
    and exists (
      select 1 from public.profiles p
      where p.id = auth.uid() and p.role = 'teacher'
    )
  );

drop policy if exists "exams_update_own" on public.exams;
create policy "exams_update_own"
  on public.exams for update
  to authenticated using (teacher_id = auth.uid()) with check (teacher_id = auth.uid());

drop policy if exists "exams_delete_own" on public.exams;
create policy "exams_delete_own"
  on public.exams for delete
  to authenticated using (teacher_id = auth.uid());

-- submissions: học sinh nộp bài và xem bài của mình; giáo viên xem bài nộp của đề mình
drop policy if exists "submissions_select" on public.submissions;
create policy "submissions_select"
  on public.submissions for select
  to authenticated using (
    student_id = auth.uid()
    or exists (
      select 1 from public.exams e
      where e.id = submissions.exam_id and e.teacher_id = auth.uid()
    )
  );

-- Hàm kiểm tra học sinh còn được nộp bài không (security definer để tránh đệ quy RLS)
create or replace function public.can_submit_exam(p_exam_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.exams e
    where e.id = p_exam_id
      and e.published = true
      and (
        coalesce(e.allow_retry, true) = true
        or not exists (
          select 1 from public.submissions s2
          where s2.exam_id = e.id and s2.student_id = auth.uid()
        )
      )
  );
$$;

revoke all on function public.can_submit_exam(uuid) from public;
grant execute on function public.can_submit_exam(uuid) to authenticated;

drop policy if exists "submissions_insert_student" on public.submissions;
create policy "submissions_insert_student"
  on public.submissions for insert
  to authenticated with check (
    student_id = auth.uid()
    and exists (
      select 1 from public.profiles p
      where p.id = auth.uid() and p.role = 'student'
    )
    and public.can_submit_exam(submissions.exam_id)
  );
