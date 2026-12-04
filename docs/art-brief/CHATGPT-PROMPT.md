# ChatGPT için sanat birliği promptu · Aion Endless Run

**Nasıl kullanılır:** Bu klasördeki 8 PNG'yi ChatGPT'ye ekle, aşağıdaki çizginin altındaki İngilizce metnin tamamını yapıştır. Görsel üretim modelleri İngilizce teknik ifadeyi daha kesin uyguladığı için prompt İngilizce. Her asset için ayrı bir sohbet turu iste ("Start with job A"). Gelen PNG'leri bana getir; ızgarayı, pivotu ve ölçeği oyuna ben yerleştirip test ederim.

---

You are the lead pixel artist and technical animator for **Aion Endless Run**, a 2D side-scrolling run-and-gun platformer. It is built in Godot 4.6 and played mostly on phones in landscape mode. The art currently looks like it comes from several different games. Your job is to bring every character, enemy, boss, prop and effect up to **one shared pixel standard**, and to deliver engine-ready sprite sheets.

## 1. What is wrong now (measured from the shipped game)

The attached images show these problems:

- **Mismatched pixel density.** Every sprite is generated large and then shown at a different scale. These are the actual display scales:

  | Asset | Display scale | Effect |
  |---|---|---|
  | Heroes, rescue NPCs | 0.41–0.51 | Downscaled: crisp, clean, the best-looking art in the game |
  | Live flying hive | 0.325 | Crisp |
  | Regular enemies | 0.60–0.78 | Okay |
  | Heavy machines | 1.23–1.37 | Upscaled: blurry, chunky |
  | Mini-bosses | 1.42–1.64 | Upscaled: blurry, chunky |
  | Final boss "Root Engine" (Kök Motoru) | 1.51 | Muddy, smeared pixels, no outline |

  So the hero is drawn with roughly 4× finer pixels than the boss standing next to it (image 02).
- **The boss has no line art.** The heroes have a dark warm outline, flat cel shading and anime-chibi faces. The boss is a painterly brown-green blob with noisy texture and no outline.
- **Boss attachments are a third style.** The ports, hatches and lantern plates bolted onto the boss are flat, chunky programmer pixel art on a coarse grid. They look pasted on (images 01 and 02: the beige rounded rectangles on the boss).
- **The hive death is a different drawing.** The live hive is a rich, shaded illustration (image 05). Its 12-frame death sequence was hand-drawn separately in flat, low-detail integer pixels (image 06), so the hive visibly "changes game" when it dies (images 03→04).
- **Dirty sprite sheets.** Some sheets have blue or magenta halos and checkerboard residue around the characters (visible in the hero redraw sheet). Some frames shift in scale or position between cels.

## 2. The target standard ("Aion standard")

The **hero art is the reference**. Image 07 is one hero cel. Match its line weight, shading and charm for everything.

### 2.1 Resolution and pixel density

- **Game base resolution:** 1152×648, nearest-neighbour filtering, no smoothing.
- **Golden rule:** design every asset at its **final on-screen size**, then deliver a **master at exactly 2× that size**. The engine shows every master at exactly **0.5 scale**. Nothing is ever shown above 0.5, and nothing is ever upscaled.
- **One art pixel = 2×2 master pixels = 1 screen pixel at base resolution.** Do not draw finer detail than a 2×2 block. Single stray master pixels become noise after downscaling.

### 2.2 On-screen height bands

Height means feet to top of head, at base resolution.

| Class | On-screen height | Master (2×) height | Examples |
|---|---|---|---|
| Hero, rescue NPC | 84–90 px | 168–180 px | Aion (axolotl), Ayça, Eren, sheep, frog, armadillo |
| Small enemy | 36–56 px | 72–112 px | bees, beetles, frogs, scouts |
| Medium enemy | 56–90 px | 112–180 px | ground shooters, root creatures, water enemies |
| Heavy machine / vehicle | 90–130 px | 180–260 px | — |
| Mini-boss | 120–160 px | 240–320 px | flying hive, mini-bosses |
| Final boss "Root Engine" | 200–240 px | 400–480 px | must also be 2.5–2.8× the hero's height |
| Pickup / item icon | 24–40 px | 48–80 px | — |
| Held weapon | 20–36 px | 40–72 px | — |
| Projectile | 8–18 px | 16–36 px | — |
| Grenade | ~18×23 px visible | — | — |
| Explosion | up to 160 px | up to 320 px | — |

