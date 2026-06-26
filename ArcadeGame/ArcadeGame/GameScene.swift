import SpriteKit
import CoreMotion
import UIKit

// MARK: - Physics Categories
private enum PhysicsCategory: UInt32 {
    case player   = 1
    case enemy    = 2
    case bullet   = 4
    case bomb     = 8
    case shield   = 16
    case powerup  = 32
}

// MARK: - GameScene
class GameScene: SKScene, SKPhysicsContactDelegate {
    weak var gameState: GameState?

    private var player: SKShapeNode!
    private var motionManager = CMMotionManager()
    private var lastUpdate: TimeInterval = 0
    private var enemySpawnInterval: TimeInterval = 1.4
    private var bombSpawnInterval: TimeInterval = 3.0
    private var timeSinceLastEnemy: TimeInterval = 0
    private var timeSinceLastBomb: TimeInterval = 0
    private var timeSinceLastPowerup: TimeInterval = 0
    private var isPlaying = false
    private var starfield: SKEmitterNode?
    private var shieldNode: SKShapeNode?
    private var hasShield = false
    private var autoFireTimer: Timer?

    // MARK: - Setup
    override func didMove(to view: SKView) {
        setupPhysics()
        setupBackground()
    }

    private func setupPhysics() {
        physicsWorld.gravity = .zero
        physicsWorld.contactDelegate = self
    }

    private func setupBackground() {
        backgroundColor = UIColor(red: 0.02, green: 0.02, blue: 0.08, alpha: 1)
        addStars()
    }

    private func addStars() {
        for _ in 0..<120 {
            let star = SKShapeNode(circleOfRadius: CGFloat.random(in: 0.5...2))
            star.position = CGPoint(x: CGFloat.random(in: 0...size.width),
                                    y: CGFloat.random(in: 0...size.height))
            star.fillColor = .white
            star.strokeColor = .clear
            star.alpha = CGFloat.random(in: 0.2...0.9)
            star.name = "star"
            addChild(star)
            let twinkle = SKAction.sequence([
                SKAction.fadeAlpha(to: CGFloat.random(in: 0.1...0.4), duration: CGFloat.random(in: 0.5...2)),
                SKAction.fadeAlpha(to: CGFloat.random(in: 0.6...1.0), duration: CGFloat.random(in: 0.5...2))
            ])
            star.run(SKAction.repeatForever(twinkle))
        }
    }

    // MARK: - Player
    private func createPlayer() {
        player = buildShipShape()
        player.position = CGPoint(x: size.width / 2, y: 120)
        player.name = "player"

        let body = SKPhysicsBody(circleOfRadius: 20)
        body.isDynamic = true
        body.categoryBitMask = PhysicsCategory.player.rawValue
        body.contactTestBitMask = PhysicsCategory.enemy.rawValue | PhysicsCategory.bomb.rawValue
        body.collisionBitMask = 0
        body.affectedByGravity = false
        player.physicsBody = body

        addChild(player)
        addEngineParticles(to: player)
    }

    private func buildShipShape() -> SKShapeNode {
        let path = CGMutablePath()
        path.move(to: CGPoint(x: 0, y: 30))
        path.addLine(to: CGPoint(x: -18, y: -20))
        path.addLine(to: CGPoint(x: -8, y: -12))
        path.addLine(to: CGPoint(x: 0, y: -6))
        path.addLine(to: CGPoint(x: 8, y: -12))
        path.addLine(to: CGPoint(x: 18, y: -20))
        path.closeSubpath()

        let shape = SKShapeNode(path: path)
        shape.fillColor = UIColor(red: 0.2, green: 0.8, blue: 1.0, alpha: 1)
        shape.strokeColor = UIColor(red: 0.4, green: 1.0, blue: 1.0, alpha: 1)
        shape.lineWidth = 1.5
        shape.glowWidth = 3
        return shape
    }

