import SwiftUI
import SpriteKit

struct ContentView: View {
    @StateObject private var gameState = GameState()

    var body: some View {
        ZStack {
            SpriteView(scene: gameState.scene)
                .ignoresSafeArea()

            if gameState.showMenu {
                MenuOverlay(gameState: gameState)
            } else if gameState.isGameOver {
                GameOverOverlay(gameState: gameState)
            } else {
                HUDView(gameState: gameState)
            }
        }
        .background(Color.black)
    }
}

struct MenuOverlay: View {
    @ObservedObject var gameState: GameState

    var body: some View {
        ZStack {
            Color.black.opacity(0.85).ignoresSafeArea()
            VStack(spacing: 32) {
                Text("SPACE BLASTER")
                    .font(.system(size: 42, weight: .black, design: .monospaced))
                    .foregroundStyle(
                        LinearGradient(colors: [.cyan, .purple], startPoint: .leading, endPoint: .trailing)
                    )
                    .shadow(color: .cyan, radius: 12)

                VStack(spacing: 8) {
                    Text("Bewege das Schiff")
                        .font(.system(.body, design: .monospaced))
                        .foregroundColor(.gray)
                    Text("Tippe zum Schießen")
                        .font(.system(.body, design: .monospaced))
                        .foregroundColor(.gray)
                }

                Button {
                    gameState.startGame()
                } label: {
                    Text("SPIELEN")
                        .font(.system(size: 22, weight: .bold, design: .monospaced))
                        .foregroundColor(.black)
                        .padding(.horizontal, 48)
                        .padding(.vertical, 16)
                        .background(
                            Capsule().fill(LinearGradient(colors: [.cyan, .blue], startPoint: .leading, endPoint: .trailing))
                        )
                        .shadow(color: .cyan, radius: 8)
                }

                if gameState.highScore > 0 {
                    Text("HIGHSCORE: \(gameState.highScore)")
                        .font(.system(.headline, design: .monospaced))
                        .foregroundColor(.yellow)
                }
            }
        }
    }
}

struct GameOverOverlay: View {
    @ObservedObject var gameState: GameState

    var body: some View {
        ZStack {
            Color.black.opacity(0.85).ignoresSafeArea()
            VStack(spacing: 28) {
                Text("GAME OVER")
                    .font(.system(size: 44, weight: .black, design: .monospaced))
                    .foregroundColor(.red)
                    .shadow(color: .red, radius: 16)

                VStack(spacing: 8) {
                    Text("PUNKTE: \(gameState.score)")
                        .font(.system(size: 26, weight: .bold, design: .monospaced))
                        .foregroundColor(.white)
                    if gameState.score >= gameState.highScore && gameState.score > 0 {
                        Text("NEUER HIGHSCORE!")
                            .font(.system(.headline, design: .monospaced))
                            .foregroundColor(.yellow)
                            .shadow(color: .yellow, radius: 6)
                    } else {
                        Text("HIGHSCORE: \(gameState.highScore)")
                            .font(.system(.headline, design: .monospaced))
                            .foregroundColor(.gray)
                    }
                }

                HStack(spacing: 20) {
                    Button {
                        gameState.startGame()
                    } label: {
                        Text("NOCHMAL")
                            .font(.system(size: 18, weight: .bold, design: .monospaced))
                            .foregroundColor(.black)
                            .padding(.horizontal, 28)
                            .padding(.vertical, 14)
                            .background(Capsule().fill(Color.cyan))
                            .shadow(color: .cyan, radius: 6)
                    }

                    Button {
                        gameState.showMenuScreen()
                    } label: {
                        Text("MENÜ")
                            .font(.system(size: 18, weight: .bold, design: .monospaced))
                            .foregroundColor(.cyan)
                            .padding(.horizontal, 28)
                            .padding(.vertical, 14)
                            .background(Capsule().stroke(Color.cyan, lineWidth: 2))
                    }
                }
            }
        }
    }
}

struct HUDView: View {
    @ObservedObject var gameState: GameState

    var body: some View {
        VStack {
            HStack {
                Text("SCORE: \(gameState.score)")
                    .font(.system(.headline, design: .monospaced))
                    .foregroundColor(.cyan)
                    .shadow(color: .cyan, radius: 4)
                Spacer()
                HStack(spacing: 6) {
                    ForEach(0..<3) { i in
                        Image(systemName: i < gameState.lives ? "heart.fill" : "heart")
                            .foregroundColor(i < gameState.lives ? .red : .gray)
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 60)

            Spacer()

            Text("LEVEL \(gameState.level)")
                .font(.system(.caption, design: .monospaced))
                .foregroundColor(.purple)
                .padding(.bottom, 8)
        }
    }
}
