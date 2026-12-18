# Animation Specification

## 1. Technical approach

| Technique | Used for |
|---|---|
| `AnimationController` + `Tween`/`TweenSequence` in leaf `StatefulWidget`s | one-shot feedback (pop, squash, fly-to-basket), growth steps, construction |
| **Rig animation**: layered raster parts with per-layer transforms driven by a `RigClip` (keyframes of rotate/translate/scale/opacity per part) | animals, characters, vehicles |
| Frame swapping (sprite-sheet-like `List<ui.Image>` from the raster cache) | eyes blink, mouths, water drops, flames, bubbles |
| `CustomPainter` with a `repaint: Listenable` | particles, water stream, reveal masks (plough furrows), progress leaves |
| `Ticker`-driven `AmbientDirector` (single ticker per scene) | idle loops for all ambient actors in a scene (shared clock = one repaint group) |

Rules:
- Every controller lives in a `State` with `TickerProviderStateMixin` and is disposed in `dispose()`. Lint `always_dispose` checks via tests (§TESTING 6).
- Wrap every independently animating element in a `RepaintBoundary`. Static scenery layers are cached `ui.Image`s drawn by one painter that never repaints during animation.
- Animations never trigger Riverpod state writes per frame. Domain is updated at logical boundaries only (step complete, row complete, progress throttled to 10 Hz).
- `MediaQuery.disableAnimations` (reduce motion) halves amplitudes and removes screen shake/confetti.

## 2. Timing and easing standards

| Kind | Duration | Curve |
|---|---|---|
| Tap feedback (squash) | 120 ms down, 180 ms up | `easeOut`, `elasticOut(0.6)` |
| Item fly-to-basket/inventory | 450–600 ms arc | `easeInOutCubic` along quadratic Bézier |
| Pop-in (sprout, decoration) | 350 ms | `elasticOut(0.5)` from scale 0.2 |
| Growth step | 1200–2000 ms | `easeInOutSine` scale/morph + 2 sways |
| Scene transition (map zoom) | 500 ms | `easeInOutCubic` |
| Celebration | 1500–2500 ms | confetti physics (simple gravity), stars `elasticOut` |
| Idle loops | 2–4 s periods, desynchronised by random phase | `sine` |
| Hint glow pulse | 1200 ms | `easeInOutSine` |

## 3. Crop animations

| Animation | Description |
|---|---|
| Soil preparation | Per rub: 3–4 dirt clod particles arc out. Plot crossfades from `plot/empty` → `plot/prepared` over the rub count (alpha by fraction). |
| Seed falling | Seed drops from packet with a slight spin (300 ms), bounces once. |
| Seed covering | Two "pat" squashes of a soil mound sprite over the seed; puff. |
| Water pouring | Can tilts 35°; a stream painter draws 2–3 wobbling Bézier ribbons; droplet particles splash; wet sheen spreads radially (mask) on the plot. |
| Sprout appearing | Soil bulges (scale Y 1.0 → 1.1), sprout pops with `elasticOut`, two leaves unfold (rotate from 0 to ±25°). |
| Plant growing | Crossfade + scale between stage images (stage N at scale 1.0 → stage N+1 from 0.85 → 1.0), with a stem sway. |
| Flowers blooming | Petals scale out in a staggered sequence (40 ms stagger). |
| Fruits appearing | Fruit sprites scale 0 → 1 at their slots, green → ripe colour tint over 600 ms. |
| Ready | Gentle bounce every 3 s plus a sparkle twinkle; a basket-hand icon bobs above. |
| Harvesting | Crop pulls up (translate Y −60, stretch), pops free, arcs into the basket; a "+3" bubble with item icon floats up; plot crumbles to `harvested` then fades to `empty`. |

## 4. Animal animations (per rig)

`idle` (breathing scale 1.0↔1.02 over 3 s, head bob), `blink` (every 2–5 s random, 3 frames), `tailWag` (rotation ±15°, 600 ms), `walk` (leg rotation cycle, body bob, used on map and barn yard), `eat` (head dips 3×, munch mouth frames, crumbs), `sleep` (eyes closed, slow breathing, "Z" particles), `happy` (jump 30 px with squash-stretch, hearts ×3, sound), `beingCared` (eyes `happy`, slight lean into the tool), `productCollect` (species-specific), `wrongTool` (head tilt 12°, "?" bubble).

## 5. Vehicle animations

Tractor entering (drives in from the left with a 1-bounce stop), wheels rotating (rotation from distance), body bob (sine of distance), exhaust puffs (particle every 300 ms, more when moving), ploughing (reveal mask behind the plough), trailer movement (hinged follow with 120 ms lag), harvest loading (crop sprites arc from header into trailer; fill image steps ¼→full), road travel (parallax 0.2/0.5/1.0 layers).

## 6. Market animations

Basket filling (items stack at preset slots with drop squash), crate moving (drag shadow + snap), truck loading (crate slides with a little hop), customer receiving (arms reach, happy bounce, hearts), coin animation (8–12 coins burst and arc to the HUD counter with 30 ms stagger; the counter rolls up digit by digit).

## 7. Farm expansion animations

Building renovation (dust puff → pencil sketch line draws on via path metrics → watercolor fill washes in left→right via a gradient mask → sparkles), fence construction (posts pop in sequence 80 ms apart), trees appearing (sapling pop → grow scale), flowers blooming (staggered petal pop), new area unlocking (sepia → colour sweep, sign flips 180° to show a picture, confetti).

## 8. UI animations

Hand pointer (moves from the tool to the target along a curve and taps with a scale pulse, loops every 2 s), mission banner slide-in, objective icon check (leaf fills green with a pop), button press squash, star earn (3 bounces + sparkle), sticker peel-and-stick.

## 9. Performance budget

- ≤ 12 simultaneously animating rigs per scene.
- Particles: max 120 live and pooled (no per-frame allocation).
- Raster cache budget: 96 MB. LRU eviction by scene. Preload the next scene's assets during the map zoom.
- Target 60 fps on a mid-range device (Snapdragon 6-series / A13). Frame build < 8 ms, raster < 8 ms.
