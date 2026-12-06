# Third-party notices

## 0.78 Mission 1 keeper animation

The walk and jog sequences use the project's existing eight keeper designs. The new poses combine an AI-assisted character illustration, articulated costume pieces, and newly painted boots and joints. The original-color sheets and anatomical landmarks are archived with the project. [Keeper animation sources](docs/art-source/keeper-gaits/)

## 0.76 Mission 1 artwork

The workshop drawings, landscapes, closed vehicles, field materials and boss key poses in this release were made for this project with AI-assisted illustration, source registration and pixel rendering. Existing project artwork supplies the character models, hive reference and regional enemy poses. The original vehicle plates and key drawings are retained in the repository. [Art register](docs/ART_BIBLE.md) · [In-engine comparisons](docs/evidence-art-076/README.md)

## 0.23 arcade additions

`assets/arcade-machines.png`, `assets/campaign-melee.png` and `assets/campaign-eren-melee.png` are three new owner-authorized AI-assisted outputs, comprising 48 machine and 36 close-attack drawings. Existing hero reference crops were taken from the approved public project artwork; no unrelated private project files were transferred. Generated PNG bytes are retained unchanged. `ARCADE-MACHINES-PROVENANCE.json` and `CAMPAIGN-MELEE-PROVENANCE.json` record hashes, generation identifiers, actual source silhouettes and anatomical/saddle anchors. All 62 prior PNGs are byte-identical to the starting repository. The existing MPL-2.0 artwork terms and AI-output limitations below apply. No claim of hand-drawn manufacture or final owner art approval is made.

Metal Slug 3 is studied for game structure and arcade interaction only. No SNK sprites, music, maps, characters, names for new Aionia entities, or ripped artwork are included. The research citations are in `docs/ARCADE-PLAN.md`; the new mission, machines and Omega-3 story follow the user's Aionia request.

Original game code is MPL-2.0 (`LICENSE`).

## Owner-authorized artwork

The unchanged runner PNG, owl/wolf/sheep PNGs and their provenance are reused at the owner's explicit request from:

- https://github.com/kaansavukduran/fire-axolotl-extension at `c440c352f3b97f1efccbec871fd96d6ed5a6a6ed`.
- Its original donor https://github.com/kaansavukduran/fire-axolotl at `ad76813936a4b933780e1a4c712452a6b21d014b`.

The donor records original AI-generated, user-authorized artwork under MPL-2.0 to the extent licensable. Individual artwork records are preserved in `assets/RUNNER-PROVENANCE.json` and `assets/CHARACTERS-PROVENANCE.json`. This game does not include GPL browser extension components or third-party browser engines. No claim of exclusive copyright in AI-generated output, transfer of mascot ownership, or third-party endorsement is made.

The packaged PNG hashes match the donor. Display pixelation of companions happens in a shader; the source images are unchanged. Aion is Kaan's personal mascot. No Chrome dinosaur assets or code and no built-in ChatGPT Pet artwork are included.

## Font

Lexend, SIL Open Font License 1.1. The unchanged local font and its license are bundled as `assets/Lexend.ttf` and `assets/LEXEND-OFL.txt`. From 0.72 it sets wrapped paragraphs, and every interface text in the Readable font option; no network request is made. Upstream: https://github.com/google/fonts/tree/main/ofl/lexend .

## Engine

Godot Engine 4.6.3, MIT license, https://godotengine.org/license/ . Native and web exports embed the Godot runtime and its third-party components. Full engine copyright/license notices: https://github.com/godotengine/godot/blob/4.6.3-stable/COPYRIGHT.txt and https://github.com/godotengine/godot/blob/4.6.3-stable/LICENSE.txt . A copy is included as `assets/GODOT-COPYRIGHT.txt` and `assets/GODOT-LICENSE.txt` in this source and game resources.

Original procedural scenery, synthesized sound effects and the Root Engine score are part of this project's MPL-2.0 source. The current arcade soundtrack is synthesized from the original scores in this repository. [Mission 1 soundtrack and license](assets/audio/MISSION1-MUSIC.md)

## Companion runner atlas (0.2.0)

`assets/companions-runner.png` is a newly generated owner-authorized derivative of the existing wolf/sheep/owl identities, with Aion as the pixel-art style reference. Six columns × six rows contain sequential right-facing running, jumping and gliding poses. It is not the old idle sheet translated across the screen. The generated PNG is unchanged; runtime source rectangles, registered baselines and alpha discard handle alignment/transparency. Provenance and SHA-256: `assets/COMPANION-RUNNER-PROVENANCE.json`. Same MPL-2.0 artwork terms and AI-output limitations apply.

## Full companion sheets (0.3.0)

