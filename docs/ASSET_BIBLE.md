# Asset Bible

## 1. Production strategy

All final art must be original, consistent and hand-drawn in feel. Pixel art cannot be generated inside this coding environment, so the pipeline is **hybrid**:

1. **Storybook Brush painted kit (primary, ships first).** Every asset is a Dart `PaintedAsset` drawn with CustomPainter using a shared brush library that imitates watercolor and coloured pencil:
   - `WatercolorFill`: 3–4 translucent passes of the shape, each with seeded edge jitter (Perlin-displaced path points, ±1.5–3 px), slight hue drift, a pigment-pooling darker rim (inner stroke at 15% opacity), and a soft radial "bloom" highlight.
   - `PencilOutline`: double stroke of the path with independent jitter, width varying 1.6–3.2 px along the path, colour = fill darkened 35% and desaturated, round caps, small gaps (5% of the length) for a sketchy feel.
   - `PaperGrain`: a 512² tileable noise texture generated once at boot (fractal value noise → `ui.Image`), multiplied over every scene at 6–8% opacity.
   - `SoftShadow`: blurred ellipse (`MaskFilter.blur`) in `#547C51` at 18% under objects.
   - `Hatching`: optional coloured-pencil hatch lines clipped into shadow zones.
   - Deterministic seeds per asset id, so art is identical every launch.
   Assets are rasterised once into `RasterCache` and drawn as images, so the per-frame cost stays tiny.
2. **PNG override slot (optional upgrade path).** `AssetRegistry.resolve(assetId)` checks `assets/images/<assetId>.png` first. Commissioned or AI-generated illustrations made from the prompts in §9 can drop in one at a time with no code change. Both paths render through the same `GameSprite` widget with the same anchor and size metadata.

## 2. Style rules

- Hand-drawn children's storybook: watercolor textures, coloured-pencil outlines, soft pastel fills, organic sketch edges, gentle paper texture, rounded cartoon shapes, warm sunlight from the top-left, soft shadows.
- Line weight is consistent at the reference resolution: 2.4 px characters, 2.0 px props, 1.6 px small items.
- Eyes: simple dark oval with a white highlight dot. Cheeks: soft blush circles (`#EE994C` at 30%).
- No pure black (darkest = `#3E4A3A`). No pure white (lightest = `#FFF9F0`).
- No gradients that look vector-flat. Use watercolor bloom instead.
- Proportions: animals and characters are chibi (head ≈ 45% of height). Crops are slightly oversized and readable at 96 px.
- Forbidden: photorealism, 3D renders, neon, dark backgrounds, flat vector clip-art, emoji, stock imagery, any likeness of existing franchise characters or UIs.

## 3. Palette (core tokens, `lib/core/constants/palette.dart`)

| Token | Hex | Use |
|---|---|---|
| paper | `#FFF4E4` | background, UI panels |
| grass | `#A7C88E` | ground |
| leaf | `#75A86F` | foliage |
| foliageDark | `#547C51` | shadows, dark leaves |
| soil | `#A77C59` | soil, wood |
| soilWet | `#7E5B40` | watered soil |
| barn | `#C97868` | barn, roofs |
| sky | `#B8DFEE` | sky |
| water | `#91C8DC` | water |
| sunflower | `#F5D36D` | highlights, stars, coins |
| carrot | `#EE994C` | accents |
| apple | `#DC7770` | reds |
| ink | `#3E4A3A` | outlines base, text |
| cream | `#FFF9F0` | highlights |
| lavender | `#B9A7D6` | flowers, grapes |
| woodLight | `#D9B48A` | UI wood frames |

Each asset declares its fill colours from these tokens or from tints/shades of them (±20% lightness).

## 4. Asset inventory (asset ids)

Format: `category/name/variant`. Counts in brackets.

**Backgrounds [14]:** `bg/map/sky`, `bg/map/hills`, `bg/map/ground`, `bg/vegetable_field`, `bg/orchard`, `bg/flower_garden`, `bg/barn_interior`, `bg/barn_yard`, `bg/pond`, `bg/bee_garden`, `bg/workshop`, `bg/windmill`, `bg/tractor_field`, `bg/road`, `bg/market`, `bg/home_panorama`. Plus 4 season overlays.

**Map buildings/areas [~30 states]:** farmhouse {old, painted, cozy}, vegetable_field {4, 6, 9 plots}, orchard {base, expanded}, flower_garden {3, 6 beds}, barn {patched, renovated}, coop {shed, coop}, sheep_shelter {lean_to, shelter}, pond {base, water_garden}, beehives, workshop {shed, timber}, windmill {broken, working}, tractor_shed, tractor_field {2, 4 rows}, market {stall, square, festival}, locked overlay sign.

**Crops [72]:** for each of 12 crops: `crop/<id>/seed`, `/sprout`, `/growing`, `/mature`, `/harvested` (item icon), `/packet`. Shared: `plot/empty`, `plot/prepared`, `plot/seeded`, `plot/wet`, `plot/weed_a`, `plot/weed_b`.

