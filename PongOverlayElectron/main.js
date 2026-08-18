const { app, BrowserWindow, globalShortcut, Tray, Menu, nativeImage, screen } = require('electron');
const path = require('path');

const TOGGLE_SHORTCUT = 'Alt+Space';

// 1x1 red pixel PNG, resized for the tray icon.
const TRAY_ICON_BASE64 =
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=';

let overlayWindow = null;
let tray = null;
let playing = false;

function createOverlayWindow() {
  const primaryDisplay = screen.getPrimaryDisplay();
  const { x, y, width, height } = primaryDisplay.bounds;

  overlayWindow = new BrowserWindow({
    x,
    y,
    width,
    height,
    frame: false,
    transparent: true,
    hasShadow: false,
    resizable: false,
    movable: false,
    fullscreenable: false,
    skipTaskbar: true,
    alwaysOnTop: true,
    show: false,
    webPreferences: {
      nodeIntegration: true,
      contextIsolation: false,
    },
  });

  overlayWindow.setAlwaysOnTop(true, 'screen-saver');
  overlayWindow.setVisibleOnAllWorkspaces(true, { visibleOnFullScreen: true });
  overlayWindow.setIgnoreMouseEvents(false);

  overlayWindow.loadFile(path.join(__dirname, 'renderer', 'index.html'));

  // 다른 앱으로 포커스가 넘어가면(Cmd+Tab / Alt+Tab) 자동으로 일시정지.
  overlayWindow.on('blur', () => {
    if (playing) {
      setPlaying(false);
    }
  });
}

function setPlaying(next) {
  playing = next;
  if (!overlayWindow) return;

  if (playing) {
    overlayWindow.show();
    overlayWindow.focus();
    overlayWindow.webContents.send('play-mode', true);
  } else {
    overlayWindow.webContents.send('play-mode', false);
    overlayWindow.hide();
  }

  if (tray) {
    tray.setContextMenu(buildTrayMenu());
  }
}

function togglePlay() {
  setPlaying(!playing);
}

function buildTrayMenu() {
  return Menu.buildFromTemplate([
    {
      label: playing ? '플레이 모드 끄기 (⌥+Space)' : '플레이 모드 켜기 (⌥+Space)',
      click: togglePlay,
    },
    { type: 'separator' },
    {
      label: '종료',
      click: () => app.quit(),
    },
  ]);
}

function createTray() {
  const icon = nativeImage.createFromDataURL(`data:image/png;base64,${TRAY_ICON_BASE64}`);
  tray = new Tray(icon.resize({ width: 16, height: 16 }));
  tray.setToolTip('Pong Overlay');
  tray.setContextMenu(buildTrayMenu());
}

app.whenReady().then(() => {
  createOverlayWindow();
  createTray();

  const registered = globalShortcut.register(TOGGLE_SHORTCUT, togglePlay);
  if (!registered) {
    console.warn(`전역 단축키(${TOGGLE_SHORTCUT}) 등록 실패 - 다른 앱과 충돌했을 수 있습니다.`);
  }
});

app.on('window-all-closed', () => {
  // 오버레이는 숨김 상태로 계속 상주 (트레이 아이콘에서 종료).
});

app.on('will-quit', () => {
  globalShortcut.unregisterAll();
});