`assets/owl-runner.png`, `assets/wolf-runner.png` and `assets/sheep-runner.png` are newly generated, owner-authorized derivatives of the same existing character identities with Aion's runner as the pixel-art style reference. Each contains 48 frames: idle, run, jump, freeze, fire/smoke, species-specific ash, ability and landing. Original generated PNG bytes are preserved; atlas rectangles and alpha-discard rendering handle grid spacing/transparency. Provenance, row boundaries, baselines and SHA-256 are in `assets/FULL-RUNNER-PROVENANCE.json`. The same MPL-2.0 artwork terms and AI-output limitations above apply.

## Companion action atlas (0.4.0)

`assets/companion-actions.png` is an original owner-authorized imagegen output using the three 0.3 character sheets as identity/style references. Its 18 frames provide wolf dash, owl updraft wingstroke and sheep jump/landing. Original PNG bytes are unchanged; atlas regions, baselines, scale and SHA-256 are recorded in `assets/ACTION-PROVENANCE.json`. The same MPL-2.0 artwork terms and AI-output limitations above apply. Wind paths are original game code, not baked lines in the image.

## Adventure atlases (0.5.0)

`assets/adventure-combat.png`, `assets/adventure-enemies.png` and `assets/adventure-items.png` are original owner-authorized imagegen outputs: 48 character melee/crouch frames, 36 crow/gnome frames, and 18 item/branch frames. The established Aion/companion identities were used as references. PNG bytes are preserved unchanged; runtime atlas regions, baselines, body heights and alpha discard register the generated grids. Sizes, row boundaries and SHA-256 are in `assets/ADVENTURE-PROVENANCE.json`. Same MPL-2.0 artwork terms and AI-output limitations above apply. Mushroom and gnome artwork is original; no Mario/Nintendo assets or code are used. The alpha shader now avoids multiplying the already sampled texture color a second time.

## Sprite registration (0.6.0)

No new or altered PNG artwork. `assets/SPRITE-REGISTRATION.json` records largest connected opacity-component bounds for the existing original runner, action and combat frames. `packaging/register_sprites.py` reads alpha values and emits only metadata; it never rewrites image bytes. Runtime registration normalizes moving poses and keeps following sheep smaller. Source atlas hashes are recorded alongside these bounds. Czech game text is a new translation for this project, not a third-party asset.

## Evolution atlases (0.7.0)

`assets/evolution-strikes.png`, `evolution-rolls.png`, `evolution-celebrants.png`, and `evolution-barriers.png` are original owner-authorized imagegen outputs. The established mascots are identity/style references; no third-party anime character is copied. They contain 48 alternating strike, 28 roll, 64 fully clothed adult celebration/approach/hug, and 24 overhead-barrier frames: 164 total. The roll atlas actually has seven columns, explicitly registered as such; gameplay loops its five tucked middle poses. Celebrant rows have unequal spacing and explicit boundaries. PNG bytes remain unchanged. `assets/EVOLUTION-PROVENANCE.json` records dimensions, actual frame boundaries, opacity bounds/anchors and SHA-256 hashes. Opacity analysis only generates metadata; runtime crops and uniform scaling render the sprites. Same MPL-2.0 artwork terms and AI-output limitations above apply. Confetti, hearts, wind and smooth spatial color waves are original game code.

## Frontier atlases and runtime frame isolation (0.8.0)

`assets/frontier-heroes.png`, `frontier-boss.png`, and `frontier-parkour.png` are original owner-authorized imagegen outputs, 24 + 36 + 24 = 84 frames. Existing mascot identities/style are referenced. Ash Warden is an original ceramic/brass reactor robot, with no borrowed Sonic/Eggman art or code. The fire plant is original and no Mario artwork/code is used. PNG bytes remain unchanged. `packaging/register_frontier.py` reads alpha components and emits metadata only; regeneration uses Pillow, NumPy and SciPy. `assets/FRONTIER-PROVENANCE.json` records all source hashes, real grid/row boundaries, main-silhouette spans and manually calibrated anatomical reference spans, including old hero atlases. `scripts/frame_bank.gd` copies these spans into separate padded in-memory textures for rendering, preventing cross-frame sampling and discarding unrelated components. Body lean/wing extent no longer drives head scaling. The same MPL-2.0 artwork terms and AI-output limitations above apply. New biome scenery, chase logic and particle effects are original project code.

## Motion atlases (0.9.0)

Ten new AI-generated original PNG sheets contain 997 physically drawn frames. `assets/MOTION-PROVENANCE.json` records original output identity, SHA-256, actual gutters, silhouette spans and common sheet scales. `packaging/register_motion.py` reads alpha without modifying PNGs. The eleven-column world sheet is registered honestly as eleven, without duplicated padding. Hero/art source originals and all historical notices remain. Static ground objects use the prior parkour sheet; active animated poses use the new registry. New future animation sheets require at least ten actual drawn columns; static props are exempt.