**Orchard [8 × 5 = 40]:** `fruit/<id>/plant_bare|leafy|blossom|fruiting`, `fruit/<id>/item`, plus `fruit/dry_leaf`, `fruit/basket_empty|full`.

**Flowers [5 × 5 + 1]:** `flower/<id>/seedling|bud|bloom|cut`, `flower/<id>/packet`, `flower/bouquet`.

**Animals [8 rigs]:** each rig has layered parts (body, head, eyes {open, half, closed, happy}, mouth {neutral, open, smile}, ears ×2, tail, legs ×4, species extras: udder-free cow body, comb/wattle, wool puffs {full, sheared}, mane, horns, mud spots, bubbles). Plus `fish/koi_{a,b,c}`, `bee`, `hive/{empty, half, full}`.

**Characters [7 rigs]:** little farmer (paper-doll layers for 7 customization categories with 4–6 options each ≈ 36 parts), Farmer Grandpa, Little Panda, Mrs. Hedgehog, Mr. Fox, Pip the Mole, customers Bunny Bea, Granny Goose, Tiny Turtle.

**Vehicles [4 rigs + 3 attachments]:** body, wheels (front/back), cab, exhaust puff, lights; plough, seeder, trailer {empty, ¼, ½, full}; harvester header (spinning reel); truck bed with crates.

**Tools [16]:** hoe, seed_pouch, watering_can {upright, tilted}, basket, feed_bucket, grass_bundle, hay_bale, leafy_branch, milk_pail {empty, full}, brush, sponge, bubble_wand, broom, shears, ribbon, fish_feed_scoop, honey_frame.

**Products [≈25]:** milk, egg, wool, honey, flour, bread, cheese, butter, strawberry_jam, apple_juice, orange_juice, milk_bottle, honey_jar, yarn, bouquet, sunflower_seeds, plus crate and sack variants.

**Workshop props [≈30]:** wash basin, cooking pot {idle, bubbling}, juicer + lever, bottler + funnel, empty bottle, cap, jar + lid, label, oven {closed, open, glowing}, dough {lump, kneaded, loaf raw, loaf baked}, churn + plunger, cheese mould, wax paper, honey extractor + handle, sieve, spinning wheel, wool roving, yarn ball stages, flour sack, hopper, millstone.

**Market [≈20]:** stall {simple, awning, festival}, crates (3 colours), price-free picture signs, speech bubble frame, quantity dots, pull cart, coin, coin stack, checkmark leaf.

**Decorations [24]** (LEVEL_PROGRESSION_SPECIFICATION.md §6).

**UI [≈40]:** wooden round button frames {normal, pressed}, icons (home, back-to-farm, settings gear-as-flower, map, inventory crate, collection book, paintbrush, mission flag, play triangle, lock, star, coin, heart, music/sfx/animal/voice/mute), progress leaves {empty, full}, hand pointer {open, tap}, banner ribbon, panel paper, sticker frames, parental-gate panel.

**Particles [12]:** water drop, dirt clod, sparkle, heart, bubble, leaf, petal, steam puff, dust puff, confetti (5 colours), seed puff, coin glint.

Estimated total: ~420 unique drawables.

## 5. Animal designs (original)

| Animal | Silhouette | Colours | Distinguishing details |
|---|---|---|---|
| Bobo the Cow | pear-shaped body, big round muzzle | cream body, soft brown patches (`#A77C59`), pink muzzle | tiny bell on blue ribbon, one floppy ear |
| Chiku the Chicken | round ball body, tiny wings | warm white, red-orange comb (`#DC7770`), yellow beak/feet | three-feather tail tuft, bonnet-like comb |
| Wooly the Sheep | cloud body of scalloped wool puffs, dark face | cream wool, charcoal-brown face | pastel pink bow; sheared state shows a smaller fluffy coat, not skin |
| Gigi the Goat | slim, tall ears, small horns | light grey-beige, white beard | bell collar, mischievous tilt |
| Coco the Rabbit | round, long ears | light caramel, white tail | carrot-shaped bandana |
| Pinky the Pig | round oval body | pastel pink, mud spots on tummy | curly tail, sun hat for wash scene |
| Daisy the Duck | teardrop body | white, orange bill | a daisy flower tucked behind head |
| Ruby the Horse | chibi horse, long neck | chestnut (`#C97868`), cream mane | star blaze on forehead; mane decorations stick |

## 6. Character designs (original)

