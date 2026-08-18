import AppKit

/// borderless 창은 기본적으로 key window가 될 수 없어 키보드 입력을 받지 못한다.
/// 오버레이가 포커스를 가져가야 하므로 이를 명시적으로 허용한다.
final class OverlayWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}
