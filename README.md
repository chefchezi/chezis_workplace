# Space Blaster - iOS Arcade Game

Ein klassisches Space-Shooter Arcade-Spiel für iOS, gebaut mit **SwiftUI** und **SpriteKit**.

## Features

- **Beschleunigungssensor-Steuerung** - Neige dein iPhone, um das Raumschiff zu bewegen
- **Automatisches Feuer** - Das Schiff schießt automatisch; tippe für einen Extra-Burst
- **3 Gegnertypen:**
  - Basic (rotes Oval) - 10 Punkte
  - Fast (oranges Dreieck) - 25 Punkte
  - Tank (lila Rechteck) - 50 Punkte
- **Bomben** - rote Geschosse die man ausweichen muss
- **Power-ups** - grüne Sterne für Bonus-Punkte
- **Level-System** - steigendes Tempo ab Level 2
- **Highscore** - wird lokal gespeichert
- **3 Leben** mit visuellem HUD
- **Partikeleffekte** - Triebwerk, Explosionen, Schüsse

## Projektstruktur

```
ArcadeGame/
├── ArcadeGame.xcodeproj/
│   └── project.pbxproj
└── ArcadeGame/
    ├── ArcadeGameApp.swift   # App-Einstiegspunkt
    ├── ContentView.swift     # SwiftUI-Views (Menü, HUD, Game Over)
    ├── GameState.swift       # Spielzustand (Score, Leben, Level)
    ├── GameScene.swift       # SpriteKit-Spiellogik
    └── Info.plist
```

## Öffnen in Xcode

1. `ArcadeGame/ArcadeGame.xcodeproj` in Xcode öffnen
2. Signing-Team einstellen
3. Auf echtem iPhone deployen (Beschleunigungssensor benötigt)

## Anforderungen

- iOS 16.0+
- Xcode 15+
- Swift 5.9+
- Echtes Gerät empfohlen (Beschleunigungssensor)