- **Little Farmer**: about 4-year-old proportions, round face, big eyes. Default: yellow straw hat, green checkered shirt, blue overalls, red boots. Customization: hats (straw, cap, sunhat, bandana, flower crown), hair (6 styles), skin tones (6), shirts (6 patterns), overalls (5 colours), boots (5), accessories (none, scarf, glasses, backpack, flower).
- **Farmer Grandpa**: tall-ish, white moustache, round glasses, brown cardigan with elbow patches, carries a watering can.
- **Little Panda**: tiny panda in a green raincoat, carries a shopping basket.
- **Mrs. Hedgehog** (Market Seller): apron with a strawberry pattern, glasses on a chain.
- **Mr. Fox** (Friendly Neighbour): sun hat, waistcoat, cottage at the end of the road.
- **Pip the Mole** (Farm Helper): pops up from soil, tiny miner hat with a flower instead of a lamp. Points with a big pink hand (this is the tutorial pointer's friend).

## 7. Scene composition rules

- Design at 1920×1080. Keep interactive objects inside the **safe area** x ∈ [160, 1760], y ∈ [120, 1000]. Wider screens reveal decorative margins (bleed to 2400 wide). Taller (4:3) screens reveal sky and foreground grass (bleed to 1440 tall).
- Horizon at about 38% height for outdoor scenes. Foreground interaction zone is the lower 60%.
- HUD corners are reserved: top-left 200×160 (back), top-right 420×140 (coins/stars), bottom 220 px strip (tool tray / shelf).

## 8. File layout and metadata

`assets/data/catalog/art_manifest.json` maps `assetId` → `{ painter: "CarrotPainter", variant: "sprout", size: [w,h], anchor: [ax,ay], png: "images/crop/carrot/sprout.png"? }`. The anchor is the ground contact point, which makes crop and animal placement consistent.

## 9. Generation prompts (for the optional PNG override path)

Base prompt prefix used for every asset:

> "Hand-drawn children's storybook illustration, watercolor texture with soft pastel fills, colored-pencil outlines with slightly sketchy organic edges, gentle paper grain, rounded cute cartoon shapes, warm top-left sunlight, soft shadow, palette: cream #FFF4E4, grass #A7C88E, leaf #75A86F, soil #A77C59, barn red #C97868, sky #B8DFEE, sunflower #F5D36D, carrot #EE994C, apple #DC7770. Isolated on transparent background, centered, no text, no logo, original design."

Per-asset suffix examples (the full table is generated into `tool/asset_prompts.csv` at Stage 2, one row per asset id):

| assetId | Suffix |
|---|---|
| crop/carrot/sprout | "a tiny carrot sprout with two rounded seed leaves poking out of a small mound of brown soil" |
| crop/carrot/mature | "a carrot plant with tall feathery green fronds, bright orange carrot shoulder peeking from soil" |
| crop/tomato/growing | "a young tomato plant tied to a little wooden stake, small yellow star flowers" |
| animal/cow/idle | "Bobo, a chubby cream cow with soft brown patches, pink muzzle, tiny bell on blue ribbon, one floppy ear, smiling, standing side view" |
| vehicle/small_tractor | "a small rounded red farm tractor with big back wheels, cream wheel hubs, tiny exhaust pipe, friendly headlight 'eyes', side view" |
| bg/vegetable_field | "wide landscape 16:9 of a cozy vegetable garden with a wooden fence, rolling green hills, a red barn far away, soft blue sky with puffy clouds, empty foreground soil area" |
| product/strawberry_jam | "a glass jar of strawberry jam with a red gingham cloth lid tied with string" |
| npc/little_panda | "a tiny round panda in a green raincoat holding a woven shopping basket, smiling" |

## 10. Audio asset list (for AudioManager)

- **Music (3 loops, 60–90 s, gentle acoustic):** home/map theme, activity theme, market theme.
- **Ambience (4):** birds + breeze, barn interior, pond water and frogs, workshop crackle.
- **SFX (~45):** hoe dig, seed plip, soil pat, water pour, sprout pop, grow shimmer, harvest pull, basket drop, fruit pick, leaf rustle, weed pluck, tap, drag pickup, drop success, gentle bounce-back, splash, bubble pop ×3, brush swish, broom sweep, scissors snip (soft), milk stream, egg clink, sticker, star, coin ×3 variants, construction (hammer tap + sparkle), unlock fanfare (soft), tractor engine loop + start + stop, truck horn (soft beep), sprinkler, harvester whirr, juicer, pot bubbling, oven ding, churn slosh, windmill creak, market bell, cash coins, page flip, button click.
- **Animal sounds (8 × 2 variants + fish bloop + bee buzz):** moo, cluck, baa, maa, rabbit sniff/thump, oink, quack, neigh.
- **Voice lines (~180):** tutorial, encouragement, item names (all items), animal names, counting 1–10, colours, celebrations. These are generated by on-device TTS until recorded voice-over replaces them (same `voiceLineId` keys).
- Source: SFX are synthesised and recorded originals made with tooling in `tool/audio/`, or CC0-licensed with attribution tracked in `assets/audio/LICENSES.md`. Music needs commissioned or CC0 tracks (open decision; see README of docs).