    private func addEngineParticles(to node: SKNode) {
        let emitter = SKEmitterNode()
        emitter.particleBirthRate = 40
        emitter.particleLifetime = 0.4
        emitter.particleSpeed = 80
        emitter.particleSpeedRange = 30
        emitter.emissionAngle = .pi * 1.5
        emitter.emissionAngleRange = 0.3
        emitter.particleScale = 0.04
        emitter.particleScaleRange = 0.02
        emitter.particleScaleSpeed = -0.05
        emitter.particleColor = UIColor(red: 0.4, green: 0.8, blue: 1.0, alpha: 1)
        emitter.particleColorBlendFactor = 1
        emitter.particleAlpha = 0.8
        emitter.particleAlphaSpeed = -2
        emitter.particleAlphaRange = 0.2
        emitter.position = CGPoint(x: 0, y: -18)
        emitter.name = "engine"
        node.addChild(emitter)
    }

    // MARK: - Game Control
    func startGame() {
        removeAllGameObjects()
        createPlayer()
        startMotionTracking()
        startAutoFire()
        isPlaying = true
        timeSinceLastEnemy = 0
        timeSinceLastBomb = 0
        timeSinceLastPowerup = 0
        enemySpawnInterval = 1.4
        bombSpawnInterval = 3.0
    }

    func endGame() {
        isPlaying = false
        stopMotionTracking()
        stopAutoFire()
        player?.run(SKAction.sequence([
            explodeAction(),
            SKAction.removeFromParent()
        ]))
    }

    func resetToMenu() {
        isPlaying = false
        stopMotionTracking()
        stopAutoFire()
        removeAllGameObjects()
    }

    private func removeAllGameObjects() {
        children.filter { $0.name != "star" }.forEach { $0.removeFromParent() }
    }

    func updateDifficulty(level: Int) {
        enemySpawnInterval = max(0.35, 1.4 - Double(level - 1) * 0.12)
        bombSpawnInterval = max(1.2, 3.0 - Double(level - 1) * 0.2)
    }

    // MARK: - Motion
    private func startMotionTracking() {
        guard motionManager.isAccelerometerAvailable else { return }
        motionManager.accelerometerUpdateInterval = 1.0 / 60.0
        motionManager.startAccelerometerUpdates()
    }

    private func stopMotionTracking() {
        motionManager.stopAccelerometerUpdates()
    }

    // MARK: - Auto Fire
    private func startAutoFire() {
        autoFireTimer = Timer.scheduledTimer(withTimeInterval: 0.35, repeats: true) { [weak self] _ in
            self?.fireBullet()
        }
    }

    private func stopAutoFire() {
        autoFireTimer?.invalidate()
        autoFireTimer = nil
    }

    // MARK: - Shooting
    private func fireBullet() {
        guard isPlaying, let player = player else { return }

        let bullet = SKShapeNode(circleOfRadius: 4)
        bullet.position = CGPoint(x: player.position.x, y: player.position.y + 32)
        bullet.fillColor = UIColor(red: 1, green: 0.9, blue: 0.2, alpha: 1)
        bullet.strokeColor = .clear
        bullet.glowWidth = 6
        bullet.name = "bullet"

        let body = SKPhysicsBody(circleOfRadius: 4)
        body.isDynamic = true
        body.categoryBitMask = PhysicsCategory.bullet.rawValue
        body.contactTestBitMask = PhysicsCategory.enemy.rawValue
        body.collisionBitMask = 0
        body.affectedByGravity = false
        body.linearDamping = 0
        bullet.physicsBody = body

        addChild(bullet)

        let move = SKAction.moveBy(x: 0, y: size.height, duration: 0.7)
        bullet.run(SKAction.sequence([move, SKAction.removeFromParent()]))

        if let impact = SKEmitterNode() as SKEmitterNode? {
            impact.particleBirthRate = 60
            impact.particleLifetime = 0.08
            impact.particleSpeed = 30
            impact.emissionAngle = .pi / 2
            impact.emissionAngleRange = 0.6
            impact.particleScale = 0.02
            impact.particleColor = UIColor(red: 1, green: 1, blue: 0, alpha: 1)
            impact.particleColorBlendFactor = 1
            impact.particleAlpha = 0.9
            impact.particleAlphaSpeed = -10
            impact.position = CGPoint(x: 0, y: 0)
            bullet.addChild(impact)
        }
    }

