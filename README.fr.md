> **Projet d’origine** [realskyrin/capcap](https://github.com/realskyrin/capcap) · Copyright (c) 2026 realskyrin · [Licence MIT](LICENSE)

<p align="center"><img src="Resources/Assets.xcassets/AppIcon.appiconset/icon_128.png" width="80" alt="" /></p>
<h1 align="center">Capshe</h1>
<p align="center">Une app de la barre des menus de macOS pour capturer, annoter et enregistrer l’écran.</p>

<p align="center">
  <a href="README.md">简体中文</a> · <a href="README.zh-TW.md">繁體中文</a> · <a href="README.en.md">English</a> ·
  <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <a href="README.fr.md">Français</a> ·
  <a href="README.ru.md">Русский</a> · <a href="README.vi.md">Tiếng Việt</a>
</p>

## Installer avec Homebrew

Capshe nécessite macOS 26 ou une version ultérieure. Une fois la version publiée dans [sha2kyou/tap](https://github.com/sha2kyou/homebrew-tap), exécutez ces commandes dans Terminal.

```bash
brew tap sha2kyou/tap
brew install --cask sha2kyou/tap/capshe
```

## Compiler et lancer Capshe

Installez Xcode 26 ou une version ultérieure, puis exécutez ces commandes dans Terminal.

```bash
git clone https://github.com/sha2kyou/Capshe.git
cd Capshe
bash scripts/bundle.sh --release
open build/Capshe.app
```

Au premier lancement, autorisez Capshe à enregistrer l’écran pour effectuer des captures. Accordez-lui aussi l’autorisation **Accessibilité** pour détecter le double appui sur `⌘`.

## Faire une première capture

1. Appuyez deux fois sur `⌘`, puis cliquez sur une fenêtre ou tracez une zone à la souris.
2. Dans la barre d’outils flottante, ajoutez des flèches ou du texte, pixellisez une zone ou agrandissez un détail avec la [loupe](images/magnifier.png).
3. Appuyez de nouveau deux fois sur `⌘` pour copier l’image, sur `⌘S` pour l’enregistrer au format PNG ou sur `Esc` pour annuler.

## Autres usages

- **Enregistrer l’écran** — Sélectionnez une zone, puis lancez l’enregistrement au format MP4 ou GIF.
- **Modifier une image existante.** Dans les réglages, attribuez un raccourci distinct à « Modifier l'image sélectionnée ». Sélectionnez une seule image dans le Finder et utilisez ce raccourci pour ouvrir l’éditeur.
- **Garder une image sous les yeux.** Épinglez une capture au-dessus des autres fenêtres ou retrouvez-la dans l’historique pour la copier à nouveau.

L’historique reste sur votre Mac. Lorsque vous téléversez une image, Capshe l’envoie au service de votre choix.

---

[Signaler un problème](https://github.com/sha2kyou/Capshe/issues) · [Historique des modifications](CHANGELOG.md) · [Agent Tools](capshe-agent-tools/README.md) · [Publication et signature](RELEASING.md)

Licences tierces · [PermissionFlow](ThirdParty/PermissionFlow/LICENSE)
