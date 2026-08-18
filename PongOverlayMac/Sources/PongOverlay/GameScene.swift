import SpriteKit
import AppKit

enum Side {
    case left, right
}

enum ServeState: Equatable {
    case waitingServe(server: Side)
    case rallying
    case roundOver(winner: Side)
}

private enum KeyCode {
    static let w: UInt16 = 13
    static let s: UInt16 = 1
    static let up: UInt16 = 126
    static let down: UInt16 = 125
    static let r: UInt16 = 15
    static let f5: UInt16 = 96
    static let leftShift: UInt16 = 56
    static let rightShift: UInt16 = 60
}

final class GameScene: SKScene {

    // MARK: Tunables
    private let paddleSize = CGSize(width: 10, height: 120)
    private let paddleMargin: CGFloat = 40
    private let paddleSpeed: CGFloat = 560
    private let paddleBaseColor: NSColor = .black
    private let dashAccentColor: NSColor = .systemYellow

    private let ballRadius: CGFloat = 10
    private let ballBaseSpeed: CGFloat = 380
    private let ballMaxSpeed: CGFloat = 900
    private let ballSpeedGrowth: CGFloat = 1.03
    private let maxBounceAngle: CGFloat = .pi / 3 // 60도

    private let dashDuration: TimeInterval = 0.2
    private let dashCooldownDuration: TimeInterval = 3.0
    private let dashSpeedMultiplier: CGFloat = 1.5
    private let dashLungeDistance: CGFloat = 16

    private let winScore = 5

    // MARK: Nodes
    private var leftPaddle = SKShapeNode()
    private var rightPaddle = SKShapeNode()
    private var ball = SKShapeNode()
    private var leftScoreLabel = SKLabelNode()
    private var rightScoreLabel = SKLabelNode()
    private var messageLabel = SKLabelNode()
    private var centerLine = SKShapeNode()

    // MARK: State
    private var heldKeys = Set<UInt16>()
    private var leftShiftDown = false
    private var rightShiftDown = false

    private var leftScore = 0
    private var rightScore = 0

    private var ballVelocity = CGVector.zero
    private var serveState: ServeState = .waitingServe(server: Bool.random() ? .left : .right)

    private var leftDashCooldown: TimeInterval = 0
    private var rightDashCooldown: TimeInterval = 0
    private var leftDashActive = false
    private var rightDashActive = false

    private var lastUpdateTime: TimeInterval?

    // MARK: Setup

