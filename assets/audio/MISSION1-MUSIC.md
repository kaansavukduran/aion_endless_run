# Mission 1 soundtrack

- `mission1-forest.ogg` is MintoDog’s [Forest Stage](https://opengameart.org/content/forest-stage), published under [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/).
- `mission1-water.ogg`, `mission1-terrace.ogg`, and `mission1-roots.ogg` are original route themes under the repository’s MPL-2.0 license. They use synthesized tones and authored note sequences with no external samples.
- `mission1-boss-battle.ogg` is the original Root Engine theme. The 16-bar score has a D minor brass motif, a half-time bridge and a heavier reprise. It begins when the boss engages and fades into the victory cue.
- `mission1-workshop.ogg` is **Fener Taslağı**, the original 30-second Ölümsüz Dede workshop loop. It uses a C-Dorian melody, synthesized wooden taps, plucked bass and soft chimes. It contains no outside recordings or samples and is covered by the repository's MPL-2.0 license. Regenerate it with `python3 packaging/prepare_workshop_audio.py` using NumPy and FFmpeg with libvorbis.
- `fire-*.wav` and `root-charge.wav` are original, code-authored synthesizer effects with no external samples. Each weapon and vehicle triggers its sound on the projectile and muzzle-flash event. The charge alert plays when the danger lane first appears.
- `sprint-ignite.wav` is the original 420 ms ember and rushing-air cue for Ayça and Eren. Each powered sprint plays it once at ignition.
- `m1-hive-ready.wav`, `m1-hive-drop.wav`, `m1-hive-splash.wav`, `m1-assist-stone.wav` and `m1-assist-bite.wav` are original synthesized cues under MPL-2.0. Their generator is `packaging/prepare_m1_finale_forge_audio.py`. They trigger on the hive's real windup, release and landing, Ömer's release frame and Melun's bite contact.

Rebuild the original theme and effects with `python3 packaging/prepare_finale_audio.py` using NumPy and FFmpeg with libvorbis. The game uses the same sound and volume settings for all tracks.
