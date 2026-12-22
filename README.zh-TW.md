> **原始專案** [realskyrin/capcap](https://github.com/realskyrin/capcap) · Copyright (c) 2026 realskyrin · [MIT 授權條款](LICENSE)

<p align="center"><img src="Resources/Assets.xcassets/AppIcon.appiconset/icon_128.png" width="80" alt="" /></p>
<h1 align="center">Capshe</h1>
<p align="center">macOS 選單列截圖工具，支援標註與螢幕錄製。</p>

<p align="center">
  <a href="README.md">简体中文</a> · <a href="README.zh-TW.md">繁體中文</a> · <a href="README.en.md">English</a> ·
  <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <a href="README.fr.md">Français</a> ·
  <a href="README.ru.md">Русский</a> · <a href="README.vi.md">Tiếng Việt</a>
</p>

僅支援配備 Apple 晶片且執行 macOS 26 或以上版本的 Mac。

## 使用 Homebrew 安裝

新版同步至 [sha2kyou/tap](https://github.com/sha2kyou/homebrew-tap) 後，即可在「終端機」執行以下指令。

```bash
brew tap sha2kyou/tap
brew install --cask sha2kyou/tap/capshe
```

## 手動安裝 DMG

從 [Releases](https://github.com/sha2kyou/Capshe/releases) 下載並打開 `.dmg`，將 `Capshe.app` 拖入「應用程式」後再從該處開啟。

若 macOS 提示 Apple 無法驗證 Capshe 是否含有惡意軟體，請先確認安裝檔來自此儲存庫，且 SHA-256 與同版 `.dmg.sha256` 相符。前往「系統設定」→「隱私權與安全性」，在「安全性」下按一下「強制打開」。若系統偵測到惡意軟體，請停止安裝。

<details>
<summary>已核對安裝檔？也可在「終端機」移除 Capshe 的隔離標記</summary>

```bash
xattr -dr com.apple.quarantine /Applications/Capshe.app
open /Applications/Capshe.app
```

</details>

## 從原始碼建置並執行

用 Xcode 26 或以上版本開啟 `Capshe.xcodeproj`，選擇 `Capshe` 方案和「我的 Mac」，按 `⌘R` 執行。也可以在「終端機」建置並開啟 Release 版本。

```bash
git clone https://github.com/sha2kyou/Capshe.git
cd Capshe
bash scripts/bundle.sh --release
open build/Capshe.app
```

## 首次啟動與權限

開啟 Capshe 即可使用，關閉設定視窗後仍會在背景執行。在「權限」頁開啟「螢幕錄製」與「輔助使用」，分別用於擷取畫面及偵測連按兩下 `⌘`。若 macOS 提示重新開啟 Capshe，請依提示操作。

只有錄製麥克風聲音時才需要麥克風權限。第一次用快速鍵處理 Finder 中選取的檔案時，系統可能會要求「自動化」權限。

## 第一次截圖

1. 連按兩下 `⌘`，點選視窗或拖曳選取要擷取的區域。
2. 使用浮動工具列加入箭頭、文字或馬賽克，也可以用[放大鏡](images/magnifier.png)突顯細節。
3. 再連按兩下 `⌘` 複製到剪貼板，按 `⌘S` 儲存為 PNG，或按 `Esc` 取消。

## 更多用法

- **螢幕錄製**　選取區域後按下錄製按鈕，即可將錄影儲存為 MP4 或 GIF。
- **編輯現有圖片**　在設定中為「編輯所選圖片」指定獨立的快速鍵。在 Finder 中選取一張圖片，按下這組快速鍵即可編輯。
- **釘選截圖**　將截圖釘選在其他視窗上方，方便對照。

使用圖床時，Capshe 會把圖片上傳到你選擇的服務。

---

[回報問題](https://github.com/sha2kyou/Capshe/issues) · [更新記錄](CHANGELOG.md) · [Agent Tools](capshe-agent-tools/README.md) · [發佈與簽署](RELEASING.md)