## Encounters (0.10.0)

Three new original AI-generated PNGs / 300 drawn frames: 12×8 weapon poses, 12×9 bosses, 12×8 physical defeats. `assets/ENCOUNTERS-PROVENANCE.json` records original output identities, SHA-256, real gutters, silhouette spans, common per-character pair scales and measured muzzle anchors. `packaging/register_encounters.py` reads original alpha; no source PNG is rewritten. The final weapon atlas corrects the preliminary Aion identity to its cyan-tipped gills/blue eyes; only the final atlas is shipped. Historical motion sheets remain.

## 0.11 canonical hero animation artwork

Five new original AI-assisted PNG outputs are included unchanged as canonical-aion/owl/sheep/wolf/rolls.png. The owner explicitly requested fidelity to the four existing character designs. Authorized Drive turnaround references and accepted original runner references are identified in assets/CANONICAL-PROVENANCE.json, which also records source hashes and actual per-row frame boundaries. Runtime crops use silhouette spans, a shared scale per character and anatomical origins; no source PNG is retouched. The dedicated compact roll atlas has eight visually reviewed clockwise angles per hero. Prior artwork remains for provenance and historical fallback.

## 0.12 mobility and contact animations

Two unchanged original AI-assisted PNG outputs, agility-wolf.png and agility-owl.png, add64 drawn poses. Original owner turnaround and accepted canonical references are recorded in AGILITY-PROVENANCE.json along with hashes, silhouette spans and reviewed near-eye registrations. Wolf gallop, bite, claw and sprint bite; owl calm glide, two forward wing attacks and airborne beak. No source PNG is retouched; contact-only claw lines are original runtime drawing. Aion/sheep artwork remains unchanged.

## 0.13 interface and Fragaria

Pixelify Sans is bundled unchanged under SIL Open Font License 1.1 in assets/PixelifySans.ttf with assets/PIXELIFY-OFL.txt. Upstream: https://github.com/google/fonts/tree/main/ofl/pixelifysans . TR/EN/CS glyph coverage is checked locally. The previous Lexend font and license remain in the source. No runtime font CDN is used. From 0.72 it draws only the Fragaria Interactive wordmark.

Jersey 10 (Copyright 2023 The Soft Type Project Authors) is bundled unchanged under SIL Open Font License 1.1 in assets/fonts/Jersey10-Regular.ttf with assets/fonts/OFL-Jersey10.txt; it is the interface face from 0.72. Upstream: https://github.com/google/fonts/tree/main/ofl/jersey10 (source project https://github.com/googlefonts/soft-type-jersey). Retrieval date and SHA-256 are recorded in assets/fonts/README.md. TR/EN glyph coverage is checked by tests/test_campaign_phone_layout.gd. No runtime font CDN is used.

The transparent Fragaria strawberry is an owner-authorized cutout generated from the supplied reference. Its source reference and SHA-256 are recorded in assets/FRAGARIA-PROVENANCE.json. The original Drive JPEGs remain unchanged. Brand text, actual loading progress and version are rendered separately. All existing hero PNGs are unchanged; only anatomical registration metadata is corrected.

## 0.15.1 creature animation and touch artwork

`assets/woodland-creatures.png` is a new original owner-authorized AI-assisted imagegen output: four species × six actual drawn poses (bat, moss slime, copper beetle, storm wisp). The PNG is preserved byte-for-byte. `assets/CREATURES-PROVENANCE.json` records its generation identity, source SHA-256, real frame rectangles, alpha spans, common species scales and anatomical origins. `packaging/register_creatures.py` only reads artwork and writes registration metadata. The preceding MPL-2.0 terms and AI-output limitations apply; no third-party enemy character is copied. All existing hero, crow and gnome PNGs remain unchanged. Touch-button silhouettes and bitmap action icons are original project code under MPL-2.0.

## 0.16 Aionverse landscapes, common fruit and Emre

Four original owner-authorized AI-assisted imagegen outputs are retained byte-for-byte: `aionverse-landscapes.png` (six scene panels), `orchard-fruits.png` (eight common fruits), and `emre-movement.png` / `emre-encounters.png` (72 drawn poses each). Emre's established identity is based on the owner's Drive model sheet, file1_gDPSpL7sQDdO791wWfx4zzZWQksbZPk, titleTavsan_Emre_Modelleme_Paftasi.png: tan fur, green eyes, blue shirt, red tie, charcoal trousers and cream tail. No third-party rabbit, game scene or fruit asset pack is copied. Source generation identities, hashes, real rectangles, spans and origins are in EMRE-/ORCHARD-/LANDSCAPE-PROVENANCE.json. `packaging/register_orchard.py` reads images and writes metadata only. Source PNGs are not retouched. The preceding MPL-2.0 terms and AI-output limitations apply. All41 preceding PNGs remain unchanged. The existing OFL Noto CJK subset includes additional glyphs needed by the new names and fruit translations; original licenses and existing glyphs are retained.

