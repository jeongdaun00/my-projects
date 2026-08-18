import AppKit

/// "-"와 "="를 동시에 누르면(코드 조합) 플레이 모드를 토글한다.
/// 전역 모니터는 다른 앱이 활성 상태일 때, 로컬 모니터는 이 앱이 활성 상태일 때 이벤트를 잡는다.
final class HotkeyManager {
    private enum KeyCode {
        static let minus: UInt16 = 27 // kVK_ANSI_Minus "-"
        static let equal: UInt16 = 24 // kVK_ANSI_Equal "="
    }

    private var globalMonitor: Any?
    private var localMonitor: Any?
    private let onToggle: () -> Void

    private var minusDown = false
    private var equalDown = false
    private var comboTriggered = false

    init(onToggle: @escaping () -> Void) {
        self.onToggle = onToggle

        let mask: NSEvent.EventTypeMask = [.keyDown, .keyUp]

        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: mask) { [weak self] event in
            self?.handle(event)
        }

        localMonitor = NSEvent.addLocalMonitorForEvents(matching: mask) { [weak self] event in
            self?.handle(event)
            return event
        }
    }

    deinit {
        if let globalMonitor { NSEvent.removeMonitor(globalMonitor) }
        if let localMonitor { NSEvent.removeMonitor(localMonitor) }
    }

    private func handle(_ event: NSEvent) {
        let noModifiers = event.modifierFlags.intersection(.deviceIndependentFlagsMask).isEmpty

        switch event.type {
        case .keyDown:
            if event.keyCode == KeyCode.minus { minusDown = noModifiers }
            if event.keyCode == KeyCode.equal { equalDown = noModifiers }

            if minusDown && equalDown && !comboTriggered {
                comboTriggered = true
                onToggle()
            }
        case .keyUp:
            if event.keyCode == KeyCode.minus { minusDown = false }
            if event.keyCode == KeyCode.equal { equalDown = false }

            if !(minusDown && equalDown) {
                comboTriggered = false
            }
        default:
            break
        }
    }
}
