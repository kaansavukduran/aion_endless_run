# Mission 1 soundtrack

The fifteen `mission1-*.ogg` loops in version 0.81.0 are original compositions and synthesized recordings distributed under the repository’s royalty-free MPL-2.0 license. They contain no borrowed melodies, samples, or third-party performances. Each cue comprises sixteen bars. Rebuild the music with `python packaging/compose_arcade_score.py` (NumPy and FFmpeg with libvorbis).

The menu and workshop use electric keys and mallets. Shore, Quay, the two junctions, Canopy, Water, Terrace, Roots, Causeway and Relay have individual scores. The arena approach switches to a faster heavy brass arrangement when the Root Engine engages. Endless has its own guitar theme and switches to battle music at its boss.

- `fire-*.wav` and `root-charge.wav` are original, code-authored synthesizer effects with no external samples. Each weapon and vehicle triggers its sound on the projectile and muzzle-flash event. The charge alert plays when the danger lane first appears.
- `sprint-ignite.wav` is the original 420 ms ember and rushing-air cue for Ayça and Eren. Each powered sprint plays it once at ignition.
- `m1-hive-ready.wav`, `m1-hive-drop.wav`, `m1-hive-splash.wav`, `m1-assist-stone.wav` and `m1-assist-bite.wav` are original synthesized cues under MPL-2.0. Their generator is `packaging/prepare_m1_finale_forge_audio.py`. They trigger on the hive's real windup, release and landing, Ömer's release frame and Melun's bite contact.

The phase-two and phase-three drum calls use the original battle-score kit at 164 BPM. They play once on the corresponding health transition over the running score.
