import AppKit
import ApplicationServices

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var overlay: OverlayWindowController!
    private var hotkeyManager: HotkeyManager!

    func applicationDidFinishLaunching(_ notification: Notification) {
        checkAccessibilityPermission()

        overlay = OverlayWindowController()
        hotkeyManager = HotkeyManager { [weak self] in
            self?.overlay.toggle()
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }
}

func checkAccessibilityPermission() {
    let promptKey = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
    let options: NSDictionary = [promptKey: true]
    let trusted = AXIsProcessTrustedWithOptions(options)
    if !trusted {
        print("⚠️ 전역 단축키(-와 = 동시에)를 쓰려면 시스템 설정 > 개인정보 보호 및 보안 > 손쉬운 사용(또는 입력 모니터링)에서 이 앱에 권한을 허용해주세요.")
    }
}

func setupMainMenu(app: NSApplication) {
    let mainMenu = NSMenu()

    let appMenuItem = NSMenuItem()
    mainMenu.addItem(appMenuItem)

    let appMenu = NSMenu()
    appMenu.addItem(withTitle: "Quit Pong Overlay", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    appMenuItem.submenu = appMenu

    app.mainMenu = mainMenu
}
