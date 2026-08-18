# Pong Overlay (Cross-Platform)

macOS `pongGame`(Swift/AppKit 전용) 앱을 Electron으로 재구현한 크로스플랫폼 버전입니다.
Windows / macOS / Linux 어디서든 Node.js + Electron만 있으면 동일한 코드로 실행됩니다.

## 실행 방법

```bash
npm install
npm start
```

- `⌥ + Space` (Windows: `Alt + Space`) : 플레이 모드 On/Off 토글
- 왼쪽 패들: `W` / `S`, 왼쪽 강타: `Left Shift`
- 오른쪽 패들: `↑` / `↓`, 오른쪽 강타: `Right Shift`
- 라운드 종료 후 `R`: 재시작
- 트레이(메뉴바) 아이콘에서 종료 가능 (창이 프레임 없이 숨겨져 있으므로 Cmd+Q/Alt+F4 대신 트레이 메뉴 사용)

## 빌드 (배포용 실행파일)

```bash
npm run build:mac   # macOS용 .dmg
npm run build:win   # Windows용 설치파일(.exe)
```

Windows용 `.exe`를 macOS에서 직접 크로스 빌드하려면 Wine이 필요해서(아이콘/리소스 주입 단계인 `rcedit`이 Wine 없이는 macOS/Linux에서 정상 동작하지 않음) 이 저장소는 대신 **GitHub Actions**로 Windows용 설치파일을 빌드합니다.

### Windows 설치파일(.exe) 받는 법

1. 이 저장소를 GitHub에 push
2. GitHub 저장소 → **Actions** 탭 → **Build Windows Installer** 워크플로 선택 → **Run workflow** 클릭 (수동 실행)
   - 또는 `v1.0.0` 같은 태그를 push하면 자동으로 빌드됨: `git tag v1.0.0 && git push origin v1.0.0`
3. 빌드가 끝나면(약 2~5분) 해당 워크플로 실행 결과 페이지 하단 **Artifacts**에서 `pong-overlay-windows`를 다운로드
4. 압축을 풀면 `Pong Overlay Setup *.exe` 설치파일이 있음 — Windows PC로 옮겨서 실행하면 일반 프로그램처럼 설치/실행 가능

## 원본과의 차이

- macOS 전용 Accessibility 권한, `NSWindow.Level` 대신 Electron의 `alwaysOnTop` + `transparent` + `globalShortcut` API로 동일한 오버레이 동작을 구현
- 전체화면 전용 Space(macOS)/전체화면 독점 앱(Windows) 위에는 여전히 뜨지 않을 수 있음 (OS 레벨 제약은 동일)
- 점수/전적 저장 없음, 재시작 시 초기화 — 원본 스펙과 동일
