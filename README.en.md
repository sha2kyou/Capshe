> **Original project** [realskyrin/capcap](https://github.com/realskyrin/capcap) · Copyright (c) 2026 realskyrin · [MIT license](LICENSE)

<p align="center"><img src="Resources/Assets.xcassets/AppIcon.appiconset/icon_128.png" width="80" alt="" /></p>
<h1 align="center">Capshe</h1>
<p align="center">A macOS menu bar app for screenshots, annotations, scrolling captures, and screen recordings.</p>

<p align="center">
  <a href="README.md">简体中文</a> · <a href="README.zh-TW.md">繁體中文</a> · <a href="README.en.md">English</a> ·
  <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <a href="README.fr.md">Français</a> ·
  <a href="README.ru.md">Русский</a> · <a href="README.vi.md">Tiếng Việt</a>
</p>

## Build and run

On a Mac running macOS 14 or later with Xcode installed, run these commands in Terminal.

```bash
git clone https://github.com/sha2kyou/Capshe.git
cd Capshe
bash scripts/bundle.sh --release
open build/Capshe.app
```

On first launch, grant Capshe **Screen Recording** to capture the screen and **Accessibility** to detect a double tap of `⌘`.

## Take your first screenshot

1. Double-tap `⌘`, then click a window or drag to select an area.
2. Use the floating toolbar to add arrows or text, pixelate sensitive details, or [magnify a detail](images/magnifier.png).
3. Double-tap `⌘` again to copy the image, press `⌘S` to save a PNG, or press `Esc` to cancel.

## More ways to use Capshe

- **Capture a long page or record a clip.** Select an area and start a scrolling capture to preview the stitched image as you scroll. You can also record the area as MP4 or GIF.
- **Edit an existing image.** Assign a separate shortcut to **Edit Selected Image** in Settings. Select one image in Finder and press that shortcut to open it in the editor.
- **Keep a reference handy.** Pin a screenshot above other windows or search your history to copy it again.

History stays on your Mac. Apple Vision recognizes text locally. When you use online OCR, online translation, or image hosting, Capshe sends the image or text to your chosen service.

---

[Report an issue](https://github.com/sha2kyou/Capshe/issues) · [Changelog](CHANGELOG.md) · [Agent Tools](capshe-agent-tools/README.md) · [Releases and signing](RELEASING.md)

Third-party licenses · [PermissionFlow](ThirdParty/PermissionFlow/LICENSE) · [ScrollSnap](ThirdParty/ScrollSnap/LICENSE) ([Adaptation notes](ThirdParty/ScrollSnap/README.md))
