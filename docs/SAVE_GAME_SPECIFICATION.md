# Save Game Specification

## 1. Storage

- **Engine:** Hive CE. One box `little_farm`, opened at boot from `getApplicationSupportDirectory()` (not user-visible, not iCloud-synced documents).
- **Keys:**
  | Key | Content |
  |---|---|
  | `state` | `FarmState.toJson()` as a JSON string |
  | `state_backup` | the previous successfully written `state` |
  | `meta` | `{ schemaVersion, savedAt (ISO, for diagnostics only), appVersion, saveCount }` |
- Storing the state as a JSON string (not Hive TypeAdapters) keeps migrations simple and dependency-free. Expected size is under 60 KB.

## 2. What is saved

Everything in `FarmState` (ENTITY_MODELS.md §3): profile and avatar, unlocked locations and content, every crop plot, field row, orchard plant, flower bed, animal (including mid-cycle step), pond and hives, inventory, vehicles and any active vehicle session, processing session, market orders (with baskets), Market Day counter/seed, upgrades, decorations, mission progress and objective counters, wallet, reward ledger, stickers, discovered items, tutorial flags, settings, session mode and last location.

Not saved: animation progress, camera position, transient UI selections (which tool is held), audio playback position.

## 3. When it saves

```mermaid
flowchart LR
  A[dispatch → new state] --> B{state changed?}
  B -- no --> X[skip]
  B -- yes --> C[Debouncer 300 ms]
  C --> D[write state_backup := last good state]
  D --> E[write state := new json]
  F[AppLifecycle pause / inactive / detached] --> G[flush now, cancel debounce]
  H[MissionCompleted / RewardGranted / UpgradeBuilt / ProductMade] --> G
```

Important events flush immediately (reward-bearing events). Ordinary actions are debounced. At most 1 write per 300 ms means negligible IO.

## 4. Load and recovery

1. Read `state` → decode → `FarmState.fromJson`.
2. On failure (missing, corrupt JSON, decode exception), try `state_backup`.
3. On failure, create a new game. The corrupt blob is kept under `state_corrupt_<n>` for diagnostics (max 2).
4. Migrate (`schemaVersion` → current) through ordered pure functions `Map<String,dynamic> migrateVnToVn+1(Map)`.
5. **Sanitise** against the current catalog: drop unknown ids, clamp negative quantities to 0 (then remove), clamp counters, clear sessions that reference unknown recipes or vehicles (refunding reserved items and cargo).
6. Resolve interrupted gameplay: `CropGrowthService.resolveInterrupted` (growing → ready), field rows `watered/growing → ready`, animals mid-`eating` → next step, vehicle session → keep but return cargo to inventory if the session is invalid.

## 5. Exact restoration guarantee

After a restart the child sees the same plots in the same stages, the same animals at the same care step, the same order baskets, the same coins and the same active mission with counters. The only permitted difference is that interrupted *animations* resolve forward (§4.6).

## 6. Reset and parental controls

Parent Settings → "Start a new farm" (parental gate plus a second confirmation) clears `state` and `state_backup`. Settings are preserved.

## 7. Offline

No cloud save in v1. All gameplay works with the device in airplane mode. The schema is versioned so an optional future device-transfer export (parent-gated file share) can reuse the JSON.

## 8. Tests

Round-trip `toJson/fromJson` for every model (property-based with seeded random states), migration fixtures per version, corrupt-save recovery, sanitisation, lifecycle flush (fake clock + fake box), and the "kill mid-growth → restore → ready" scenario.
