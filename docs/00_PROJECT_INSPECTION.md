# Stage 0 — Existing Project Inspection

Date: 2026-12-18

## Toolchain

| Item | Value |
|---|---|
| Flutter | 3.41.6 (user-branch channel, framework rev db50e20168, 2026-03-25) |
| Dart | 3.11.4 |
| SDK constraint | `^3.11.3` |
| DevTools | 2.54.2 |

## Repository state

The repository is an **unmodified `flutter create` template**. It is not under git.

| Area | Current state | Verdict |
|---|---|---|
| `lib/` | Only `main.dart` (122-line counter demo) | Replace |
| `test/` | Only `widget_test.dart` (counter test) | Replace |
| Dependencies | `cupertino_icons` only; dev: `flutter_lints ^6.0.0` | Add the game stack (see ARCHITECTURE.md §9) |
| Architecture | None | Build from scratch |
| State management | None (`setState`) | Riverpod |
| Navigation | None (single `MaterialApp.home`) | go_router |
| Asset pipeline | No `assets:` section, no fonts | Create |
| Local database | None | Hive CE |
| Lints | `package:flutter_lints/flutter.yaml`, no custom rules | Keep; add stricter rules |
| Android | Kotlin DSL Gradle, namespace/applicationId `com.the_lazy_bear_club.farm_game`, min/target/compile SDK delegated to Flutter defaults, no orientation lock | Keep; lock to landscape |
| iOS | Deployment target 13.0; Info.plist allows Portrait + Landscape on iPhone and all 4 orientations on iPad | Keep; landscape only plus `UIRequiresFullScreen` |
| Other platforms | linux/macos/web/windows folders present | Leave alone; macOS is handy for fast desktop iteration, but they are not release targets |

## Reusable components

- Platform scaffolding (Android Gradle setup, iOS Runner, launcher icons placeholder).
- `analysis_options.yaml` baseline.
- Package name / bundle id.

## Missing systems (everything game-related)

1. App shell: router, theme, landscape lock, boot/loading sequence.
2. Data catalog: crops, fruits, flowers, animals, items, recipes, vehicles, locations, upgrades, decorations, levels.
3. Domain engine: crop growth, orchard, animal care, harvesting, inventory, processing, vehicles, market, progression, rewards, decorations.
4. Persistence: save/restore, migrations, lifecycle flush.
5. Art: painted asset kit, every illustrated asset, animation rigs.
6. Audio: ambient, SFX, animal sounds, voice lines, AudioManager.
7. Screens: home, farm map, eight location scenes, mission select, rewards, inventory, avatar, decorations, settings, parental gate.
8. 100 missions + tutorial system.
9. Tests: unit, widget, playthrough simulation, integration.
10. Release configuration: orientation, icons, splash, Families/Kids-category compliance.
