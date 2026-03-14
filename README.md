# Cross-Platform Endless Runner Game Demo (Godot 4)

A demo endless runner built with Godot 4 and GDScript, showcasing procedural level generation, a power-up system, score tracking, and cross-platform export configuration for Android, Windows, and iOS.

## Architecture

The project follows a modular design where each system is handled by a dedicated manager script:

- **GameManager** controls global game state (menu, playing, paused, game over), difficulty scaling, and score persistence.
- **Player** uses lane-based movement with swipe/keyboard input, an animation state machine, and power-up effect handling.
- **ObstacleSpawner** uses object pooling for procedural obstacle and collectible generation, with difficulty-driven spawn rates.
- **UIManager** drives all UI screens (HUD, main menu, game over, pause, shop) and responds to game state changes.
- **Shop** provides a coin-based economy with persistent inventory (extra lives, shields, score multipliers).
- **Leaderboard** stores top 10 local scores and exposes an interface ready for online integration.
- **AdManager** stubs rewarded and interstitial ads, ready for AdMob plugin integration.
- **AudioManager** handles background music and SFX with volume control.

## Cross-Platform Input

Input is mapped to abstract actions (`move_left`, `move_right`, `jump`, `slide`) that bind to both keyboard keys and touch gestures. The player script detects swipe direction on touch devices and maps it to the same lane-change and action logic used by keyboard input.

## Export Targets

Pre-configured export presets are included for:

| Platform | Notes |
|----------|-------|
| Android  | Landscape disabled, min SDK 24, target SDK 34 |
| Windows  | x86_64 desktop build |

iOS export can be added once the project is opened in Godot on macOS with the iOS export template installed.

## How to Run

1. Install [Godot 4.x](https://godotengine.org/download).
2. Open `project.godot` in the Godot editor.
3. Press F5 to run the default scene (`scenes/main_menu.tscn`).

## Project Structure

```
scripts/
  game_manager.gd    # Global game state and difficulty
  player.gd          # Player movement, collision, power-ups
  obstacle_spawner.gd # Procedural generation and object pooling
  coin.gd            # Collectible coin
  power_up.gd        # Power-up pickup and effect
  ui_manager.gd      # All UI screens
  shop.gd            # In-game shop with persistence
  leaderboard.gd     # Local top-10 leaderboard
  ad_manager.gd      # Ad integration stubs
  audio_manager.gd   # Music and SFX

scenes/
  main_menu.tscn     # Main menu scene
  game.tscn          # Core gameplay scene
  game_over.tscn     # Game over screen

export_presets.cfg   # Android and Windows export configs
project.godot        # Godot 4 project configuration
```
