import SwiftUI
import SpriteKit

class GameState: ObservableObject {
    @Published var score: Int = 0
    @Published var lives: Int = 3
    @Published var level: Int = 1
    @Published var isGameOver: Bool = false
    @Published var showMenu: Bool = true

    var highScore: Int {
        get { UserDefaults.standard.integer(forKey: "highScore") }
        set {
            if newValue > highScore { UserDefaults.standard.set(newValue, forKey: "highScore") }
        }
    }

    lazy var scene: GameScene = {
        let s = GameScene(size: UIScreen.main.bounds.size)
        s.scaleMode = .resizeFill
        s.gameState = self
        return s
    }()

    func startGame() {
        score = 0
        lives = 3
        level = 1
        isGameOver = false
        showMenu = false
        scene.startGame()
    }

    func showMenuScreen() {
        isGameOver = false
        showMenu = true
        scene.resetToMenu()
    }

    func addScore(_ points: Int) {
        score += points
        highScore = score
        let newLevel = max(1, score / 500 + 1)
        if newLevel != level {
            level = newLevel
            scene.updateDifficulty(level: level)
        }
    }

    func loseLife() {
        lives -= 1
        if lives <= 0 {
            triggerGameOver()
        }
    }

    private func triggerGameOver() {
        highScore = score
        isGameOver = true
        scene.endGame()
    }
}
