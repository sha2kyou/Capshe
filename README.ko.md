> **원본 프로젝트** [realskyrin/capcap](https://github.com/realskyrin/capcap) · Copyright (c) 2026 realskyrin · [MIT 라이선스](LICENSE)

<p align="center"><img src="Resources/Assets.xcassets/AppIcon.appiconset/icon_128.png" width="80" alt="" /></p>
<h1 align="center">Capshe</h1>
<p align="center">macOS 메뉴 막대에서 화면을 캡처하고 주석을 달 수 있습니다. 스크롤 캡처와 화면 녹화도 지원합니다.</p>

<p align="center">
  <a href="README.md">简体中文</a> · <a href="README.zh-TW.md">繁體中文</a> · <a href="README.en.md">English</a> ·
  <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <a href="README.fr.md">Français</a> ·
  <a href="README.ru.md">Русский</a> · <a href="README.vi.md">Tiếng Việt</a>
</p>

## 소스에서 빌드하고 실행하기

macOS 14 이상과 Xcode가 필요합니다. 터미널에서 다음 명령을 실행하세요.

```bash
git clone https://github.com/sha2kyou/Capshe.git
cd Capshe
bash scripts/bundle.sh --release
open build/Capshe.app
```

처음 실행할 때 Capshe에 화면 캡처를 위한 **화면 기록** 권한과 `⌘` 키를 두 번 누르는 동작을 감지하기 위한 **손쉬운 사용** 권한을 허용하세요.

## 첫 화면 캡처하기

1. `⌘` 키를 빠르게 두 번 누른 뒤 창을 클릭하거나 드래그해 영역을 선택하세요.
2. 도구 막대에서 화살표, 텍스트, 모자이크를 추가하거나 [돋보기](images/magnifier.png)로 세부 내용을 강조하세요.
3. `⌘` 키를 다시 두 번 누르면 클립보드에 복사됩니다. `⌘S`를 누르면 PNG로 저장되고 `Esc`를 누르면 취소됩니다.

## 다른 기능

- **스크롤 캡처와 화면 녹화**　영역을 선택하고 스크롤 캡처를 시작하면 스크롤하면서 이어 붙인 이미지를 미리 볼 수 있습니다. 선택한 영역을 MP4나 GIF로 녹화할 수도 있습니다.
- **기존 이미지 편집**　설정에서 **선택 이미지 편집**에 별도의 단축키를 지정하세요. Finder에서 이미지 한 장을 선택하고 해당 단축키를 누르면 편집기가 열립니다.
- **이미지 고정과 재사용**　스크린샷을 다른 창 위에 고정하거나 기록에서 검색해 다시 복사할 수 있습니다.

기록은 Mac에 저장됩니다. Apple Vision은 기기에서 텍스트를 인식합니다. 온라인 문자 인식, 온라인 번역 또는 이미지 업로드를 사용하면 선택한 서비스에 이미지나 텍스트가 전송됩니다.

---

[문제 신고](https://github.com/sha2kyou/Capshe/issues) · [변경 내역](CHANGELOG.md) · [Agent Tools](capshe-agent-tools/README.md) · [릴리스 및 서명](RELEASING.md)

타사 라이선스 · [PermissionFlow](ThirdParty/PermissionFlow/LICENSE) · [ScrollSnap](ThirdParty/ScrollSnap/LICENSE) ([수정 내역](ThirdParty/ScrollSnap/README.md))
