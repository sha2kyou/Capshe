# 发布 Capshe

Capshe 的发布仓库是 [sha2kyou/Capshe](https://github.com/sha2kyou/Capshe)。应用和分享扩展分别使用 `io.github.sha2kyou.capshe` 和 `io.github.sha2kyou.capshe.ShareExtension`。安装包为 `Capshe.app`，偏好设置与原版分开保存。

## 首次配置

1. 在仓库的 **Settings → General** 打开 Issues，确保设置页的反馈按钮能打开本仓库的表单。把仓库 About 中的网站设为 `https://github.com/sha2kyou/Capshe/releases`。有管理员权限的账号也可用下面的命令完成这两项设置。
2. 在 [Actions](https://github.com/sha2kyou/Capshe/actions) 确认 Fork 的工作流已启用。手动运行 **Release** 只构建并保存产物，不创建公开版本，也不更新 Homebrew。
3. 默认使用临时签名。要复用签名身份，按 [签名说明](scripts/signing/README.md) 配置本仓库的证书。临时签名和自签名均不包含 Apple 公证。
4. 如需同步 Homebrew，在本仓库配置 Actions secret `HOMEBREW_TAP_TOKEN`，只授予它对 [sha2kyou/homebrew-tap](https://github.com/sha2kyou/homebrew-tap) 的 Contents 读写权限。缺少此项时，GitHub Release 仍会正常发布，Homebrew 步骤会跳过。

```bash
gh repo edit sha2kyou/Capshe --enable-issues --homepage https://github.com/sha2kyou/Capshe/releases
```

## 配置 Sparkle 更新签名

在有 Xcode 26 和已登录 GitHub CLI 的 Mac 上，从仓库根目录运行一次以下脚本。GitHub 账号需要能管理 `sha2kyou/Capshe` 的 Actions Secrets。

```bash
bash scripts/setup-sparkle.sh
```

脚本通过 SwiftPM 取得锁定版本的 Sparkle，使用官方 `generate_keys` 在登录钥匙串中为 `io.github.sha2kyou.capshe` 创建或复用密钥，并将私钥写入本仓库的 `SPARKLE_PRIVATE_KEY`。已经配置时会跳过。请保管好钥匙串中的密钥并安全备份，不要在聊天、构建日志或仓库中粘贴私钥。换机时请恢复原密钥，随意更换会导致已安装的客户端拒绝更新。

推送标签后，工作流先在 Linux 上检查更新签名配置，再申请 macOS 构建机。正式包会在代码签名前写入对应的 `SUPublicEDKey`。应用的自动检查默认开启，自动下载和安装默认关闭。用户可以在「设置 → 关于」修改。Sparkle 签名用于验证更新来源，Apple Developer ID 签名和公证仍需单独配置。

本地构建和手动试跑默认不启用更新。需要在本机使用已配置的公钥时，可在运行构建脚本前设置环境变量。

```bash
export SPARKLE_PUBLIC_ED_KEY="$(.build/artifacts/sparkle/Sparkle/bin/generate_keys --account io.github.sha2kyou.capshe -p)"
```

## 发布稳定版

Capshe 使用年.月.日格式的日期版本号。先在 `CHANGELOG.md` 中写入对应条目，例如 `## [2026.12.22] - 2026-12-22`，并同步更新 `Capshe/App/Info.plist` 和 `CapsheShareExtension/Info.plist` 中的 `CFBundleShortVersionString`。将改动合入本仓库后，给要发布的提交打标签。以下命令会正式发布，请替换示例版本号。

```bash
git tag v2026.12.22
git push origin refs/tags/v2026.12.22
```

工作流接受 `vX.Y.Z` 和 `release-vX.Y.Z`。同一个版本只推送一种标签。工作流根据标签设置版本号，并在搭载 Apple 芯片的 Mac 上运行测试。打包脚本会检查签名后的主程序和分享扩展，确认两者都只包含 `arm64` 架构后，再生成适用于 macOS 26 及以上版本的 DMG 和 ZIP。

正式发布会将安装文件和更新清单一起上传至 [Capshe Releases](https://github.com/sha2kyou/Capshe/releases)。

- `Capshe-X.Y.Z-macos.dmg` 与 `.dmg.sha256` 用于手动安装和 Homebrew。
- `Capshe-X.Y.Z-macos.zip` 与 `.zip.sha256` 保持原文件名，供已安装的 v2026.12.22 发现并升级到首个 Sparkle 版本。
- [appcast.xml](https://github.com/sha2kyou/Capshe/releases/latest/download/appcast.xml) 由 Sparkle 官方工具为本次 ZIP 生成。发布前验证清单和 ZIP 签名、应用标识、版本号、文件大小与下载地址。更新清单随 Release 托管，无需单独维护发布仓库或 GitHub Pages。

Sparkle 用工作流的运行编号作为构建号。首次迁移请使用比已发布版本更高的日期标签。后续发版要保持构建号递增，工作流会校验上一份在线清单的签名和构建号。
