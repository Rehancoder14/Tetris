# 🎮 Flutter Tetris

A **fully functional Tetris game** built entirely in **Flutter** — featuring block rotation, soft/hard drop, ghost preview, score tracking, level progression, and persistent **high score saving** using `SharedPreferences`.

---

## 🚀 Features

✅ Classic Tetris mechanics (move, rotate, drop)  
✅ Ghost piece preview  
✅ Scoring system (landing + line clears)  
✅ High score persistence using `SharedPreferences`  
✅ Game over triggers when blocks reach top 3 rows  
✅ Works on **Android**, **iOS**, **Web**, and **Desktop**  
✅ Modern dark-themed UI  

---

## 🧱 Game Rules

| Action | Points | Description |
|--------|--------|-------------|
| Piece lands on ground | +10 | Each time a tetromino locks into place |
| Full line cleared | +50 | Each full horizontal line gives bonus |
| Game Over | — | When blocks reach the top 3 visible rows |

---

## 🧩 Controls

| Control | Description |
|----------|-------------|
| ⬅️ Left Arrow | Move piece left |
| ➡️ Right Arrow | Move piece right |
| 🔄 Rotate | Rotate piece clockwise |
| ⬇️ Down Arrow | Soft drop (faster fall) |
| ⏬ Double Down | Hard drop (instantly lock piece) |
| ⏸️ Pause / ▶️ Resume | Control the game loop |
| 🔁 Reset | Restart the game |
| 🗑️ Clear High Score | Reset saved high score |

---

## 🧮 Scoring, Levels, and Speed

- Level increases every **10 cleared lines**
- Game speed increases as level rises
- Score and level persist only for the current game
- **High score is saved permanently** via SharedPreferences

---

## 💾 Persistent Storage

The game uses the [`shared_preferences`](https://pub.dev/packages/shared_preferences) package to save and load the **highest score** across sessions.

File used:  
```dart
lib/prefs_service.dart
