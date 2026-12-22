> **原项目** [realskyrin/capcap](https://github.com/realskyrin/capcap) · Copyright (c) 2026 realskyrin · [MIT 许可证](LICENSE)

<p align="center"><img src="Resources/Assets.xcassets/AppIcon.appiconset/icon_128.png" width="80" alt="" /></p>
<h1 align="center">Capshe</h1>
<p align="center">macOS 菜单栏截图工具，支持标注和录屏。</p>

<p align="center">
  <a href="README.md">简体中文</a> · <a href="README.zh-TW.md">繁體中文</a> · <a href="README.en.md">English</a> ·
  <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <a href="README.fr.md">Français</a> ·
  <a href="README.ru.md">Русский</a> · <a href="README.vi.md">Tiếng Việt</a>
</p>

仅支持搭载 Apple 芯片并运行 macOS 26 或更高版本的 Mac。

## 使用 Homebrew 安装

新版同步到 [sha2kyou/tap](https://github.com/sha2kyou/homebrew-tap) 后，即可在终端运行以下命令。

```bash
brew tap sha2kyou/tap
brew install --cask sha2kyou/tap/capshe
```

## 手动安装 DMG

从 [Releases](https://github.com/sha2kyou/Capshe/releases) 下载 `.dmg`，打开后将 `Capshe.app` 拖入「应用程序」，再从那里打开。

如果 macOS 提示「Apple 无法验证 Capshe 是否包含恶意软件」，先确认安装包来自本仓库且 SHA-256 与同版 `.dmg.sha256` 一致。然后前往「系统设置」→「隐私与安全性」，在「安全性」下点「仍要打开」。若系统明确检测到恶意软件，请停止安装。

<details>
<summary>已核对安装包？也可在终端移除 Capshe 的隔离标记</summary>

```bash
xattr -dr com.apple.quarantine /Applications/Capshe.app
open /Applications/Capshe.app
```

</details>

## 从源码运行

用 Xcode 26 或更高版本打开 `Capshe.xcodeproj`，选择 `Capshe` 方案和「我的 Mac」，按 `⌘R` 运行。也可以在终端构建并打开 Release 版本。

```bash
git clone https://github.com/sha2kyou/Capshe.git
cd Capshe
bash scripts/bundle.sh --release
open build/Capshe.app
```

## 首次启动与权限

打开 Capshe 即可运行，关闭设置窗口后仍会在后台运行。在「权限」页开启「屏幕录制」和「辅助功能」，分别用于截图和检测双击 `⌘`。如果 macOS 提示重新打开 Capshe，请按提示操作。

仅在录制麦克风声音时需要麦克风权限。首次用快捷键处理访达中选中的文件时，系统可能会请求「自动化」权限。

## 截取第一张图

1. 连按两次 `⌘`，点选一个窗口或拖动鼠标框选区域。
2. 用浮动工具栏添加箭头或文字，给敏感信息打上马赛克，或用[放大镜](images/magnifier.png)突出细节。
3. 再连按两次 `⌘` 复制到剪贴板，按 `⌘S` 保存为 PNG，或按 `Esc` 取消。

## 更多用法

- **录屏**　框选区域后点击录制按钮，可将录屏保存为 MP4 或 GIF。
- **编辑已有图片**　在设置里为「编辑选中图片」单独指定快捷键。在 Finder 中选中一张图片，按这个快捷键即可编辑。
- **钉图**　把截图固定在其他窗口上方，方便对照。

使用图床时，Capshe 会把图片上传到你选择的服务。

---

[反馈问题](https://github.com/sha2kyou/Capshe/issues) · [更新日志](CHANGELOG.md) · [Agent Tools](capshe-agent-tools/README.md) · [发布与签名](RELEASING.md)
