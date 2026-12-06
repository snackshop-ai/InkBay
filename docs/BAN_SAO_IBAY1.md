# Bản sao InkBay tại Ibay1

Bản sao 1:1 của dự án tại `C:\Users\KENDY\Summer\doctruyen`, tạo ngày 2026-11-30:
8.080 tệp / 215.820.822 byte, giữ nguyên `.git`, `.godot`, `.summer`, tệp ẩn và toàn bộ `node_modules` của `webapp/exam`.

## Khác biệt so với bản gốc (có chủ đích)

1. `project.godot` thêm hai dòng trong `[application]`:
   `config/use_custom_user_dir=true` và `config/custom_user_dir_name="InkBay-Ibay1"`.
   Nhờ vậy dữ liệu lưu của bản sao nằm ở `%APPDATA%\InkBay-Ibay1`, tách hẳn khỏi
   `%APPDATA%\Godot\app_userdata\InkBay` của bản gốc. Dữ liệu hiện có của bản gốc đã
   được sao sang thư mục mới nên bản sao mở ra đúng trạng thái cũ.
2. `.summer/local/.project_path` trỏ về `C:/Users/KENDY/OneDrive/Desktop/Ibay1`.
3. `.godot/summer_verify/*/results.json`: đường dẫn ảnh chụp của các lần kiểm thử cũ
   được cập nhật sang thư mục mới (chỉ là lịch sử kiểm thử, không tham gia khi chạy).

## Chạy ứng dụng

- Mở thư mục này bằng Summer Engine, hoặc:
  `& "$env:LOCALAPPDATA\SummerEngine\current\Summer.exe" --path "C:\Users\KENDY\OneDrive\Desktop\Ibay1"`

## Kiểm thử logic (headless)

`& "$env:LOCALAPPDATA\SummerEngine\current\Summer.exe" --headless --path "C:\Users\KENDY\OneDrive\Desktop\Ibay1" -s res://tests/run_comic_smoke.gd`

Kết quả tại chỗ: 29/29 bộ kiểm thử đạt, `SMOKE_SUITES_FAILED=0`.

## Ghi chú

- `tools/_*.txt` là nhật ký lệnh cũ, trong đó có chuỗi đường dẫn của bản gốc; không có
  mã nào đọc các tệp này khi chạy.
- `project.godot.bak` vẫn là bản cũ; nếu khôi phục nó, phải thêm lại hai dòng user dir ở trên.
- `webapp/exam` cần Node.js để build lại; máy này không cài Node (bản gốc cũng vậy).
  Bản build tĩnh `webapp/exam/dist` và `webapp/dist` đã có sẵn.
- Thư mục nằm trong OneDrive nên sẽ đồng bộ ~216 MB; nên để bộ tệp này "Always keep on this device".