    // MARK: - Enemies
    private func spawnEnemy() {
        let types: [EnemyType] = [.basic, .basic, .fast, .tank]
        let type = types.randomElement()!

        let enemy = createEnemyNode(type: type)
        let x = CGFloat.random(in: 30...(size.width - 30))
        enemy.position = CGPoint(x: x, y: size.height + 30)

        let body = SKPhysicsBody(circleOfRadius: type.radius)
        body.isDynamic = true
        body.categoryBitMask = PhysicsCategory.enemy.rawValue
        body.contactTestBitMask = PhysicsCategory.bullet.rawValue | PhysicsCategory.player.rawValue
        body.collisionBitMask = 0
        body.affectedByGravity = false
        enemy.physicsBody = body

        addChild(enemy)

        let duration = type.speed
        let path = zigzagPath(for: enemy.position, width: 80, steps: 3, targetY: -50)
        let follow = SKAction.follow(path, asOffset: false, orientToPath: false, duration: duration)
        enemy.run(SKAction.sequence([follow, SKAction.removeFromParent()]))
    }

    private func zigzagPath(for start: CGPoint, width: CGFloat, steps: Int, targetY: CGFloat) -> CGPath {
        let path = CGMutablePath()
        path.move(to: start)
        let dy = (start.y - abs(targetY)) / CGFloat(steps)
        for i in 1...steps {
            let y = start.y - dy * CGFloat(i)
            let x = i % 2 == 0 ? start.x - width / 2 : start.x + width / 2
            path.addLine(to: CGPoint(x: max(30, min(size.width - 30, x)), y: y))
        }
        path.addLine(to: CGPoint(x: start.x, y: targetY))
        return path
    }

    private enum EnemyType {
        case basic, fast, tank

        var radius: CGFloat {
            switch self { case .basic: return 18; case .fast: return 14; case .tank: return 24 }
        }
        var speed: TimeInterval {
            switch self { case .basic: return 4.0; case .fast: return 2.2; case .tank: return 5.5 }
        }
        var color: UIColor {
            switch self {
            case .basic: return UIColor(red: 1, green: 0.3, blue: 0.3, alpha: 1)
            case .fast:  return UIColor(red: 1, green: 0.7, blue: 0.1, alpha: 1)
            case .tank:  return UIColor(red: 0.6, green: 0.2, blue: 0.9, alpha: 1)
            }
        }
        var points: Int {
            switch self { case .basic: return 10; case .fast: return 25; case .tank: return 50 }
        }
    }

    private func createEnemyNode(type: EnemyType) -> SKShapeNode {
        let path = CGMutablePath()
        switch type {
        case .basic:
            path.addEllipse(in: CGRect(x: -18, y: -12, width: 36, height: 24))
        case .fast:
            path.move(to: CGPoint(x: 0, y: -14))
            path.addLine(to: CGPoint(x: 14, y: 10))
            path.addLine(to: CGPoint(x: -14, y: 10))
            path.closeSubpath()
        case .tank:
            path.addRoundedRect(in: CGRect(x: -22, y: -16, width: 44, height: 32), cornerWidth: 8, cornerHeight: 8)
        }

        let node = SKShapeNode(path: path)
        node.fillColor = type.color
        node.strokeColor = type.color.withAlphaComponent(0.5)
        node.lineWidth = 2
        node.glowWidth = 4
        node.name = "enemy_\(type)"

        let points = type.points
        node.userData = NSMutableDictionary()
        node.userData?["points"] = points
        node.userData?["type"] = "\(type)"

        return node
    }

