> **Projet d’origine** [realskyrin/capcap](https://github.com/realskyrin/capcap) · Copyright (c) 2026 realskyrin · [Licence MIT](LICENSE)

<p align="center"><img src="Resources/Assets.xcassets/AppIcon.appiconset/icon_128.png" width="80" alt="" /></p>
<h1 align="center">Capshe</h1>
<p align="center">Une app de la barre des menus de macOS pour capturer, annoter et enregistrer l’écran.</p>

<p align="center">
  <a href="README.md">简体中文</a> · <a href="README.zh-TW.md">繁體中文</a> · <a href="README.en.md">English</a> ·
  <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <a href="README.fr.md">Français</a> ·
  <a href="README.ru.md">Русский</a> · <a href="README.vi.md">Tiếng Việt</a>
</p>

Capshe nécessite un Mac avec puce Apple sous macOS 26 ou une version ultérieure.

## Installer avec Homebrew

Une fois la version publiée dans [sha2kyou/tap](https://github.com/sha2kyou/homebrew-tap), exécutez ces commandes dans Terminal.

```bash
brew tap sha2kyou/tap
brew install --cask sha2kyou/tap/capshe
```

## Installation manuelle avec le DMG

Téléchargez le fichier `.dmg` depuis [Releases](https://github.com/sha2kyou/Capshe/releases), ouvrez-le et faites glisser `Capshe.app` dans Applications. Ouvrez Capshe depuis ce dossier.

Si Apple ne peut pas vérifier l’absence de logiciels malveillants dans Capshe, vérifiez que le fichier provient de ce dépôt et que son empreinte SHA-256 correspond au fichier `.dmg.sha256` de la même version. Dans **Réglages Système → Confidentialité et sécurité → Sécurité**, cliquez sur **Ouvrir quand même**. Si macOS détecte un logiciel malveillant, interrompez l’installation.

<details>
<summary>Après vérification, retirer l’attribut de quarantaine de Capshe dans Terminal</summary>

```bash
xattr -dr com.apple.quarantine /Applications/Capshe.app
open /Applications/Capshe.app
```

</details>

## Compiler et lancer Capshe

Ouvrez `Capshe.xcodeproj` dans Xcode 26 ou une version ultérieure, sélectionnez le schéma `Capshe` et « Mon Mac », puis appuyez sur `⌘R`. Vous pouvez aussi compiler et lancer la version Release dans Terminal.

```bash
git clone https://github.com/sha2kyou/Capshe.git
cd Capshe
bash scripts/bundle.sh --release
open build/Capshe.app
```

## Premier lancement et autorisations

Capshe démarre dès son ouverture et reste actif quand vous fermez les réglages. Dans **Autorisations**, activez **Enregistrement de l’écran** pour les captures et **Accessibilité** pour détecter le double appui sur `⌘`. Rouvrez Capshe si macOS le demande.

Le microphone est facultatif et sert à enregistrer votre voix. Au premier usage d’un raccourci sur des fichiers sélectionnés dans le Finder, macOS peut demander une autorisation d’automatisation.

## Faire une première capture

1. Appuyez deux fois sur `⌘`, puis cliquez sur une fenêtre ou tracez une zone à la souris.
2. Dans la barre d’outils flottante, ajoutez des flèches ou du texte, pixellisez une zone ou agrandissez un détail avec la [loupe](images/magnifier.png).
3. Appuyez de nouveau deux fois sur `⌘` pour copier l’image, sur `⌘S` pour l’enregistrer au format PNG ou sur `Esc` pour annuler.

## Autres usages

- **Enregistrer l’écran** — Sélectionnez une zone, puis lancez l’enregistrement au format MP4 ou GIF.
- **Modifier une image existante.** Dans les réglages, attribuez un raccourci distinct à « Modifier l'image sélectionnée ». Sélectionnez une seule image dans le Finder et utilisez ce raccourci pour ouvrir l’éditeur.
- **Épingler une capture.** Gardez une capture au-dessus des autres fenêtres pour la consulter facilement.

Lorsque vous téléversez une image, Capshe l’envoie au service de votre choix.

---

[Signaler un problème](https://github.com/sha2kyou/Capshe/issues) · [Historique des modifications](CHANGELOG.md) · [Agent Tools](capshe-agent-tools/README.md) · [Publication et signature](RELEASING.md)
