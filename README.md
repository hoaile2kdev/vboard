# VBoard (Telex & VNI · Unicode · macOS arm64)

Bộ gõ tiếng Việt tối giản cho **macOS Apple Silicon (`arm64`)**, được rút gọn từ mã nguồn XKey để chỉ giữ lại phần lõi gọn nhẹ, 0 dependency ngoài, và build trực tiếp bằng **Command Line Tools** (không cần cài Xcode.app).

## Tính năng giữ lại

- **Kiểu gõ**: **Telex** (`aa→â`, `aw→ă`, `ee→ê`, `oo→ô`, `ow→ơ`, `uw→ư`, `dd→đ`, `[`/`]` → `ơ`/`ư`, `s/f/r/x/j/z`, bỏ dấu tự do) và **VNI** (`1–5` dấu thanh, `6` `â/ê/ô`, `7` `ơ/ư`, `8` `ă`, `9` `đ`, `0` xoá dấu) — chuyển nhanh 1 click trên Menu Bar.
- **Bảng mã**: Unicode dựng sẵn (UTF-8 NFC).
- **Bỏ dấu kiểu mới / kiểu cũ**: `oà, uý` hoặc `òa, úy`.
- **Tự khôi phục từ tiếng Anh / sai chính tả**: tự giữ nguyên các từ tiếng Anh phổ biến (`windows`, `software`, `swift`, `import`, `browser`...).
- **Hoàn tác bỏ dấu bằng `Esc`** & **Backspace quay lại từ trước**.
- **Đổi phím tắt bật/tắt Việt/Anh**: hỗ trợ tổ hợp phím thường (`⌘⇧V`, `⌃Space`, `⌥Z`...) và modifier-only (`⌃⇧`, `Fn`).
- **Loại trừ ứng dụng**: tick nhanh ngay trên Menu Bar cho app đang mở, hoặc quản lý danh sách ứng dụng loại trừ (vẫn cho phép gõ tiếng Việt trong Spotlight/Raycast).
- **Tương thích tốt các app macOS**: Chrome/Safari/Firefox/Arc address bar, Spotlight/Raycast, Terminal/iTerm/Ghostty/VS Code, JetBrains, Google Docs/Sheets.
- **Khởi động cùng macOS** (`SMAppService`).

## Tải về & Cài đặt nhanh (macOS Apple Silicon `arm64`)

- Tải trực tiếp file cài đặt: [`Release/VBoard-1.0.0-arm64.dmg`](Release/VBoard-1.0.0-arm64.dmg)
- Mở file `.dmg` và kéo `VBoard.app` vào thư mục **Applications**.
- Vì bản build dùng ad-hoc signing (chưa Notarize với Apple), lần đầu mở hãy chạy lệnh sau trong Terminal để gỡ quarantine:
  ```bash
  xattr -cr /Applications/VBoard.app
  ```
- Mở **VBoard**, vào **System Settings → Privacy & Security → Accessibility** và bật quyền cho **VBoard**.

## Build & Test (không cần Xcode.app)

Yêu cầu: macOS 14+ (`arm64`) và Apple Command Line Tools (`xcode-select --install`).

```bash
# Chạy unit tests (Swift Testing)
swift test --arch arm64

# Build bản Release -> ./Release/VBoard.app
./build_arm64.sh

# Hoặc build + copy thẳng vào /Applications/VBoard.app
./build_arm64.sh --install
```

## Cấp quyền Accessibility

Lần đầu mở `VBoard.app`, vào **System Settings → Privacy & Security → Accessibility** và bật quyền cho **VBoard**.
