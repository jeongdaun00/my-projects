import AppKit
import SpriteKit

/// 주 모니터를 덮는 투명 오버레이 창을 관리한다.
/// idle 상태에서는 완전히 숨기고(orderOut), 플레이 모드에서만 표시 + 키보드 포커스를 가져간다.
final class OverlayWindowController {
    private let window: OverlayWindow
    private let skView: SKView
    private let scene: GameScene
    private var previousApp: NSRunningApplication?
    private(set) var isVisible = false

    init() {
        let screenFrame = OverlayWindowController.primaryScreenFrame()

        window = OverlayWindow(
            contentRect: screenFrame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.ignoresMouseEvents = true
        window.isReleasedWhenClosed = false
        window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.floatingWindow)) + 1)
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]

        skView = SKView(frame: NSRect(origin: .zero, size: screenFrame.size))
        skView.allowsTransparency = true
        skView.autoresizingMask = [.width, .height]
        skView.ignoresSiblingOrder = true

        scene = GameScene(size: screenFrame.size)
        scene.scaleMode = .resizeFill
        scene.backgroundColor = .clear

        window.contentView = skView
        skView.presentScene(scene)
        scene.isPaused = true
    }

    static func primaryScreenFrame() -> NSRect {
        (NSScreen.screens.first ?? NSScreen.main)?.frame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
    }

    func toggle() {
        isVisible ? hide() : show()
    }

    private func show() {
        previousApp = NSWorkspace.shared.frontmostApplication

        let frame = OverlayWindowController.primaryScreenFrame()
        window.setFrame(frame, display: true)
        // scene.size를 매번 대입하면 크기가 그대로여도 didChangeSize가 불려서
        // resetBall()이 랠리 도중 공을 멈춰버린다 — 실제로 바뀐 경우에만 갱신
        if scene.size != frame.size {
            scene.size = frame.size
        }

        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(skView)

        scene.isPaused = false
        isVisible = true
    }

    private func hide() {
        scene.isPaused = true
        window.orderOut(nil)
        isVisible = false

        if let previousApp, previousApp.bundleIdentifier != Bundle.main.bundleIdentifier {
            previousApp.activate()
        }
    }
}
