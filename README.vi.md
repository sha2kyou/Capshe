> **Dự án gốc** [realskyrin/capcap](https://github.com/realskyrin/capcap) · Copyright (c) 2026 realskyrin · [Giấy phép MIT](LICENSE)

<p align="center"><img src="Resources/Assets.xcassets/AppIcon.appiconset/icon_128.png" width="80" alt="" /></p>
<h1 align="center">Capshe</h1>
<p align="center">Ứng dụng trên thanh menu macOS để chụp, chú thích và quay màn hình.</p>

<p align="center">
  <a href="README.md">简体中文</a> · <a href="README.zh-TW.md">繁體中文</a> · <a href="README.en.md">English</a> ·
  <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <a href="README.fr.md">Français</a> ·
  <a href="README.ru.md">Русский</a> · <a href="README.vi.md">Tiếng Việt</a>
</p>

## Cài đặt bằng Homebrew

Cần macOS 26 trở lên. Sau khi bản phát hành có trên [sha2kyou/tap](https://github.com/sha2kyou/homebrew-tap), hãy chạy các lệnh sau trong Terminal.

```bash
brew tap sha2kyou/tap
brew install --cask sha2kyou/tap/capshe
```

## Cài đặt thủ công bằng DMG

Tải tệp `.dmg` từ [Releases](https://github.com/sha2kyou/Capshe/releases), mở tệp rồi kéo `Capshe.app` vào thư mục Ứng dụng. Mở Capshe từ thư mục này.

Nếu Apple không thể xác minh Capshe có chứa phần mềm độc hại hay không, hãy kiểm tra xem tệp có đến từ kho này và mã SHA-256 có khớp với tệp `.dmg.sha256` cùng phiên bản hay không. Nếu khớp, vào **Cài đặt hệ thống → Quyền riêng tư & Bảo mật → Bảo mật** rồi chọn **Vẫn mở**. Dừng cài đặt nếu macOS phát hiện phần mềm độc hại.

<details>
<summary>Gỡ thuộc tính cách ly của Capshe trong Terminal sau khi xác minh tệp</summary>

```bash
xattr -dr com.apple.quarantine /Applications/Capshe.app
open /Applications/Capshe.app
```

</details>

## Biên dịch và chạy từ mã nguồn

Cài đặt Xcode 26 trở lên rồi chạy các lệnh sau trong Terminal.

```bash
git clone https://github.com/sha2kyou/Capshe.git
cd Capshe
bash scripts/bundle.sh --release
open build/Capshe.app
```

## Lần đầu mở ứng dụng và cấp quyền

Trong mục **Quyền** của Capshe, bật **Ghi màn hình** để chụp màn hình và **Trợ năng** để nhận biết khi bạn nhấn `⌘` hai lần. Mở lại Capshe nếu được yêu cầu. Khi đã cấp cả hai quyền, bấm **Mở ứng dụng**.

Chỉ cần quyền truy cập mic khi ghi âm từ mic. macOS có thể yêu cầu quyền Tự động hóa khi bạn dùng phím tắt lần đầu với các tệp đã chọn trong Finder.

## Chụp ảnh màn hình đầu tiên

1. Nhấn `⌘` hai lần liên tiếp, rồi bấm vào một cửa sổ hoặc kéo chuột để chọn một vùng.
2. Dùng thanh công cụ nổi để thêm mũi tên, chèn chữ, làm mờ bằng hiệu ứng khảm hoặc dùng [kính lúp](images/magnifier.png) để phóng to chi tiết.
3. Nhấn `⌘` hai lần nữa để sao chép ảnh vào bảng nhớ tạm, `⌘S` để lưu dưới dạng PNG hoặc `Esc` để hủy.

## Các cách sử dụng khác

- **Quay màn hình** — Chọn một vùng và nhấn nút quay để lưu video dưới dạng MP4 hoặc GIF.
- **Chỉnh sửa ảnh có sẵn.** Trong phần cài đặt, gán phím tắt riêng cho mục **Chỉnh sửa ảnh đã chọn**. Chọn một ảnh trong Finder rồi nhấn phím tắt đó để mở trình chỉnh sửa.
- **Xem lại và sử dụng ảnh.** Ghim ảnh chụp lên trên các cửa sổ khác hoặc tìm trong lịch sử để sao chép lại.

Lịch sử được lưu trên máy Mac. Khi bạn tải ảnh lên, Capshe gửi ảnh đến dịch vụ bạn chọn.

---

[Báo lỗi](https://github.com/sha2kyou/Capshe/issues) · [Nhật ký thay đổi](CHANGELOG.md) · [Agent Tools](capshe-agent-tools/README.md) · [Phát hành và ký ứng dụng](RELEASING.md)

Giấy phép bên thứ ba · [PermissionFlow](ThirdParty/PermissionFlow/LICENSE)