    // MARK: - Bombs
    private func spawnBomb() {
        let bomb = SKShapeNode(circleOfRadius: 8)
        bomb.position = CGPoint(x: CGFloat.random(in: 30...(size.width - 30)), y: size.height + 10)
        bomb.fillColor = UIColor(red: 1, green: 0.2, blue: 0.2, alpha: 1)
        bomb.strokeColor = .orange
        bomb.lineWidth = 2
        bomb.glowWidth = 8
        bomb.name = "bomb"

        let body = SKPhysicsBody(circleOfRadius: 8)
        body.isDynamic = true
        body.categoryBitMask = PhysicsCategory.bomb.rawValue
        body.contactTestBitMask = PhysicsCategory.player.rawValue
        body.collisionBitMask = 0
        body.affectedByGravity = false
        bomb.physicsBody = body

        addChild(bomb)
        bomb.run(SKAction.sequence([
            SKAction.moveTo(y: -20, duration: 3.5),
            SKAction.removeFromParent()
        ]))

        let pulse = SKAction.sequence([
            SKAction.scale(to: 1.3, duration: 0.3),
            SKAction.scale(to: 1.0, duration: 0.3)
        ])
        bomb.run(SKAction.repeatForever(pulse))
    }

    // MARK: - Powerups
    private func spawnPowerup() {
        let powerup = SKShapeNode(rectOf: CGSize(width: 28, height: 28), cornerRadius: 6)
        powerup.position = CGPoint(x: CGFloat.random(in: 40...(size.width - 40)), y: size.height + 20)
        powerup.fillColor = UIColor(red: 0.1, green: 0.9, blue: 0.4, alpha: 1)
        powerup.strokeColor = .white
        powerup.lineWidth = 2
        powerup.glowWidth = 8
        powerup.name = "powerup"

        let label = SKLabelNode(text: "★")
        label.fontSize = 18
        label.verticalAlignmentMode = .center
        label.horizontalAlignmentMode = .center
        powerup.addChild(label)

        addChild(powerup)
        powerup.run(SKAction.sequence([
            SKAction.moveTo(y: -20, duration: 5.0),
            SKAction.removeFromParent()
        ]))
        powerup.run(SKAction.repeatForever(SKAction.rotate(byAngle: .pi * 2, duration: 2)))
    }

