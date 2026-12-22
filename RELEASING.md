# 发布 Capshe

Capshe 的发布仓库是 [sha2kyou/Capshe](https://github.com/sha2kyou/Capshe)。应用和分享扩展分别使用 `io.github.sha2kyou.capshe` 和 `io.github.sha2kyou.capshe.ShareExtension`。安装包为 `Capshe.app`，偏好设置和历史记录与原版分开保存。

## 首次配置

1. 在仓库的 **Settings → General** 打开 Issues，确保设置页的反馈按钮能打开本仓库的表单。把仓库 About 中的网站设为 `https://github.com/sha2kyou/Capshe/releases`。有管理员权限的账号也可用下面的命令完成这两项设置。
2. 在 [Actions](https://github.com/sha2kyou/Capshe/actions) 确认 Fork 的工作流已启用。手动运行 **Release** 只构建并保存产物，不创建公开版本，也不更新 Homebrew。
3. 默认使用临时签名。要复用签名身份，按 [签名说明](scripts/signing/README.md) 配置本仓库的证书。临时签名和自签名均不包含 Apple 公证。
4. 如需同步 Homebrew，在本仓库配置 Actions secret `HOMEBREW_TAP_TOKEN`，只授予它对 [sha2kyou/homebrew-tap](https://github.com/sha2kyou/homebrew-tap) 的 Contents 读写权限。缺少此项时，GitHub Release 仍会正常发布，Homebrew 步骤会跳过。

```bash
gh repo edit sha2kyou/Capshe --enable-issues --homepage https://github.com/sha2kyou/Capshe/releases
```

## 发布稳定版

Capshe 使用年.月.日格式的日期版本号。先在 `CHANGELOG.md` 中写入对应条目，例如 `## [2026.12.22] - 2026-12-22`，并同步更新 `Capshe/App/Info.plist` 和 `CapsheShareExtension/Info.plist` 中的 `CFBundleShortVersionString`。将改动合入本仓库后，给要发布的提交打标签。以下命令会正式发布，请替换示例版本号。

```bash
git tag v2026.12.22
git push origin refs/tags/v2026.12.22
```

工作流接受 `vX.Y.Z` 和 `release-vX.Y.Z`。同一个版本只推送一种标签。工作流根据标签设置版本号，并在搭载 Apple 芯片的 Mac 上运行测试。打包脚本会检查签名后的主程序和分享扩展，确认两者都只包含 `arm64` 架构后，再生成适用于 macOS 26 及以上版本的 DMG 和 ZIP。

在 [Releases](https://github.com/sha2kyou/Capshe/releases) 中应能看到 `Capshe-X.Y.Z-macos.dmg`、`Capshe-X.Y.Z-macos.zip` 和两个对应的 `.sha256` 文件。应用内更新使用 ZIP 和同名校验文件，缺少文件会打开该版本的发布页。Homebrew 使用 DMG 和它的 SHA-256，首次同步成功后即可运行 `brew install --cask sha2kyou/tap/capshe`。
