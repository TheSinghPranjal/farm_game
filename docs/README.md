# Little Farm – Happy Harvest: Specification Set

Stage 0 and Stage 1 deliverables. Read in this order:

| # | Document | Purpose |
|---|---|---|
| 0 | [00_PROJECT_INSPECTION.md](00_PROJECT_INSPECTION.md) | What exists today, what's missing |
| 1 | [ARCHITECTURE.md](ARCHITECTURE.md) | Layers, services, data flow diagrams, state, routing, dependencies |
| 2 | [GAME_DESIGN_DOCUMENT.md](GAME_DESIGN_DOCUMENT.md) | Pillars, loop, modes, economy, characters, education |
| 3 | [FARM_WORLD_MAP.md](FARM_WORLD_MAP.md) | Map layout, locations, unlocks, camera |
| 4 | [FEATURE_BREAKDOWN.md](FEATURE_BREAKDOWN.md) | Feature list F-01…F-23 and build order |
| 5 | [ENTITY_MODELS.md](ENTITY_MODELS.md) | Catalog definitions, runtime state, invariants |
| 6 | [CROP_GROWTH_SPECIFICATION.md](CROP_GROWTH_SPECIFICATION.md) | Plot/row/orchard/flower state machines, 12 crops, 8 fruits |
| 7 | [ANIMAL_CARE_SPECIFICATION.md](ANIMAL_CARE_SPECIFICATION.md) | Care sequences for 8 animals, fish, bees |
| 8 | [VEHICLE_GAMEPLAY_SPECIFICATION.md](VEHICLE_GAMEPLAY_SPECIFICATION.md) | 4 vehicles, path driving, delivery |
| 9 | [PRODUCT_PROCESSING_SPECIFICATION.md](PRODUCT_PROCESSING_SPECIFICATION.md) | 10 recipes, gestures, sessions |
| 10 | [MARKET_ORDER_SPECIFICATION.md](MARKET_ORDER_SPECIFICATION.md) | Order lifecycle, validation, rewards |
| 11 | [LEVEL_PROGRESSION_SPECIFICATION.md](LEVEL_PROGRESSION_SPECIFICATION.md) | All 100 missions, upgrades, decorations, economy |
| 12 | [ASSET_BIBLE.md](ASSET_BIBLE.md) | Art pipeline, style, palette, ~420-asset inventory, prompts, audio list |
| 12b | [ASSET_CATALOG.md](ASSET_CATALOG.md) | Generated list of every painted asset and rig (614 assets, 21 rigs) |
| 13 | [ANIMATION_SPECIFICATION.md](ANIMATION_SPECIFICATION.md) | Techniques, timings, per-system animations, budgets |
| 14 | [SAVE_GAME_SPECIFICATION.md](SAVE_GAME_SPECIFICATION.md) | Hive storage, triggers, recovery, migrations |
| 15 | [TESTING_STRATEGY.md](TESTING_STRATEGY.md) | Test pyramid, required cases, simulation, QA |

## Key decisions

1. **Single immutable `FarmState` with an action → event pipeline.** Services are pure Dart, which keeps them testable and lets a headless bot play all 100 missions in CI.
2. **No real-time growth.** Growth is action-driven with short animations, and interrupted growth resolves forward to "ready".
3. **Free inputs.** Seeds, water, feed and fuel are unlimited, so a child can never be stuck. Missions carry `grantOnStart` safety nets.
4. **Hybrid art pipeline.** A procedural "Storybook Brush" CustomPainter kit ships as the art, and any asset can be replaced by a PNG later without code changes.
5. **No Flame.** Driving is path-following under the finger.
6. **Hive CE storing a JSON blob,** with a backup slot and sanitisation on load.
7. **Riverpod without codegen; go_router; audioplayers; flutter_tts for voice until recorded VO exists.**

## Decisions (2026-12-18)

Art: code-drawn Storybook Brush kit. Voice: on-device TTS. Language: English only for v1.

## Former open decisions

1. **Art pipeline:** ship with procedural painted art (recommended starting point), or supply or generate PNG illustrations from the ASSET_BIBLE prompts?
2. **Music and voice:** commissioned or CC0 music tracks and a recorded voice-over, or on-device TTS plus simple synthesized SFX for v1?
3. **Localisation:** English only for v1?

## Build status

| Stage | Status |
|---|---|
| 0–1 Inspection and architecture | done |
| 2 Artwork (code-drawn) | done: 614 assets, 21 rigs (ASSET_CATALOG.md) |
| 3 Core engine | done: catalog data, FarmState, 13 domain services, save/load with recovery, Riverpod controller; 112 engine tests including a 10,000-action fuzz test |
| 4 Screens | next |
| 5 100 missions | pending; the 1→100 playthrough simulator lands with the level data |
| 6 Animation and audio polish | pending |
| 7 Release tests and builds | pending |
