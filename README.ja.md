> **元のプロジェクト** [realskyrin/capcap](https://github.com/realskyrin/capcap) · Copyright (c) 2026 realskyrin · [MIT ライセンス](LICENSE)

<p align="center"><img src="Resources/Assets.xcassets/AppIcon.appiconset/icon_128.png" width="80" alt="" /></p>
<h1 align="center">Capshe</h1>
<p align="center">macOS のメニューバーから、スクリーンショットの撮影・注釈、画面収録ができます。</p>

<p align="center">
  <a href="README.md">简体中文</a> · <a href="README.zh-TW.md">繁體中文</a> · <a href="README.en.md">English</a> ·
  <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <a href="README.fr.md">Français</a> ·
  <a href="README.ru.md">Русский</a> · <a href="README.vi.md">Tiếng Việt</a>
</p>

Capshe は macOS 26 以降を実行する Apple シリコン搭載 Mac にのみ対応しています。

## Homebrew でインストールする

リリースが [sha2kyou/tap](https://github.com/sha2kyou/homebrew-tap) に反映されたら、ターミナルで次のコマンドを実行します。

```bash
brew tap sha2kyou/tap
brew install --cask sha2kyou/tap/capshe
```

## DMG から手動でインストールする

[Releases](https://github.com/sha2kyou/Capshe/releases) から `.dmg` をダウンロードして開き、`Capshe.app` を「アプリケーション」にドラッグして、そこから起動します。

Apple が Capshe にマルウェアが含まれていないことを確認できないと表示されたら、このリポジトリから取得したファイルであることと、SHA-256 が同じバージョンの `.dmg.sha256` と一致することを確認します。「システム設定」→「プライバシーとセキュリティ」→「セキュリティ」で「このまま開く」をクリックします。マルウェアが検出された場合はインストールを中止してください。

<details>
<summary>確認済みの Capshe の隔離属性をターミナルで削除する方法</summary>

```bash
xattr -dr com.apple.quarantine /Applications/Capshe.app
open /Applications/Capshe.app
```

</details>

## ソースからビルドして起動する

Xcode 26 以降で `Capshe.xcodeproj` を開き、スキームに `Capshe`、実行先に「My Mac」を選んで `⌘R` を押します。ターミナルから Release 版をビルドして起動することもできます。

```bash
git clone https://github.com/sha2kyou/Capshe.git
cd Capshe
bash scripts/bundle.sh --release
open build/Capshe.app
```

## 初回起動と権限

Capshe は開くとすぐに起動し、設定ウインドウを閉じても動作し続けます。「権限」で、画面のキャプチャに必要な「画面収録」と、`⌘` の 2 回押しを検出するための「アクセシビリティ」を許可します。macOS から求められた場合は Capshe を開き直してください。

マイクの権限はマイク音声を録音するときだけ必要です。Finder で選択したファイルに初めてショートカットを使う際に「オートメーション」の許可を求められることがあります。

## スクリーンショットを撮る

1. `⌘` をすばやく 2 回押し、ウインドウをクリックするか、ドラッグして範囲を選択します。
2. フローティングツールバーから矢印やテキスト、モザイクを追加できます。細部を強調するには[拡大鏡](images/magnifier.png)を使います。
3. もう一度 `⌘` を 2 回押すとコピー、`⌘S` で PNG として保存、`Esc` でキャンセルできます。

## その他の使い方

- **画面収録**　範囲を選択して収録ボタンをクリックすると、MP4 または GIF で保存できます。
- **既存の画像を編集**　設定の「選択画像を編集」に専用のショートカットを割り当てます。Finder で画像を 1 枚選び、そのショートカットを押すとエディタが開きます。
- **画像の固定**　スクリーンショットをほかのウインドウの手前に固定して、作業中に参照できます。

画像をアップロードすると、選択したサービスに送信されます。

---

[問題を報告](https://github.com/sha2kyou/Capshe/issues) · [変更履歴](CHANGELOG.md) · [Agent Tools](capshe-agent-tools/README.md) · [リリースと署名](RELEASING.md)