### 2.3 Line and shading

- **Outline:** 1 art pixel (2 master px). Use dark warm ink `#241c1d` on the outer silhouette. Inner lines may use a darker shade of the local colour.
- **Light:** from the upper left, the same on every asset.
- **Shading:** 3 tones per material (shadow / base / light) plus at most 1 specular highlight. No soft airbrush, no gradient noise, no painterly texture, no dithering noise.
- **Palette:** each character uses 16–28 colours. Shared environment colours: moss greens, warm brass, copper, teal glass, honey orange, plum-violet dusk sky.
- **Alpha:** fully opaque or fully transparent only (binary). No semi-transparent fringe. No halo. No checkerboard. No background colour.
- **Proportions:** characters are cute anime-chibi (head ≈ 40% of height, big expressive eyes). Creatures and machines are "cute steampunk-fantasy": readable shapes, big silhouettes, brass and wood details, glowing teal or amber cores. The mood is a cozy lantern-lit jungle workshop at dusk.
- **Readability on a phone:** every enemy must be recognisable as a silhouette alone at its on-screen size. Its attack tell (glow, wind-up pose) must be visible at 36 px.

### 2.4 Sprite sheet format

- **Layout:**
  - One PNG per character, transparent background.
  - A fixed grid: every cell has exactly the same width and height.
  - At least 16 master px of empty gutter inside each cell.
  - **One animation per row.**
- **Orientation:** every sprite faces **right**. The engine mirrors left.
- **Pivot:**
  - The foot/ground contact (or hover centre for flyers) sits at the **same pixel in every cell**: bottom-centre, 16 px above the cell's bottom edge.
  - No drifting, no scale change between frames.
  - The body may move inside the cell only when the move is intentional, such as a lunge.
- **Consistency:** identical character design in every frame. Same proportions, colours, accessories and number of fingers or legs.
- **Accompanying JSON** for each sheet:
  - `cell` [w, h], `pivot` [x, y], `rows`.
  - Each row: `name`, `frames`, `fps`, `loop`.
  - Per-frame optional anchors in master pixels: `hand`, `muzzle`, `core` (weak point), `hitbox` [x, y, w, h].
- **Timing:** baseline 12 fps. Use held key poses, so not every frame is new. Anticipation → action → follow-through → recovery.

### 2.5 Animation set for every enemy

| Row | Frames | Notes |
|---|---|---|
| idle | 4–6, loop | Breathing or bob. Flyers bob 2–4 art px. |
| move | 6–8, loop | Walk / crawl / hover. Contacts on frames 1 and 5 for walkers. |
| attack_windup | 3–4 | A clear tell: glow, lean back, open hatch. Must read as a warning. |
| attack | 3–4 | The strike or shot. Provide the muzzle anchor. |
| recover | 2–3 | Return to idle. |
| hurt | 2 | A flinch, plus a white-flash variant frame. |
| death | 8–12 | Must use the **same rendering** as the live sprite: hit flash → break-up / sparks / smoke puffs (same pixel style) → fall or collapse → **final resting wreck frame** that can stay on the ground. |

## 3. Jobs (do them in this order, one per reply)

### Job A · Final boss "Root Engine" (Kök Motoru), full redraw

- **Design:** a giant moss-covered root-and-brass walking engine, like a shelled beast. It has mushroom caps on its back, curled root horns, wooden plates and a glowing amber furnace core in the chest (the weak point). Keep this identity, but redraw it in the Aion standard.
- **Sheet:**
  - 6 columns × 12 rows.
  - Cell 512×512 master. Body 400–480 master px tall, so 200–240 on screen.
- **Rows:**
  - Rows 0–3: Phase 1 — idle/walk, attack (stomp + root eruption tell), core exposed (chest plates open, core glows), hurt.
  - Rows 4–7: Phase 2 — the same four, with more cracks, exposed brass gears and brighter core.
  - Rows 8–11: Phase 3 — the same four, with glowing cracks, smoke vents and a damaged horn.
  - Row 10 (from phase 3) also covers the collapse start, and row 11 is the 6-frame collapse ending in a resting wreck.
  - Each row is 6 frames at 8 fps.
- **Integrate the attachments as part of the body drawing.** The left and right firing ports, top hatches and lantern plates get the same line, shading and palette. Also deliver them as a separate small sheet (same 2× scale) so they can open, close and glow:
  - Port: closed / opening / open / firing.
  - Hatch: closed / open.
  - Lantern: off / on.

