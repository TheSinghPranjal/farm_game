# Farm World Map

## 1. Map composition (design space 1920×1080, scrollable world 2880×1080)

The map is a wide, horizontally pannable painted landscape (1.5 screens wide). The viewport starts centred on the farmhouse. On ≥ 21:9 screens the extra width shows more world. On 4:3 tablets the world is scaled to height and panning increases.

```
x:   0          480         960         1440        1920        2400        2880
y:0  ┌─────────────────────── sky + hills + windmill silhouette ───────────────────────┐
     │   FLOWER GARDEN      ORCHARD          FARMHOUSE        ANIMAL BARN    POND & BEES│
     │   (250,360)          (760,330)        (1440,380)       (1960,360)     (2560,380) │
     │         \               |               |                 |              /      │
     │          ═══════════════╪═══ dirt road ═╪═════════════════╪═════════════        │
     │                         |               |                 |                     │
     │   VEGETABLE FIELD    WORKSHOP+WINDMILL  TRACTOR SHED/FIELD          MARKET      │
     │   (420,780)          (980,760)          (1600,800)             (2420,790)       │
y:1080└───────────────────────────────── foreground grass + fence ────────────────────┘
```

Coordinates are hotspot centres in world space. Each hotspot is an illustrated building or area of roughly 380×300 with a tap hitbox ≥ 320×260.

## 2. Locations

| id | Name | Unlock (mission) | Activities | Map visual states |
|---|---|---|---|---|
| `farmhouse` | Farmhouse (hub) | start | avatar, collection book, mode chooser | `old` → `painted` (U01) → `cozy` (U18) |
| `vegetable_field` | Vegetable Field | 1 | prepare, plant, water, weed, harvest (10 crops) | 4 plots → 6 (U02) → 9 (U03) |
| `orchard` | Fruit Orchard | 11 | water trees, remove dry leaves, pick, basket | 8 plant spots; each shows a fenced sapling until its fruit unlocks → U05 adds second apple + orange trees → U06 big baskets |
| `flower_garden` | Flower Garden | 16 | plant, water, bloom, bouquet, decorate | 3 beds → 6 (U07) |
| `barn` | Animal Barn | 21 | feed, brush, wash, clean, milk, shear, collect | coop (21), cow stall (23), sheep shelter (27), goat pen (29), rabbit hutch (30), pig sty (31), duck pond (32), horse stable (34) |
| `pond_bees` | Fish Pond & Bee Garden | 33 | feed fish, collect fish feed, plant bee flowers, collect honey, decorate | pond only → beehives (U10) |
| `workshop` | Farm Workshop + Windmill | 36 | wash, process, mix, fill, package (10 recipes) | workshop shed (36), windmill restored (U11, mission 41) |
| `tractor_field` | Tractor Shed & Field | 51 | plough, plant rows, water, harvest, trailer, delivery | shed + 2 rows → 4 rows (U13); vehicles appear in shed bays as unlocked (51/53/55/59) |
| `market` | Farmers' Market | 46 (preview stall) / 66 (full) | orders, baskets, crates, cart, delivery | single stall (46) → market square (U16) → festival bunting (U17) |

## 3. Hotspot behaviour

- **Locked:** the location is painted in a soft sepia wash with a wooden "coming soon" sign showing a picture of what unlocks it (the mission's star icon). Tapping it plays a friendly "Not yet!" wiggle plus a voice line, and does not navigate.
- **Newly unlocked:** a ribbon-cutting animation the first time the map opens after unlock (confetti, sign flips, sepia washes away).
- **Available:** a full-colour illustration with idle ambient motion (windmill turns, smoke curls, animals wander).
- **Has something to do:** a bouncing badge icon (ready crop, hungry animal, waiting customer) computed by `FarmMapManager.availability(locationId)`.
- **Mission target:** a pulsing golden glow plus the Pip the Mole pointer when the active story mission is here.

## 4. Navigation and camera

- Tap a hotspot: the camera eases (500 ms, `easeInOutCubic`) to zoom 1.8× on the hotspot while the scene route is pushed with a crossfade, giving a "zoom into the painting" feel.
- Back-to-farm (top-left round button with a farmhouse icon) reverses the zoom to the same location.
- Pan with one-finger drag, with inertia, clamped to world bounds. No pinch zoom.
- Map HUD (corners only, small): top-left Home; top-right coins and stars; bottom-right Decorate (paintbrush) and Collection book; bottom-left Mission flag (opens mission path).

## 5. Roads and ambient life

- Dirt roads connect every location (a painted spline layer). The farm truck drives the road on delivery missions. The same spline is reused as the delivery route in the vehicle scene.
- Ambient actors along roads: chickens wandering, butterflies, a cat on the fence, clouds drifting, and a seasonal tint (visual only).
- These actors use cached raster sprites moving on simple paths at 30 fps tick, decoupled from the static background layer.

## 6. Decoration slots

24 fixed slots on the map (near fences, the pond, paths and the farmhouse). In Decorate mode, empty slots show dotted circles. Tap a slot to open a picture tray of owned and affordable decorations. Placing one shows a pop-in animation. There is no free placement, so there is no fiddly positioning for toddlers.

## 7. Map rendering layers (back → front)

1. Sky gradient + clouds (animated, cheap)
2. Far hills + windmill silhouette (cached raster)
3. Ground + roads + pond (cached raster, re-baked only when an upgrade changes it)
4. Buildings/areas (one cached raster per location per visual state)
5. Decorations (cached per decoration id)
6. Ambient actors (sprites)
7. Badges, glows, pointer, HUD (widgets)
