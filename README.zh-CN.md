> **原项目** [realskyrin/capcap](https://github.com/realskyrin/capcap) · Copyright (c) 2026 realskyrin · [MIT 许可证](LICENSE)

<p align="center"><img src="Resources/Assets.xcassets/AppIcon.appiconset/icon_128.png" width="80" alt="" /></p>
<h1 align="center">Capshe</h1>
<p align="center">macOS 菜单栏截图工具，支持标注、长截图和录屏。</p>

<p align="center">
  <a href="README.md">简体中文</a> · <a href="README.zh-TW.md">繁體中文</a> · <a href="README.en.md">English</a> ·
  <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <a href="README.fr.md">Français</a> ·
  <a href="README.ru.md">Русский</a> · <a href="README.vi.md">Tiếng Việt</a>
</p>

## 从源码运行

Capshe 支持 macOS 14 及以上版本。安装 Xcode 后，打开「终端」运行以下命令。

```bash
git clone https://github.com/sha2kyou/Capshe.git
cd Capshe
bash scripts/bundle.sh --release
open build/Capshe.app
```

首次启动时，按提示为 Capshe 开启「屏幕录制」和「辅助功能」权限。前者用于截取屏幕，后者用于检测连续两次按下 `⌘` 的操作。

## 截取第一张图

1. 连按两次 `⌘`，点选一个窗口或拖动鼠标框选区域。
2. 用浮动工具栏添加箭头或文字，给敏感信息打上马赛克，或用[放大镜](images/magnifier.png)突出细节。
3. 再连按两次 `⌘` 复制到剪贴板，按 `⌘S` 保存为 PNG，或按 `Esc` 取消。

## 更多用法

- **长截图与录屏**　框选区域后，开启长截图，滚动页面时就能预览拼接结果。也可以把选区录制为 MP4 或 GIF。
- **编辑已有图片**　在设置里为「编辑选中图片」单独指定快捷键。在 Finder 中选中一张图片，按这个快捷键即可编辑。
- **钉图与历史记录**　把截图固定在其他窗口上方，方便对照。需要再次复制时，可以在历史记录里搜索。

Capshe 在本机保存历史记录，也可以用 Apple Vision 在本机识别文字。使用在线文字识别、在线翻译或图床时，Capshe 会将图片或文字发送给你选择的服务。

---

[反馈问题](https://github.com/sha2kyou/Capshe/issues) · [更新日志](CHANGELOG.md) · [Agent Tools](capshe-agent-tools/README.md) · [发布与签名](RELEASING.md)

第三方许可 · [PermissionFlow](ThirdParty/PermissionFlow/LICENSE) · [ScrollSnap](ThirdParty/ScrollSnap/LICENSE) ([改编说明](ThirdParty/ScrollSnap/README.md))
