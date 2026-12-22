> **원본 프로젝트** [realskyrin/capcap](https://github.com/realskyrin/capcap) · Copyright (c) 2026 realskyrin · [MIT 라이선스](LICENSE)

<p align="center"><img src="Resources/Assets.xcassets/AppIcon.appiconset/icon_128.png" width="80" alt="" /></p>
<h1 align="center">Capshe</h1>
<p align="center">macOS 메뉴 막대에서 화면을 캡처하고 주석을 달 수 있습니다. 화면 녹화도 지원합니다.</p>

<p align="center">
  <a href="README.md">简体中文</a> · <a href="README.zh-TW.md">繁體中文</a> · <a href="README.en.md">English</a> ·
  <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <a href="README.fr.md">Français</a> ·
  <a href="README.ru.md">Русский</a> · <a href="README.vi.md">Tiếng Việt</a>
</p>

Apple Silicon이 탑재된 Mac에서 macOS 26 이상을 실행하는 경우에만 사용할 수 있습니다.

## Homebrew로 설치하기

새 버전이 [sha2kyou/tap](https://github.com/sha2kyou/homebrew-tap)에 등록되면 터미널에서 다음 명령을 실행하세요.

```bash
brew tap sha2kyou/tap
brew install --cask sha2kyou/tap/capshe
```

## DMG로 직접 설치하기

[Releases](https://github.com/sha2kyou/Capshe/releases)에서 `.dmg`를 다운로드해 열고 `Capshe.app`을 응용 프로그램 폴더로 드래그한 후 해당 폴더에서 실행하세요.

Apple이 Capshe에 악성 소프트웨어가 없는지 확인할 수 없다고 표시되면 이 저장소에서 받은 파일인지 확인하고 SHA-256을 같은 버전의 `.dmg.sha256`과 대조하세요. 일치하면 **시스템 설정 → 개인정보 보호 및 보안 → 보안**에서 **그래도 열기**를 클릭하세요. 악성 소프트웨어가 감지된 경우 설치를 중단하세요.

<details>
<summary>다운로드한 파일을 확인한 후 터미널에서 Capshe의 격리 속성 제거하기</summary>

```bash
xattr -dr com.apple.quarantine /Applications/Capshe.app
open /Applications/Capshe.app
```

</details>

## 소스에서 빌드하고 실행하기

Xcode 26 이상에서 `Capshe.xcodeproj`를 열고 `Capshe` 스킴과 ‘나의 Mac’을 선택한 다음 `⌘R`을 누르세요. 터미널에서 다음 명령으로 Release 버전을 빌드하고 실행할 수도 있습니다.

```bash
git clone https://github.com/sha2kyou/Capshe.git
cd Capshe
bash scripts/bundle.sh --release
open build/Capshe.app
```

## 첫 실행 및 권한

Capshe는 열면 바로 실행되며 설정 창을 닫아도 계속 실행됩니다. **권한**에서 화면 캡처를 위한 **화면 기록**과 `⌘` 키를 두 번 누르는 동작을 감지하기 위한 **손쉬운 사용**을 허용하세요. macOS에서 요청하면 Capshe를 다시 여세요.

마이크 권한은 마이크 소리를 녹음할 때만 필요합니다. Finder에서 선택한 파일에 처음으로 단축키를 사용하면 자동화 권한을 요청할 수 있습니다.

## 첫 화면 캡처하기

1. `⌘` 키를 빠르게 두 번 누른 뒤 창을 클릭하거나 드래그해 영역을 선택하세요.
2. 도구 막대에서 화살표, 텍스트, 모자이크를 추가하거나 [돋보기](images/magnifier.png)로 세부 내용을 강조하세요.
3. `⌘` 키를 다시 두 번 누르면 클립보드에 복사됩니다. `⌘S`를 누르면 PNG로 저장되고 `Esc`를 누르면 취소됩니다.

## 다른 기능

- **화면 녹화**　영역을 선택하고 녹화 버튼을 누르면 MP4 또는 GIF로 저장할 수 있습니다.
- **기존 이미지 편집**　설정에서 **선택 이미지 편집**에 별도의 단축키를 지정하세요. Finder에서 이미지 한 장을 선택하고 해당 단축키를 누르면 편집기가 열립니다.
- **이미지 고정**　스크린샷을 다른 창 위에 고정해 두고 참고할 수 있습니다.

이미지를 업로드하면 선택한 서비스로 전송됩니다.

---

[문제 신고](https://github.com/sha2kyou/Capshe/issues) · [변경 내역](CHANGELOG.md) · [Agent Tools](capshe-agent-tools/README.md) · [릴리스 및 서명](RELEASING.md)
