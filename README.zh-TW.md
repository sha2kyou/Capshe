> **原始專案** [realskyrin/capcap](https://github.com/realskyrin/capcap) · Copyright (c) 2026 realskyrin · [MIT 授權條款](LICENSE)

<p align="center"><img src="Resources/Assets.xcassets/AppIcon.appiconset/icon_128.png" width="80" alt="" /></p>
<h1 align="center">Capshe</h1>
<p align="center">macOS 選單列截圖工具，支援標註、捲動截圖與螢幕錄製。</p>

<p align="center">
  <a href="README.md">简体中文</a> · <a href="README.zh-TW.md">繁體中文</a> · <a href="README.en.md">English</a> ·
  <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <a href="README.fr.md">Français</a> ·
  <a href="README.ru.md">Русский</a> · <a href="README.vi.md">Tiếng Việt</a>
</p>

## 從原始碼建置並執行

Capshe 支援 macOS 14 以上版本。安裝 Xcode 後，請在「終端機」執行以下指令。

```bash
git clone https://github.com/sha2kyou/Capshe.git
cd Capshe
bash scripts/bundle.sh --release
open build/Capshe.app
```

首次啟動時，依提示為 Capshe 開啟「螢幕錄製」與「輔助使用」權限。前者用於擷取畫面，後者用於偵測連按兩下 `⌘`。

## 第一次截圖

1. 連按兩下 `⌘`，點選視窗或拖曳選取要擷取的區域。
2. 使用浮動工具列加入箭頭、文字或馬賽克，也可以用[放大鏡](images/magnifier.png)突顯細節。
3. 再連按兩下 `⌘` 複製到剪貼板，按 `⌘S` 儲存為 PNG，或按 `Esc` 取消。

## 更多用法

- **捲動截圖與錄影**　選取區域後啟用捲動截圖，捲動頁面時即可預覽拼接結果。也可以將選取區域錄製為 MP4 或 GIF。
- **編輯現有圖片**　在設定中為「編輯所選圖片」指定獨立的快速鍵。在 Finder 中選取一張圖片，按下這組快速鍵即可編輯。
- **釘選與歷史記錄**　將截圖釘選在其他視窗上方，方便對照。需要再次複製時，可以在歷史記錄中搜尋。

歷史記錄儲存在本機。Apple Vision 可在本機辨識文字。使用線上辨識、線上翻譯或圖片託管服務時，圖片或文字會傳送至你選擇的服務。

---

[回報問題](https://github.com/sha2kyou/Capshe/issues) · [更新記錄](CHANGELOG.md) · [Agent Tools](capshe-agent-tools/README.md) · [發佈與簽署](RELEASING.md)

第三方授權 · [PermissionFlow](ThirdParty/PermissionFlow/LICENSE) · [ScrollSnap](ThirdParty/ScrollSnap/LICENSE) ([改編說明](ThirdParty/ScrollSnap/README.md))
