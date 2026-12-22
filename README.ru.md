> **Исходный проект** [realskyrin/capcap](https://github.com/realskyrin/capcap) · Copyright (c) 2026 realskyrin · [Лицензия MIT](LICENSE)

<p align="center"><img src="Resources/Assets.xcassets/AppIcon.appiconset/icon_128.png" width="80" alt="" /></p>
<h1 align="center">Capshe</h1>
<p align="center">Приложение в строке меню macOS для снимков экрана, аннотаций и записи видео.</p>

<p align="center">
  <a href="README.md">简体中文</a> · <a href="README.zh-TW.md">繁體中文</a> · <a href="README.en.md">English</a> ·
  <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <a href="README.fr.md">Français</a> ·
  <a href="README.ru.md">Русский</a> · <a href="README.vi.md">Tiếng Việt</a>
</p>

Для Capshe нужен Mac с чипом Apple и macOS 26 или новее.

## Установка через Homebrew

Когда версия появится в [sha2kyou/tap](https://github.com/sha2kyou/homebrew-tap), выполните в Терминале следующие команды.

```bash
brew tap sha2kyou/tap
brew install --cask sha2kyou/tap/capshe
```

## Ручная установка из DMG

Скачайте файл `.dmg` из раздела [Releases](https://github.com/sha2kyou/Capshe/releases), откройте его и перетащите `Capshe.app` в папку «Программы». Запустите Capshe из этой папки.

Если Apple не может подтвердить отсутствие вредоносного ПО в Capshe, убедитесь, что файл загружен из этого репозитория, и сверьте его SHA-256 с файлом `.dmg.sha256` той же версии. Откройте «Системные настройки» → «Конфиденциальность и безопасность» → «Безопасность» и подтвердите открытие Capshe. Если macOS обнаружила вредоносное ПО, прекратите установку.

<details>
<summary>Снятие атрибута карантина с Capshe через Терминал после проверки файла</summary>

```bash
xattr -dr com.apple.quarantine /Applications/Capshe.app
open /Applications/Capshe.app
```

</details>

## Сборка и запуск

Откройте `Capshe.xcodeproj` в Xcode 26 или новее, выберите схему `Capshe` и «Мой Mac», затем нажмите `⌘R`. Собрать и запустить версию Release можно и в Терминале.

```bash
git clone https://github.com/sha2kyou/Capshe.git
cd Capshe
bash scripts/bundle.sh --release
open build/Capshe.app
```

## Первый запуск и разрешения

Capshe запускается сразу при открытии и продолжает работать после закрытия окна настроек. В разделе «Разрешения» включите «Запись экрана» для снимков и «Универсальный доступ» для распознавания двойного нажатия `⌘`. Если macOS попросит, откройте Capshe заново.

Доступ к микрофону нужен только для записи звука с него. При первом использовании сочетания клавиш для выбранных в Finder файлов macOS может запросить разрешение на автоматизацию.

## Первый снимок экрана

1. Дважды нажмите `⌘`, затем щёлкните по окну или выделите область мышью.
2. На плавающей панели инструментов можно добавить стрелки и текст, скрыть часть снимка мозаикой или увеличить детали с помощью [лупы](images/magnifier.png).
3. Снова дважды нажмите `⌘`, чтобы скопировать снимок. Нажмите `⌘S`, чтобы сохранить его в формате PNG, или `Esc`, чтобы отменить действие.

## Другие возможности

- **Запись экрана** — Выделите область и нажмите кнопку записи, чтобы сохранить видео в формате MP4 или GIF.
- **Редактирование изображений.** В настройках назначьте отдельное сочетание клавиш для команды «Редактировать выбранное изображение». Выберите в Finder одно изображение и нажмите это сочетание, чтобы открыть редактор.
- **Закрепление снимка.** Закрепите снимок поверх других окон, чтобы держать его перед глазами.

При загрузке Capshe отправляет изображение в выбранный вами сервис.

---

[Сообщить о проблеме](https://github.com/sha2kyou/Capshe/issues) · [История изменений](CHANGELOG.md) · [Agent Tools](capshe-agent-tools/README.md) · [Выпуск и подпись](RELEASING.md)
