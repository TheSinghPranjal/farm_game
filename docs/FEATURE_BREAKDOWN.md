# Feature Breakdown

Each feature lists its domain components, presentation components, and acceptance checks. The IDs (F-xx) are used in TESTING_STRATEGY.md.

| ID | Feature | Domain | Presentation | Acceptance |
|---|---|---|---|---|
| F-01 | App shell & boot | CatalogLoader, SaveGameManager.load | BootScreen, router, theme, landscape lock | Cold start < 3 s on a mid-range device; restores the exact last state |
| F-02 | Home screen | – | HomeScreen (painted farm panorama, farmer, tractor, Play/Continue/Free/Settings) | Play goes to the map; Continue resumes the active mission's location |
| F-03 | Farm map | FarmMapManager | FarmMapScreen, hotspots, camera zoom, badges | All 8 locations selectable when unlocked; locked ones wiggle |
| F-04 | Vegetable field | CropGrowthService, HarvestManager | VegetableFieldScene, PlotWidget, ToolTray (hoe, seed pouch, watering can, basket), weed sprites | Full cycle for 10 crops; immature harvest rejected gently |
| F-05 | Orchard | OrchardService, HarvestManager | OrchardScene, TreeWidget, DryLeaf sprites, FruitBasket | 8 fruit plants pickable; basket fills; inventory updates |
| F-06 | Flower garden | FlowerGardenService | FlowerGardenScene, bouquet ribbon tie | 5 flowers, bouquet into inventory |
| F-07 | Animal barn | AnimalCareService, HarvestManager | BarnScene (pens), AnimalCareScene per animal, care tools | 8 animals each with a full care sequence; products collected |
| F-08 | Pond & bee garden | AnimalCareService (fish, bees) | PondScene, BeeGardenScene | Fish fed (happy splash); honey collected after bee flowers planted |
| F-09 | Workshop | ProductProcessingService | WorkshopScene (station picker), RecipeStation scenes (10) | Each recipe consumes inputs and produces output; cancel refunds |
| F-10 | Tractor field | VehicleGameController, CropGrowthService (rows) | VehicleShed (pick vehicle + attachment), DriveScene (path drag), trailer | Plough, seed, water, harvest rows; trailer unload to inventory |
| F-11 | Delivery | VehicleGameController, MarketOrderManager | DeliveryRouteScene (road drag, crates) | Truck arrives, crates unload, order marked delivered |
| F-12 | Market | MarketOrderManager, RewardManager | MarketScene, CustomerWidget (picture bubble), basket DragTarget, coin burst | Correct items accepted, wrong items bounce, reward granted once |
| F-13 | Inventory | InventoryManager | Pantry/barn-storage overlay (shelves, crates, baskets) | Real-time counts, no negatives, categories as shelves |
| F-14 | Missions & tutorial | FarmProgressionManager, TutorialDirector | MissionPathScreen, MissionBanner (picture objective), HandPointer, voice hints | 100 missions; progressive unlocks; always a next step |
| F-15 | Rewards | RewardManager | RewardScreen (stars, coins, sticker, unlock reveal) | Idempotent rewards; persistent |
| F-16 | Expansion & decoration | FarmDecorationManager | UpgradeSign on map, ConstructionAnimation, DecorateMode | 18 upgrades with visible art changes; 24 decoration slots |
| F-17 | Avatar | Player profile | AvatarScreen (wardrobe tray, live preview) | 7 customization categories; persists |
| F-18 | Collection book | discoveredItems, stickers | CollectionScreen (pages per category, source→product chains) | Shows discovered items with voice names |
| F-19 | Settings & parental gate | Settings slice | ParentalGate, SettingsScreen (5 audio toggles, haptics, reset, privacy) | Gate blocks children; toggles persist and take effect immediately |
| F-20 | Audio & haptics | AudioManager, HapticsManager | – | Channel toggles honoured; voice ducks music; no clipping |
| F-21 | Persistence | SaveGameManager | – | Every committed action saved; restart restores exactly; corruption recovery |
| F-22 | Game modes | session.mode | Mode chooser on Home | Free Farm, Market Day, Animals and Tractor work without missions |
| F-23 | Seasons (visual) | derived from completed missions | Map/scene tint & props | Visual only, no gameplay impact |

## Build order (maps to Stages 3–7)

1. F-01 shell + F-21 persistence + catalog (Stage 3 foundation)
2. Domain services for F-04…F-16 with unit tests (Stage 3)
3. Painted asset kit + assets (Stage 2 runs in parallel once the kit exists)
4. F-03 map, F-04 field, F-13 inventory (first vertical slice: plant a carrot end-to-end)
5. F-05, F-06, F-07, F-08
6. F-09 workshop, F-12 market
7. F-10, F-11 vehicles
8. F-14 missions (all 100) + F-15 + F-16
9. F-02 home, F-17, F-18, F-19, F-22, F-23
10. F-20 polish, performance pass, release builds