    override func didMove(to view: SKView) {
        backgroundColor = .clear
        buildScene()
        if flagsMonitor == nil {
            startObservingModifierKeys()
        }
    }

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        layoutStaticNodes()
        resetBall()
    }

    private func buildScene() {
        removeAllChildren()

        centerLine = SKShapeNode()
        centerLine.strokeColor = NSColor.white.withAlphaComponent(0.5)
        centerLine.lineWidth = 2
        addChild(centerLine)

        leftPaddle = makePaddle()
        rightPaddle = makePaddle()
        addChild(leftPaddle)
        addChild(rightPaddle)

        ball = SKShapeNode(circleOfRadius: ballRadius)
        ball.fillColor = .white
        ball.strokeColor = .black
        ball.lineWidth = 2
        addChild(ball)

        leftScoreLabel = makeScoreLabel(alignment: .right)
        rightScoreLabel = makeScoreLabel(alignment: .left)
        addChild(leftScoreLabel)
        addChild(rightScoreLabel)

        messageLabel = SKLabelNode()
        messageLabel.verticalAlignmentMode = .center
        messageLabel.isHidden = true
        addChild(messageLabel)

        layoutStaticNodes()
        updateScoreLabels()
        resetBall()
        showServeMessage()
    }

    private func makePaddle() -> SKShapeNode {
        let node = SKShapeNode(rectOf: paddleSize, cornerRadius: 4)
        node.fillColor = paddleBaseColor
        node.strokeColor = .white
        node.lineWidth = 2
        return node
    }

    private func makeScoreLabel(alignment: SKLabelHorizontalAlignmentMode) -> SKLabelNode {
        let label = SKLabelNode(fontNamed: "Helvetica-Bold")
        label.verticalAlignmentMode = .top
        label.horizontalAlignmentMode = alignment
        return label
    }

    private func scoreAttributedString(_ value: Int) -> NSAttributedString {
        outlinedAttributedString("\(value)", fontSize: 16)
    }

    private func outlinedAttributedString(_ text: String, fontSize: CGFloat) -> NSAttributedString {
        NSAttributedString(string: text, attributes: [
            .font: NSFont(name: "Helvetica-Bold", size: fontSize) ?? NSFont.boldSystemFont(ofSize: fontSize),
            .foregroundColor: NSColor.black,
            .strokeColor: NSColor.white,
            .strokeWidth: -3
        ])
    }

    private func layoutStaticNodes() {
        leftPaddle.position = CGPoint(x: paddleMargin, y: size.height / 2)
        rightPaddle.position = CGPoint(x: size.width - paddleMargin, y: size.height / 2)

        // 상단 노치 바로 좌/우, 메뉴바보다 아래쪽에 작게 배치
        // (메뉴바/노치는 항상 최상단 레벨로 그려지므로 그 영역에 겹치면 가려서 안 보임)
        leftScoreLabel.position = CGPoint(x: size.width / 2 - 80, y: size.height - 44)
        rightScoreLabel.position = CGPoint(x: size.width / 2 + 80, y: size.height - 44)

        messageLabel.position = CGPoint(x: size.width / 2, y: size.height / 2 + 80)

        let path = CGMutablePath()
        var y: CGFloat = 0
        while y < size.height {
            path.move(to: CGPoint(x: size.width / 2, y: y))
            path.addLine(to: CGPoint(x: size.width / 2, y: min(y + 12, size.height)))
            y += 24
        }
        centerLine.path = path
    }

    private func currentServer() -> Side {
        switch serveState {
        case .waitingServe(let server): return server
        case .rallying: return .left
        case .roundOver(let winner): return winner
        }
    }

    // MARK: Score

    private func updateScoreLabels() {
        leftScoreLabel.attributedText = scoreAttributedString(leftScore)
        rightScoreLabel.attributedText = scoreAttributedString(rightScore)
    }

    private func resetBall() {
        ball.position = CGPoint(x: size.width / 2, y: size.height / 2)
        ballVelocity = .zero
        ball.fillColor = .white
    }

    private func serveBall(server: Side) {
        let angle = CGFloat.random(in: -0.35...0.35)
        let direction: CGFloat = server == .left ? 1 : -1
        ballVelocity = CGVector(dx: cos(angle) * ballBaseSpeed * direction, dy: sin(angle) * ballBaseSpeed)
        serveState = .rallying
        messageLabel.isHidden = true
    }

    private func handleScore(for side: Side) {
        switch side {
        case .left: leftScore += 1
        case .right: rightScore += 1
        }
        updateScoreLabels()
        resetBall()

        if leftScore >= winScore || rightScore >= winScore {
            let winner: Side = leftScore >= winScore ? .left : .right
            serveState = .roundOver(winner: winner)
            showMessage("\(sideName(winner)) 승리 · R로 재시작")
        } else {
            serveState = .waitingServe(server: side)
            showServeMessage()
        }
    }

    private func showServeMessage() {
        showMessage("\(sideName(currentServer())) 서브")
    }

    private func showMessage(_ text: String) {
        messageLabel.attributedText = outlinedAttributedString(text, fontSize: 14)
        messageLabel.isHidden = false
    }

    private func sideName(_ side: Side) -> String {
        side == .left ? "왼쪽" : "오른쪽"
    }

    private func restartMatch() {
        leftScore = 0
        rightScore = 0
        updateScoreLabels()
        let server: Side = Bool.random() ? .left : .right
        serveState = .waitingServe(server: server)
        resetBall()
        showServeMessage()
    }

    // MARK: Update loop

    override func update(_ currentTime: TimeInterval) {
        let dt: TimeInterval
        if let last = lastUpdateTime {
            dt = min(currentTime - last, 1.0 / 30.0)
        } else {
            dt = 0
        }
        lastUpdateTime = currentTime

        updateCooldowns(dt: dt)
        updatePaddles(dt: dt)

        if serveState == .rallying {
            updateBall(dt: dt)
        }
    }

    private func updateCooldowns(dt: TimeInterval) {
        if leftDashCooldown > 0 { leftDashCooldown = max(0, leftDashCooldown - dt) }
        if rightDashCooldown > 0 { rightDashCooldown = max(0, rightDashCooldown - dt) }
    }

    private func updatePaddles(dt: TimeInterval) {
        let halfHeight = paddleSize.height / 2
        let minY = halfHeight
        let maxY = size.height - halfHeight

        if heldKeys.contains(KeyCode.w) {
            leftPaddle.position.y = min(maxY, leftPaddle.position.y + paddleSpeed * CGFloat(dt))
        }
        if heldKeys.contains(KeyCode.s) {
            leftPaddle.position.y = max(minY, leftPaddle.position.y - paddleSpeed * CGFloat(dt))
        }
        if heldKeys.contains(KeyCode.up) {
            rightPaddle.position.y = min(maxY, rightPaddle.position.y + paddleSpeed * CGFloat(dt))
        }
        if heldKeys.contains(KeyCode.down) {
            rightPaddle.position.y = max(minY, rightPaddle.position.y - paddleSpeed * CGFloat(dt))
        }
    }

    private func updateBall(dt: TimeInterval) {
        ball.position.x += ballVelocity.dx * CGFloat(dt)
        ball.position.y += ballVelocity.dy * CGFloat(dt)

        // 상하 벽 반사
        if ball.position.y - ballRadius <= 0 {
            ball.position.y = ballRadius
            ballVelocity.dy = abs(ballVelocity.dy)
        } else if ball.position.y + ballRadius >= size.height {
            ball.position.y = size.height - ballRadius
            ballVelocity.dy = -abs(ballVelocity.dy)
        }

        // 패들 충돌 (진행 방향의 패들만 검사)
        if ballVelocity.dx < 0 {
            checkPaddleCollision(paddle: leftPaddle, side: .left)
        } else if ballVelocity.dx > 0 {
            checkPaddleCollision(paddle: rightPaddle, side: .right)
        }

        // 득점
        if ball.position.x < -ballRadius * 4 {
            handleScore(for: .right)
        } else if ball.position.x > size.width + ballRadius * 4 {
            handleScore(for: .left)
        }
    }

    private func checkPaddleCollision(paddle: SKShapeNode, side: Side) {
        let halfW = paddleSize.width / 2
        let halfH = paddleSize.height / 2

        let paddleLeft = paddle.position.x - halfW
        let paddleRight = paddle.position.x + halfW
        let paddleTop = paddle.position.y + halfH
        let paddleBottom = paddle.position.y - halfH

        let ballLeft = ball.position.x - ballRadius
        let ballRight = ball.position.x + ballRadius

        let horizontallyOverlapping: Bool
        switch side {
        case .left:
            horizontallyOverlapping = ballLeft <= paddleRight && ball.position.x >= paddleLeft
        case .right:
            horizontallyOverlapping = ballRight >= paddleLeft && ball.position.x <= paddleRight
        }

        guard horizontallyOverlapping,
              ball.position.y + ballRadius >= paddleBottom,
              ball.position.y - ballRadius <= paddleTop else { return }

        let offset = (ball.position.y - paddle.position.y) / halfH
        let clampedOffset = max(-1, min(1, offset))
        let angle = clampedOffset * maxBounceAngle

        let isDashing = side == .left ? leftDashActive : rightDashActive
        let currentSpeed = sqrt(ballVelocity.dx * ballVelocity.dx + ballVelocity.dy * ballVelocity.dy)
        var newSpeed = min(currentSpeed * ballSpeedGrowth, ballMaxSpeed)
        if isDashing {
            newSpeed = min(newSpeed * dashSpeedMultiplier, ballMaxSpeed * dashSpeedMultiplier)
        }

        let direction: CGFloat = side == .left ? 1 : -1
        ballVelocity = CGVector(dx: cos(angle) * newSpeed * direction, dy: sin(angle) * newSpeed)
        ball.fillColor = isDashing ? dashAccentColor : .white

        // 겹침 방지: 패들 바깥으로 밀어냄
        ball.position.x = side == .left ? paddleRight + ballRadius : paddleLeft - ballRadius
    }

    // MARK: Dash

    private func triggerDash(side: Side) {
        guard serveState == .rallying else { return }

        switch side {
        case .left:
            guard leftDashCooldown <= 0 else { return }
            leftDashCooldown = dashCooldownDuration
            leftDashActive = true
            leftPaddle.fillColor = dashAccentColor
            performLunge(node: leftPaddle, direction: 1) { [weak self] in
                guard let self else { return }
                self.leftDashActive = false
                self.leftPaddle.fillColor = self.paddleBaseColor
            }
        case .right:
            guard rightDashCooldown <= 0 else { return }
            rightDashCooldown = dashCooldownDuration
            rightDashActive = true
            rightPaddle.fillColor = dashAccentColor
            performLunge(node: rightPaddle, direction: -1) { [weak self] in
                guard let self else { return }
                self.rightDashActive = false
                self.rightPaddle.fillColor = self.paddleBaseColor
            }
        }
    }

    private func performLunge(node: SKShapeNode, direction: CGFloat, completion: @escaping () -> Void) {
        node.removeAction(forKey: "dash")
        let out = SKAction.moveBy(x: dashLungeDistance * direction, y: 0, duration: dashDuration / 2)
        out.timingMode = .easeOut
        let back = SKAction.moveBy(x: -dashLungeDistance * direction, y: 0, duration: dashDuration / 2)
        back.timingMode = .easeIn
        let sequence = SKAction.sequence([out, back, SKAction.run(completion)])
        node.run(sequence, withKey: "dash")
    }

    // MARK: Input

    override func keyDown(with event: NSEvent) {
        heldKeys.insert(event.keyCode)

        if event.keyCode == KeyCode.f5 {
            restartMatch()
            return
        }

        if event.keyCode == KeyCode.r {
            if case .roundOver = serveState {
                restartMatch()
            }
            return
        }

        if case .waitingServe(let server) = serveState, isServeKey(event.keyCode, for: server) {
            serveBall(server: server)
        }
    }

    private func isServeKey(_ keyCode: UInt16, for server: Side) -> Bool {
        switch server {
        case .left: return keyCode == KeyCode.w || keyCode == KeyCode.s
        case .right: return keyCode == KeyCode.up || keyCode == KeyCode.down
        }
    }

    override func keyUp(with event: NSEvent) {
        heldKeys.remove(event.keyCode)
    }

    // SKScene의 flagsChanged(with:) 오버라이드는 SKView가 안정적으로 포워딩해주지 않는 경우가 있어,
    // 로컬 NSEvent 모니터로 직접 flagsChanged 이벤트를 잡아 강타를 처리한다.
    private var flagsMonitor: Any?

    private func startObservingModifierKeys() {
        flagsMonitor = NSEvent.addLocalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            self?.handleFlagsChanged(event)
            return event
        }
    }

    private func handleFlagsChanged(_ event: NSEvent) {
        let shiftDown = event.modifierFlags.contains(.shift)

        if event.keyCode == KeyCode.leftShift {
            if shiftDown && !leftShiftDown { triggerDash(side: .left) }
            leftShiftDown = shiftDown
        } else if event.keyCode == KeyCode.rightShift {
            if shiftDown && !rightShiftDown { triggerDash(side: .right) }
            rightShiftDown = shiftDown
        }
    }

    deinit {
        if let flagsMonitor {
            NSEvent.removeMonitor(flagsMonitor)
        }
    }
}
