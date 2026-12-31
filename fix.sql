-- doki doki fix v2 (policy nộp bài + hàm can_submit_exam)
drop policy if exists "submissions_insert_student" on public.submissions;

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