### Job B · Flying hive death

- **Source:** the live hive sheet (image 05) is the identity. It is a brass-banded honey beehive with a wooden propeller, a teal eye-lens and a hexagonal honeycomb hatch.
- **Redraw the 12-frame death** in exactly that rendering:
  - Frames 1–4: hit, flicker, propeller sputters and slows, a few bees flee.
  - Frames 5–8: cracks, honey drips, smoke puffs, the hatch breaks, it tilts and drops.
  - Frames 9–12: crash squash, bounce, then a crumpled resting wreck with a bent propeller.
- **Sheet:** 4 columns × 3 rows, cell 320×384 master, pivot at the bottom centre where it touches the ground.
- **Scale:** the same as the live hive (≈130 px tall on screen).

### Job C · Mini-bosses and heavy machines

- Redraw at 2× master for their height band (section 2.2). They are currently shown upscaled (blurry).
- Keep each design, but give them the Aion line art and the full enemy animation set (section 2.5).

### Job D · Regular enemies (water, garden, root creatures, ground shooters)

- Redraw at 2× master with the full animation set (section 2.5).
- Smooth, consistent motion: no frame may change size, outline thickness or palette.

### Job E · Grenade aiming UI art (small sheet, 2× master)

- **Trajectory dot:**
  - 3 sizes (6, 8, 10 master px).
  - White core with a `#241c1d` outline.
  - A tinted variant in each hero's accent colour.
- **Landing reticle:**
  - 4-frame pulse.
  - A ring 48 master px wide with 4 ticks.
  - A "danger" variant in warm orange.
- **Angle arc:**
  - A small quarter-circle gauge (64 master px).
  - A needle.
  - Digits 0–9 plus "°" in a chunky pixel font (12 master px tall) for text like "42°".
- **Power bar:** 5 segments.
- **Touch control:** a drag handle ring for the on-screen bomb button (normal and pressed).

## 4. Grenade aiming mechanic (spec for the programmer; draw art that fits it)

**Current behaviour:** tapping the bomb button throws instantly forward on a fixed arc. The arc uses launch velocity (310, −430) px/s, gravity 780 px/s², a 0.16 s wind-up and a 1.15 s fuse.

**New behaviour.** The game must **not get harder**: a quick tap still throws the old default arc.

- **Hold to aim.** Holding the bomb button for more than 0.18 s enters aim mode. The hero stays controllable but stops firing. No grenade is used until release.
- **Choose angle and distance:**
  - Up/down (stick, arrows or W/S) changes the angle from 15° to 75°, in 1° steps.
  - Left/right flips the direction and changes the power from 60% to 130%.
  - **On a phone:** drag from the bomb button like a slingshot. The drag direction sets the angle, the drag length sets the power, and dragging back into the button cancels.
- **Preview:**
  - A dotted parabola from the hero's throwing hand. Dots every ~0.05 s of flight.
  - The preview uses **the same physics** as the real throw (same gravity and the same platform/ground collision), so it is exact.
  - The line stops at the first impact. The landing reticle sits on that spot, with the angle shown as "42°" next to the hand.
  - If the impact is next to an enemy, the reticle turns to the danger variant.
- **Release** throws exactly along the preview. Pressing jump while aiming cancels.
- **Accessibility:** with reduced motion on, the dots and reticle are static (no pulse). The preview has an outline so it stays readable on bright backgrounds.

## 5. Delivery checklist (verify before sending each sheet)

1. Same grid and same cell size in every cell. Pivot identical in every frame. Faces right.
2. The master is exactly 2× the on-screen size in section 2.2. Nothing will be upscaled.
3. 1-art-pixel `#241c1d` outline, upper-left light, 3-tone cel shading, binary alpha, no halo, no checkerboard.
4. Same design in every frame. The death sequence uses the same rendering as the live sprite and ends on a resting frame.
5. Readable as a silhouette at on-screen size, with a clear attack tell.
6. JSON metadata included (cell, pivot, rows, fps, anchors).
7. Original artwork only. Do not copy or imitate any existing commercial game's characters, sprites or style sheets.

Start with **Job A**. First show one key frame (Phase 1 idle) next to the attached hero cel at the correct relative size for approval. Then deliver the full sheet.
