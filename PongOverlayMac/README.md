# Pong Overlay (macOS)

화면 위에 뜨는 투명 오버레이 Pong 게임. Swift + SpriteKit/AppKit, macOS 전용.
자세한 스펙은 [SPEC.md](./SPEC.md) 참고.

## 실행 방법

```bash
swift run
```

- `-` + `=` (동시에 누르기) : 플레이 모드 On/Off 토글 (다른 앱 위에 오버레이 표시/숨김)
- 왼쪽 패들: `W` / `S`, 왼쪽 강타: `Left Shift`
- 오른쪽 패들: `↑` / `↓`, 오른쪽 강타: `Right Shift`
- 서브: 서브권 있는 쪽의 이동 키를 눌러야 서브됨 (왼쪽 서브면 `W`/`S`, 오른쪽 서브면 `↑`/`↓`)
- `R`: 승리 후 재시작
- `F5`: 게임 도중 언제든 0-0으로 즉시 재시작
- `Cmd+Q`: 종료

## 빌드

```bash
./package_app.sh   # Pong Overlay.app 생성
./package_dmg.sh   # 위 .app을 포함한 Pong Overlay.dmg 생성 (내부에서 package_app.sh 실행)
```

## Windows용 설치파일 받는 법

Windows용은 별도로 Electron으로 재구현한 [`../PongOverlayElectron`](../PongOverlayElectron) 참고.

## macOS 설치파일(.dmg) 받는 법

1. GitHub 저장소 → **Actions** 탭 → **Build macOS Installer** 워크플로 → **Run workflow** 클릭
   - 또는 `v1.0.0` 같은 태그를 push하면 자동 빌드: `git tag v1.0.0 && git push origin v1.0.0`
2. 완료된 실행 결과 페이지 하단 **Artifacts**에서 `pong-overlay-mac` 다운로드
3. 압축을 풀면 `Pong Overlay.dmg` — 열어서 `Pong Overlay.app`을 `Applications` 폴더로 드래그하면 설치 끝

앱이 서명(코드사인/노터라이즈)되어 있지 않아서, 처음 실행 시 macOS가 "확인되지 않은 개발자" 경고를 띄울 수 있습니다.
이 경우 Finder에서 앱을 **우클릭 → 열기**로 실행하면 경고를 넘기고 실행할 수 있습니다 (Gatekeeper 예외는 앱 최초 1회만).
