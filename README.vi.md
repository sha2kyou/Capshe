> **Dự án gốc** [realskyrin/capcap](https://github.com/realskyrin/capcap) · Copyright (c) 2026 realskyrin · [Giấy phép MIT](LICENSE)

<p align="center"><img src="Resources/Assets.xcassets/AppIcon.appiconset/icon_128.png" width="80" alt="" /></p>
<h1 align="center">Capshe</h1>
<p align="center">Ứng dụng trên thanh menu macOS để chụp, chú thích, chụp cuộn và quay màn hình.</p>

<p align="center">
  <a href="README.md">简体中文</a> · <a href="README.zh-TW.md">繁體中文</a> · <a href="README.en.md">English</a> ·
  <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <a href="README.fr.md">Français</a> ·
  <a href="README.ru.md">Русский</a> · <a href="README.vi.md">Tiếng Việt</a>
</p>

## Biên dịch và chạy từ mã nguồn

Bạn cần macOS 14 trở lên và Xcode. Chạy các lệnh sau trong Terminal.

```bash
git clone https://github.com/sha2kyou/Capshe.git
cd Capshe
bash scripts/bundle.sh --release
open build/Capshe.app
```

Khi mở lần đầu, hãy cấp cho Capshe quyền **Ghi màn hình** để chụp màn hình và quyền **Trợ năng** để nhận biết khi bạn nhấn `⌘` hai lần.

## Chụp ảnh màn hình đầu tiên

1. Nhấn `⌘` hai lần liên tiếp, rồi bấm vào một cửa sổ hoặc kéo chuột để chọn một vùng.
2. Dùng thanh công cụ nổi để thêm mũi tên, chèn chữ, làm mờ bằng hiệu ứng khảm hoặc dùng [kính lúp](images/magnifier.png) để phóng to chi tiết.
3. Nhấn `⌘` hai lần nữa để sao chép ảnh vào bảng nhớ tạm, `⌘S` để lưu dưới dạng PNG hoặc `Esc` để hủy.

## Các cách sử dụng khác

- **Chụp cuộn và quay màn hình.** Chọn một vùng và bắt đầu chụp cuộn để xem trước ảnh ghép khi cuộn trang. Bạn cũng có thể quay vùng đã chọn dưới dạng MP4 hoặc GIF.
- **Chỉnh sửa ảnh có sẵn.** Trong phần cài đặt, gán phím tắt riêng cho mục **Chỉnh sửa ảnh đã chọn**. Chọn một ảnh trong Finder rồi nhấn phím tắt đó để mở trình chỉnh sửa.
- **Xem lại và sử dụng ảnh.** Ghim ảnh chụp lên trên các cửa sổ khác hoặc tìm trong lịch sử để sao chép lại.

Lịch sử được lưu trên máy Mac. Apple Vision nhận dạng văn bản ngay trên thiết bị. Khi bạn sử dụng tính năng nhận dạng văn bản trực tuyến, dịch trực tuyến hoặc tải ảnh lên, Capshe sẽ gửi ảnh hoặc văn bản đến dịch vụ bạn chọn.

---

[Báo lỗi](https://github.com/sha2kyou/Capshe/issues) · [Nhật ký thay đổi](CHANGELOG.md) · [Agent Tools](capshe-agent-tools/README.md) · [Phát hành và ký ứng dụng](RELEASING.md)

Giấy phép bên thứ ba · [PermissionFlow](ThirdParty/PermissionFlow/LICENSE) · [ScrollSnap](ThirdParty/ScrollSnap/LICENSE) ([Ghi chú điều chỉnh](ThirdParty/ScrollSnap/README.md))
