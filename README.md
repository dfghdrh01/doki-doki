# doki doki

Web làm đề trắc nghiệm trực tuyến theo phong cách Azota, dùng **Supabase** cho tài khoản giáo viên / học sinh.

- Trang web: https://dfghdrh01.github.io/doki-doki/
- Hướng dẫn copy SQL tạo bảng: https://dfghdrh01.github.io/doki-doki/sql.html
- SQL gốc: [`supabase/schema.sql`](supabase/schema.sql)

## Tính năng
- Đăng ký / đăng nhập bằng email, chọn vai trò **Học sinh** hoặc **Giáo viên**.
- Giáo viên: tạo đề trắc nghiệm (4 đáp án, chọn đáp án đúng, giải thích), xem bài nộp và điểm của học sinh, xoá đề.
- Học sinh: làm đề của giáo viên (lưu trên Supabase), làm 3 đề mẫu, chấm điểm tự động, xem lời giải, lịch sử làm bài.
- Giao diện responsive cho điện thoại; toàn bộ web là một file `index.html` duy nhất.

## Ghi chú kỹ thuật
- Project Supabase: `aytsefcbefjwddwstsrt` (dùng anon/publishable key trong `index.html`).
- Bảng: `profiles` (vai trò), `exams` (đề, câu hỏi dạng JSONB), `submissions` (bài nộp).
- RLS: học sinh chỉ thấy đề đã xuất bản, chỉ xem/nộp bài của mình; giáo viên chỉ quản lý đề và bài nộp của đề mình.
- Cần tắt **Confirm email** trong Supabase Auth → Email để đăng ký xong đăng nhập được ngay.
