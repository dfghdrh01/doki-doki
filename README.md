# doki doki

Web làm đề trắc nghiệm trực tuyến theo phong cách Azota, dùng **Supabase** cho tài khoản giáo viên / học sinh.

- Trang web: https://dfghdrh01.github.io/doki-doki/
- Trang copy SQL tạo bảng: https://dfghdrh01.github.io/doki-doki/sql.html
- SQL gốc: [`supabase/schema.sql`](supabase/schema.sql)

## Tính năng
- Đăng ký / đăng nhập bằng email, chọn vai trò **Học sinh** hoặc **Giáo viên**.
- Giáo viên: tạo đề trắc nghiệm (4 đáp án, chọn đáp án đúng, giải thích), tuỳ chọn:
  - **Đảo đề**: đảo thứ tự câu hỏi / đáp án cho mỗi học sinh.
  - **Cho xem đáp án sau khi nộp** (bật/tắt).
  - **Cho làm lại** hoặc chỉ **làm 1 lần** (chặn ở máy chủ bằng RLS).
  - **Hạn nộp** (hết hạn thì học sinh không làm được).
  - Xem **bài nộp**, điểm trung bình, **xem chi tiết bài làm** của từng học sinh; xoá đề.
- Học sinh: làm đề của giáo viên (lưu trên Supabase), làm 3 đề mẫu, chấm điểm tự động, xem lời giải, **lịch sử làm bài** kèm nút “Xem bài” để xem lại bài đã nộp.
- Giao diện responsive cho điện thoại; toàn bộ web là một file `index.html` duy nhất.

## Ghi chú kỹ thuật
- Project Supabase: `aytsefcbefjwddwstsrt` (anon/publishable key nằm trong `index.html`).
- Bảng: `profiles` (vai trò), `exams` (đề + cài đặt đảo đề/hạn nộp…), `submissions` (bài nộp + thứ tự câu/đáp án đã đảo để xem lại).
- RLS: học sinh chỉ thấy đề đã xuất bản, chỉ xem/nộp bài của mình; giáo viên chỉ quản lý đề và bài nộp của đề mình; hàm `can_submit_exam` chặn làm lại quá số lần.
- Cần tắt **Confirm email** trong Supabase Auth → Email để đăng ký xong đăng nhập được ngay.
