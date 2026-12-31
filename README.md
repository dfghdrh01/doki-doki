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
- **Đổi vai trò**: nút “⇄ Đổi vai trò” trên thanh trên cùng cho phép chuyển qua lại Giáo viên ↔ Học sinh (lưu vào bảng `profiles`); đề đã tạo / bài đã nộp vẫn giữ nguyên.
- **Chia sẻ đề**: giáo viên bấm “🔗 Chia sẻ” để copy link dạng `?exam=<id>`; ai có link đều làm được, kể cả không đăng nhập (dùng Supabase anonymous sign-in — cần bật **Anonymous sign-ins** trong Authentication → Providers; khách nhập tên hoặc để “Ẩn danh”), bài nộp hiện trong danh sách bài nộp của giáo viên.
- Giao diện responsive cho điện thoại; toàn bộ web là một file `index.html` duy nhất.

## Ghi chú kỹ thuật
- Project Supabase: `aytsefcbefjwddwstsrt` (anon/publishable key nằm trong `index.html`).
- Bảng: `profiles` (vai trò), `exams` (đề + cài đặt đảo đề/hạn nộp…), `submissions` (bài nộp + thứ tự câu/đáp án đã đảo để xem lại).
- RLS: học sinh chỉ thấy đề đã xuất bản, chỉ xem/nộp bài của mình; giáo viên chỉ quản lý đề và bài nộp của đề mình; hàm `can_submit_exam` chặn làm lại quá số lần.
- Cần tắt **Confirm email** trong Supabase Auth → Email để đăng ký xong đăng nhập được ngay.


## Nhập đề từ file (dành cho giáo viên)
Trong màn hình “Tạo đề mới”, bấm **Chọn file** hoặc kéo thả file vào khung “Nhập câu hỏi từ file”.

- Đọc được: Word `.docx`, Excel `.xlsx/.xls/.ods`, PowerPoint `.pptx`, PDF có chữ, CSV/TSV, TXT/MD, JSON, HTML, RTF, ODT/ODP.
- File ảnh/âm thanh/video, `.doc` cũ, file nén… sẽ báo chưa đọc được (nhập tay hoặc chuyển sang `.docx`).
- File chữ nên viết theo dạng:

```
Câu 1: Nội dung câu hỏi?
A. Đáp án A
B. Đáp án B
C. Đáp án C
D. Đáp án D
Đáp án: B
Giải thích: ...
```

- File Excel/CSV: cột `Câu hỏi, A, B, C, D, Đáp án, Giải thích` (có header) hoặc hàng `câu hỏi, A, B, C, D, đáp án, giải thích`.
- File JSON: `[{"text":"...","options":["A1","A2","A3","A4"],"answer":1,"explain":"..."}]`.
- Thư viện đọc Word/Excel/PDF (JSZip, SheetJS, pdf.js) được tải từ CDN khi cần.
