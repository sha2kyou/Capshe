> **Исходный проект** [realskyrin/capcap](https://github.com/realskyrin/capcap) · Copyright (c) 2026 realskyrin · [Лицензия MIT](LICENSE)

<p align="center"><img src="Resources/Assets.xcassets/AppIcon.appiconset/icon_128.png" width="80" alt="" /></p>
<h1 align="center">Capshe</h1>
<p align="center">Приложение в строке меню macOS для снимков экрана, аннотаций, съёмки с прокруткой и записи видео.</p>

<p align="center">
  <a href="README.md">简体中文</a> · <a href="README.zh-TW.md">繁體中文</a> · <a href="README.en.md">English</a> ·
  <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <a href="README.fr.md">Français</a> ·
  <a href="README.ru.md">Русский</a> · <a href="README.vi.md">Tiếng Việt</a>
</p>

## Сборка и запуск

Для сборки нужны macOS 26 или новее и Xcode 26+. Выполните в Терминале следующие команды.

```bash
git clone https://github.com/sha2kyou/Capshe.git
cd Capshe
bash scripts/bundle.sh --release
open build/Capshe.app
```

При первом запуске разрешите Capshe записывать экран, чтобы делать снимки. Для распознавания двойного нажатия `⌘` предоставьте приложению доступ в разделе «Универсальный доступ».

## Первый снимок экрана

1. Дважды нажмите `⌘`, затем щёлкните по окну или выделите область мышью.
2. На плавающей панели инструментов можно добавить стрелки и текст, скрыть часть снимка мозаикой или увеличить детали с помощью [лупы](images/magnifier.png).
3. Снова дважды нажмите `⌘`, чтобы скопировать снимок. Нажмите `⌘S`, чтобы сохранить его в формате PNG, или `Esc`, чтобы отменить действие.

## Другие возможности

- **Снимок с прокруткой и запись экрана.** Выделите область и начните съёмку с прокруткой. По мере прокрутки страницы вы увидите, как кадры соединяются в один снимок. Выделенную область также можно записать в формате MP4 или GIF.
- **Редактирование изображений.** В настройках назначьте отдельное сочетание клавиш для команды «Редактировать выбранное изображение». Выберите в Finder одно изображение и нажмите это сочетание, чтобы открыть редактор.
- **Повторное использование снимков.** Закрепите снимок поверх других окон или найдите его в истории и скопируйте ещё раз.

История хранится на вашем Mac. При загрузке Capshe отправляет изображение в выбранный вами сервис.

---

[Сообщить о проблеме](https://github.com/sha2kyou/Capshe/issues) · [История изменений](CHANGELOG.md) · [Agent Tools](capshe-agent-tools/README.md) · [Выпуск и подпись](RELEASING.md)

Сторонние лицензии · [PermissionFlow](ThirdParty/PermissionFlow/LICENSE) · [ScrollSnap](ThirdParty/ScrollSnap/LICENSE) ([Описание изменений](ThirdParty/ScrollSnap/README.md))