    // MARK: - Tap to shoot extra burst
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard isPlaying else { return }
        fireBullet()
        fireBullet()
    }

    // MARK: - Update
    override func update(_ currentTime: TimeInterval) {
        guard isPlaying else { return }
        let dt = lastUpdate == 0 ? 0 : currentTime - lastUpdate
        lastUpdate = currentTime

        movePlayerWithAccelerometer()

        timeSinceLastEnemy += dt
        if timeSinceLastEnemy >= enemySpawnInterval {
            timeSinceLastEnemy = 0
            spawnEnemy()
        }

        timeSinceLastBomb += dt
        if timeSinceLastBomb >= bombSpawnInterval {
            timeSinceLastBomb = 0
            spawnBomb()
        }

        timeSinceLastPowerup += dt
        if timeSinceLastPowerup >= 8.0 {
            timeSinceLastPowerup = 0
            if Bool.random() { spawnPowerup() }
        }

        clampPlayer()
    }

    private func movePlayerWithAccelerometer() {
        guard let data = motionManager.accelerometerData else { return }
        let dx = CGFloat(data.acceleration.x) * 18
        player?.position.x += dx
    }

    private func clampPlayer() {
        guard let player = player else { return }
        player.position.x = max(30, min(size.width - 30, player.position.x))
    }

    // MARK: - Contacts
    func didBegin(_ contact: SKPhysicsContact) {
        let a = contact.bodyA
        let b = contact.bodyB

        if isContact(a, b, cat1: .bullet, cat2: .enemy) {
            let bullet = a.categoryBitMask == PhysicsCategory.bullet.rawValue ? a.node : b.node
            let enemy  = a.categoryBitMask == PhysicsCategory.enemy.rawValue  ? a.node : b.node
            handleBulletHit(bullet: bullet, enemy: enemy)
        }

        if isContact(a, b, cat1: .player, cat2: .enemy) {
            let enemy = a.categoryBitMask == PhysicsCategory.enemy.rawValue ? a.node : b.node
            handlePlayerHit(from: enemy)
        }

        if isContact(a, b, cat1: .player, cat2: .bomb) {
            let bomb = a.categoryBitMask == PhysicsCategory.bomb.rawValue ? a.node : b.node
            bomb?.removeFromParent()
            handlePlayerHit(from: nil)
        }

        if isContact(a, b, cat1: .player, cat2: .powerup) {
            let powerup = a.categoryBitMask == PhysicsCategory.powerup.rawValue ? a.node : b.node
            powerup?.removeFromParent()
            collectPowerup()
        }
    }

    private func isContact(_ a: SKPhysicsBody, _ b: SKPhysicsBody, cat1: PhysicsCategory, cat2: PhysicsCategory) -> Bool {
        return (a.categoryBitMask == cat1.rawValue && b.categoryBitMask == cat2.rawValue) ||
               (a.categoryBitMask == cat2.rawValue && b.categoryBitMask == cat1.rawValue)
    }

    private func handleBulletHit(bullet: SKNode?, enemy: SKNode?) {
        guard let bullet = bullet, let enemy = enemy else { return }
        let points = (enemy.userData?["points"] as? Int) ?? 10
        bullet.removeFromParent()
        spawnExplosion(at: enemy.position, color: enemy.childNode(withName: "") != nil ? .orange : .orange)
        enemy.removeFromParent()
        DispatchQueue.main.async { self.gameState?.addScore(points) }
    }

    private func handlePlayerHit(from enemy: SKNode?) {
        enemy?.removeFromParent()
        guard isPlaying else { return }
        flashPlayer()
        DispatchQueue.main.async { self.gameState?.loseLife() }
    }

    private func collectPowerup() {
        let label = SKLabelNode(text: "+SCHILD")
        label.fontName = "Menlo-Bold"
        label.fontSize = 20
        label.fontColor = .green
        label.position = player.position
        addChild(label)
        label.run(SKAction.sequence([
            SKAction.moveBy(x: 0, y: 60, duration: 0.8),
            SKAction.fadeOut(withDuration: 0.3),
            SKAction.removeFromParent()
        ]))
        DispatchQueue.main.async { self.gameState?.addScore(100) }
    }

    private func flashPlayer() {
        guard let player = player else { return }
        let flash = SKAction.sequence([
            SKAction.colorize(with: .red, colorBlendFactor: 1, duration: 0.08),
            SKAction.colorize(with: .clear, colorBlendFactor: 0, duration: 0.08)
        ])
        player.run(SKAction.repeat(flash, count: 4))
    }

    // MARK: - Explosion
    private func spawnExplosion(at position: CGPoint, color: UIColor) {
        for _ in 0..<12 {
            let particle = SKShapeNode(circleOfRadius: CGFloat.random(in: 2...5))
            particle.position = position
            particle.fillColor = [UIColor.orange, UIColor.red, UIColor.yellow].randomElement()!
            particle.strokeColor = .clear
            particle.glowWidth = 4
            addChild(particle)

            let angle = CGFloat.random(in: 0...(2 * .pi))
            let dist  = CGFloat.random(in: 20...70)
            let dx = cos(angle) * dist
            let dy = sin(angle) * dist
            particle.run(SKAction.sequence([
                SKAction.group([
                    SKAction.moveBy(x: dx, y: dy, duration: 0.4),
                    SKAction.fadeOut(withDuration: 0.4),
                    SKAction.scale(to: 0.1, duration: 0.4)
                ]),
                SKAction.removeFromParent()
            ]))
        }

        let flash = SKShapeNode(circleOfRadius: 30)
        flash.position = position
        flash.fillColor = UIColor.white.withAlphaComponent(0.8)
        flash.strokeColor = .clear
        addChild(flash)
        flash.run(SKAction.sequence([
            SKAction.fadeOut(withDuration: 0.15),
            SKAction.removeFromParent()
        ]))
    }

    private func explodeAction() -> SKAction {
        return SKAction.run { [weak self] in
            guard let self = self, let player = self.player else { return }
            self.spawnExplosion(at: player.position, color: .cyan)
        }
    }
}