## 0.17 wind-responsive flora

`assets/aionverse-flora.png` is one new original owner-authorized AI-assisted output, retained unchanged: six species × three actual drawn poses. Flowering cactus, snow fir/lantern, willow, city planter, forest fern/mushroom and ember basalt flora. `assets/FLORA-PROVENANCE.json` identifies the source generation, SHA-256, actual cell rectangles, alpha spans, shared root/floor and one scale per species. `packaging/register_flora.py` reads the original PNG and writes metadata only. The preceding MPL-2.0 terms and AI-output limitations apply. All45 previous asset PNGs, including canonical hero/gun atlases, remain byte-identical. Existing runtime gun textures are read-only cropped into isolated in-memory overlays for mobility; no source image is edited.

## 0.18 low somersault poses

`assets/low-somersaults.png` is an original owner-authorized AI-assisted output, retained unchanged. Source generationexec-546554f4-c748-4a99-b728-e81907038713; references are the project's accepted canonical roll sheet and Emre movement sheet. Exactly12 actual drawn cells ×5 heroes =60 poses. Bending, low clockwise rotation and recovery are distinct drawings. `assets/LOW-ROLLS-PROVENANCE.json` records the SHA-256, real nonuniform gutters, alpha spans, one per-character scale, fixed body axis and ground origin. `packaging/register_low_rolls.py` reads pixels and emits metadata; it never retouches a PNG. The previous46 asset PNGs remain unchanged. Existing MPL-2.0 terms and AI-output limitations apply. Offline OFL font subsets expand only for new localized control text, retaining previous mappings.

## 0.19 faithful shoulder poses and independent Eren

`assets/shoulder-somersaults.png` is an unchanged original owner-authorized AI-assisted output (generationexec-3ffdcb46-a057-4ac2-892b-410313513491):12 actual drawn cells ×5 approved heroes =60 poses, using the accepted model sheets. Knees, palms, shoulder turnover and recovery remain distinct; no rolling sphere or frame-dependent scale.

`assets/eren-animations.png` is an unchanged original owner-authorized AI-assisted output (generationexec-9d6b3fef-8769-430d-a745-6dfbd85f46bf):79 actual poses,7 in row0 and8 in each remaining9 rows. Eren is separate from Emre. Owner's original Eren sketch is the primary design reference; a draft turnaround informs palette, without claiming final canonical approval of that draft. Private reference originals are not republished. The two provenance JSON files record original SHA-256, gutters, silhouette spans and registration. `packaging/register_shoulder_poses.py` reads images and emits metadata without editing pixels.

`packaging/register_stable_heads.py` compares actual face/nose/cheek/outline source pixels and registers them to one anatomical marker and source pixel phase. It changes metadata only, retaining all prior PNG bytes. `assets/HEAD-REGISTRATION.json` records probe results, residuals and origins. Offline OFL font subset retains prior mappings and adds only localized Eren/help glyphs. Existing MPL-2.0 terms and AI-output limitations apply.

## 0.20 six pixel hero atlases

`assets/pixel-{aion,owl,sheep,wolf,rabbit,eren}.png` are six original, owner-authorized AI-assisted outputs:396 unique source drawings. The owner's model references preserve each species, clothing and identifying palette. The inline black-cat artwork informs pixel rendering quality only; no cat pixels, costume or third-party asset is incorporated. Private model originals are not republished. `PIXEL-HEROES-PROVENANCE.json` records generation IDs, SHA-256, source crop/spans, shared scales, face probes, aliases and measured muzzles. Virtual enemy-faceplant clips reuse four existing drawings each; those are not counted as new artwork. Original49 PNGs remain byte-identical. `register_pixel_heroes.py` reads source pixels and writes metadata, never retouching/resampling the source PNGs. Existing MPL-2.0 terms and AI-output limitations apply; no claim of hand-drawn manufacture or owner approval of new canon.

### 0.22.0 model-faithful visual revision

Six new AI-assisted PNG outputs (222 drawn source poses/icons): polish-aion, polish-sheep, polish-rolls, polish-abilities, polish-enemies and polish-pickups. Original files are retained unchanged, including all previous hero sheets. The owner-authorized Aion/sheep/owl model turnarounds define species, anatomy, colors and costume; private reference sheets are not redistributed. Sheep run and firearm-run now depict an upright biped. Eren retains his own established jacket, striped tie, freckles and eye color. POLISH-PROVENANCE.json and PIXEL-HEROES-PROVENANCE.json record generation identifiers, SHA-256, real isolated frame spans, anatomical landmarks and constant per-source calibration. The existing project artwork/AI-output terms above apply. Technical QA does not substitute for owner art approval.
