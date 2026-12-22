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

仓库使用 Actions secret `SPARKLE_PRIVATE_KEY` 为更新清单和 ZIP 签名。已有密钥的项目无需重复初始化。请保管好登录钥匙串里账号为 `io.github.sha2kyou.capshe` 的原始密钥并安全备份。换机时恢复原密钥，直接替换密钥会导致已安装的客户端拒绝更新。不要把私钥写进源码、本地构建配置或日志。

推送标签后，工作流先在 Linux 上检查密钥格式和版本顺序，再在 macOS 上推导公钥，交给 Xcode 写入主应用的 `SUPublicEDKey`。应用默认自动检查更新，自动下载和安装默认关闭，可在「设置 → 关于」修改。Apple Developer ID 签名和公证需单独配置。

本地构建和手动运行的 Release 工作流在缺少公钥时关闭更新。维护者可以用 Xcode 26 或更高版本构建一次，随后用 Sparkle 自带工具从已有钥匙串读取公钥。

```bash
bash scripts/bundle.sh --debug
build/DerivedData/SourcePackages/artifacts/sparkle/Sparkle/bin/generate_keys --account io.github.sha2kyou.capshe -p
```

将公钥写入 Git 忽略的 `Config/Local.xcconfig`，格式为 `SPARKLE_PUBLIC_ED_KEY = 公钥`。Xcode 和脚本都会读取此文件。也可仅在运行脚本时传入同名环境变量。

## 本地构建

用 Xcode 打开 `Capshe.xcodeproj`，选择共享的 `Capshe` 方案和「我的 Mac」。运行用 Debug，归档用 Release。主应用负责嵌入分享扩展和 Sparkle，扩展无需链接 Sparkle。

- `bash scripts/rebuild-and-open.sh` 构建 Debug，替换并启动 `/Applications/Capshe.app`。
- `bash scripts/bundle.sh --release` 导出 `build/Capshe.app`，检查架构、签名和资源。
- `OPEN_DMG_ON_SUCCESS=0 bash scripts/package-dmg.sh` 在 `dist/` 下生成 DMG 及其 SHA-256 文件。

## 发布稳定版

Capshe 使用年.月.日格式的日期版本号。同一天的补丁版依次追加 .1、.2 等正整数序号。在 `CHANGELOG.md` 中写入对应条目，并更新 `Config/Capshe.xcconfig` 的 `MARKETING_VERSION`。主应用和分享扩展共用该版本号和构建号。将改动合入本仓库后，给要发布的提交打标签。以下命令会正式发布，请替换示例版本号。

```bash
git tag v2026.12.23
git push origin refs/tags/v2026.12.23
```

工作流接受 `vYYYY.M.D` 和 `vYYYY.M.D.N`，版本号必须高于最新公开版本。工作流在搭载 Apple 芯片的 Mac 上用 Xcode 按标签构建。打包脚本检查主程序、分享扩展、Sparkle 和辅助程序的签名及 `arm64` 架构，再生成适用于 macOS 26 及以上版本的 DMG 和 ZIP。

正式发布会将安装文件和更新清单一起上传至 [Capshe Releases](https://github.com/sha2kyou/Capshe/releases)。

- `Capshe-X.Y.Z-macos.dmg` 与 `.dmg.sha256` 用于手动安装和 Homebrew。
- `Capshe-X.Y.Z-macos.zip` 与 `.zip.sha256` 用于 Sparkle 下载更新及手动校验。
- [appcast.xml](https://github.com/sha2kyou/Capshe/releases/latest/download/appcast.xml) 由 Sparkle 官方工具为本次 ZIP 生成。发布前验证清单和 ZIP 签名、应用标识、版本号、文件大小与下载地址。更新清单随 Release 托管，无需单独维护发布仓库或 GitHub Pages。

Sparkle 按 `CFBundleVersion` 比较版本，本地和发布构建都使用日期版本号。仅在历史正式版均无更新清单时初始化 Sparkle。已有清单时必须验证上一份清单的签名，且构建号要与最新公开标签一致。
