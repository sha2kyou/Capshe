> **Original project** [realskyrin/capcap](https://github.com/realskyrin/capcap) · Copyright (c) 2026 realskyrin · [MIT license](LICENSE)

<p align="center"><img src="Resources/Assets.xcassets/AppIcon.appiconset/icon_128.png" width="80" alt="" /></p>
<h1 align="center">Capshe</h1>
<p align="center">A macOS menu bar app for screenshots, annotations, and screen recordings.</p>

<p align="center">
  <a href="README.md">简体中文</a> · <a href="README.zh-TW.md">繁體中文</a> · <a href="README.en.md">English</a> ·
  <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <a href="README.fr.md">Français</a> ·
  <a href="README.ru.md">Русский</a> · <a href="README.vi.md">Tiếng Việt</a>
</p>

## Install with Homebrew

Requires macOS 26 or later. Once the release is available in [sha2kyou/tap](https://github.com/sha2kyou/homebrew-tap), run these commands in Terminal.

```bash
brew tap sha2kyou/tap
brew install --cask sha2kyou/tap/capshe
```

## Install the DMG manually

Download the `.dmg` from [Releases](https://github.com/sha2kyou/Capshe/releases), open it, and drag `Capshe.app` into Applications. Open Capshe from there.

If macOS says Apple cannot verify that Capshe is free of malware, check that you downloaded it from this repository and that its SHA-256 matches the corresponding `.dmg.sha256` file. Then go to **System Settings → Privacy & Security → Security** and click **Open Anyway**. Stop if macOS reports that it detected malware.

<details>
<summary>Verified the download? You can also remove the quarantine flag from Capshe in Terminal</summary>

```bash
xattr -dr com.apple.quarantine /Applications/Capshe.app
open /Applications/Capshe.app
```

</details>

## Build and run

Install Xcode 26 or later, then run these commands in Terminal.

```bash
git clone https://github.com/sha2kyou/Capshe.git
cd Capshe
bash scripts/bundle.sh --release
open build/Capshe.app
```

## First launch and permissions

In Capshe’s **Permissions** pane, allow **Screen Recording** for screenshots and **Accessibility** to detect a double tap of `⌘`. Reopen Capshe if prompted. Once both permissions are granted, click **Launch App**.

Microphone access is only needed to record microphone audio. The first time you use a shortcut on selected files in Finder, macOS may ask for Automation access.

## Take your first screenshot

1. Double-tap `⌘`, then click a window or drag to select an area.
2. Use the floating toolbar to add arrows or text, pixelate sensitive details, or [magnify a detail](images/magnifier.png).
3. Double-tap `⌘` again to copy the image, press `⌘S` to save a PNG, or press `Esc` to cancel.

## More ways to use Capshe

- **Record the screen** — Select an area and click Record to save a video as MP4 or GIF.
- **Edit an existing image.** Assign a separate shortcut to **Edit Selected Image** in Settings. Select one image in Finder and press that shortcut to open it in the editor.
- **Keep a reference handy.** Pin a screenshot above other windows or search your history to copy it again.

History is stored on your Mac. When you upload an image, Capshe sends it to the service you choose.

---

[Report an issue](https://github.com/sha2kyou/Capshe/issues) · [Changelog](CHANGELOG.md) · [Agent Tools](capshe-agent-tools/README.md) · [Releases and signing](RELEASING.md)

Third-party licenses · [PermissionFlow](ThirdParty/PermissionFlow/LICENSE)
