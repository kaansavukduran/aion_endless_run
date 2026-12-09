"""Render the original Mission 1 score. All oscillators and drum hits are synthesized here."""
from pathlib import Path
from functools import lru_cache
import subprocess
import numpy as np

RATE = 32000
OUT = Path(__file__).resolve().parents[1] / "assets/audio"
# Key, tempo, four chord roots in semitones, eight melody intervals, lead, drum feel.
SCORES = {
    "menu": (55, 106, [0,5,3,7], [7,12,10,7,3,5,2,0], "keys", "swing"),
    "workshop": (57, 100, [0,5,0,7], [0,3,7,9,7,5,3,2], "vibes", "swing"),
    "forest": (50, 142, [0,0,5,7], [7,0,3,5,10,7,5,2], "brass", "march"),
    "quay": (52, 137, [0,3,5,7], [0,7,5,3,2,5,3,0], "guitar", "funk"),
    "junction": (55, 126, [0,5,3,7], [3,7,12,10,7,5,0,2], "keys", "funk"),
    "canopy": (57, 149, [0,3,7,5], [12,7,10,5,7,3,5,2], "brass", "swing"),
    "water": (53, 109, [0,5,8,7], [0,2,7,5,3,10,7,2], "vibes", "funk"),
    "summit": (54, 133, [0,7,3,5], [7,10,12,14,10,7,2,5], "guitar", "swing"),
    "terrace": (60, 135, [0,5,3,7], [3,5,9,7,12,10,7,5], "keys", "swing"),
    "roots": (49, 125, [0,1,5,7], [0,3,2,0,7,6,3,2], "guitar", "march"),
    "causeway": (55, 151, [0,3,5,8], [7,3,0,5,10,12,7,5], "brass", "funk"),
    "relay": (51, 145, [0,5,1,7], [0,6,7,10,7,3,2,0], "keys", "march"),
    "arena": (48, 112, [0,1,0,7], [0,7,1,3,7,6,1,0], "brass", "sparse"),
    "boss-battle": (50, 164, [0,1,5,6], [0,7,6,3,10,7,1,0], "brass", "heavy"),
    "endless": (52, 150, [0,5,7,3], [0,3,7,12,10,5,7,2], "guitar", "funk"),
}


@lru_cache(maxsize=512)
def note(voice, midi, length):
    t = np.arange(length) / RATE
    hz = 440 * 2 ** ((midi - 69) / 12)
    p = 2 * np.pi * hz * t
    if voice == "brass":
        pitch = p + .2*np.sin(2*np.pi*5*t)*np.minimum(1, t*4)
        wave = sum(np.sin(i*pitch) * (1+.24*np.sin(i*.84)) / i**.85
                   * (1-np.exp(-t*(125/i+10))) for i in range(1, 11))
    elif voice == "guitar":
        wave = np.tanh(1.6*(np.sin(p)+.56*np.sin(2*p)+.27*np.sin(3*p+.04)))
        wave *= .5+.5*np.exp(-t*6)
    elif voice == "bass":
        wave = np.sin(p)+.43*np.sin(2*p)+.28*np.sin(3*p)*np.exp(-t*7)
    elif voice == "keys":
        wave = np.sin(p+2.1*np.exp(-t*9)*np.sin(2*p))*(.55+.45*np.exp(-t*3))
    else:
        wave = (np.sin(p)+.33*np.sin(4.01*p)*np.exp(-t*7))*np.exp(-t*2.4)
    envelope = np.minimum(1,t/(.021 if voice=="brass" else .007))
    envelope *= np.minimum(1, np.maximum(0,(length/RATE-t)/.042))
    return (wave*envelope).astype("float32")


def kit():
    rng = np.random.default_rng(812)
    hits = {}
    for key, sec in [("kick",.32),("snare",.23),("hat",.10),("ride",.40),("tom",.25)]:
        t = np.arange(int(sec*RATE))/RATE
        noise = rng.uniform(-1,1,len(t))
        edge = np.diff(noise,prepend=0)
        if key=="kick":
            wave=np.sin(2*np.pi*(46*t+1.55*(1-np.exp(-t*45))))*np.exp(-t*13)+.16*edge*np.exp(-t*210)
        elif key=="snare":
            wave=(.72*noise+.12*edge)*np.exp(-t*18)+.48*np.sin(2*np.pi*178*t)*np.exp(-t*30)
        elif key=="tom":
            wave=np.sin(2*np.pi*(97*t+.84*(1-np.exp(-t*28))))*np.exp(-t*13)
        else:
            wave=(.72*edge+.23*np.sin(2*np.pi*3711*t)*np.sin(2*np.pi*6491*t))*np.exp(-t*(42 if key=="hat" else 12))
        hits[key]=(wave*np.minimum(1,t*1150)).astype("float32")
    return hits


def render(name, score, drums):
    key,bpm,roots,melody,lead,feel=score
    beat=60/bpm
    bars=16
    buffer=np.zeros((round(bars*4*beat*RATE),2),dtype="float32")

    def place(at, wave, gain, pan=0):
        start=round(at*beat*RATE)%len(buffer)
        stereo=wave[:,None]*gain*np.array([1-pan,1+pan])
        n=min(len(wave),len(buffer)-start)
        buffer[start:start+n]+=stereo[:n]
        if n<len(wave):
            buffer[:len(wave)-n]+=stereo[n:]

    def play(at,voice,pitch,beats,gain,pan):
        sound=note(voice,pitch,round(beats*beat*RATE))
        place(at,sound,gain,pan)
        if voice not in ["bass","guitar"]:
            place(at+.325,sound,gain*.12,-pan)

    for b in range(bars):
        start=4*b
        root=key+roots[(b//2 if b<8 else b)%4]
        bridge=8<=b<12
        heavy=feel=="heavy"
        accent=.79 if name in ["workshop","menu","arena"] else 1
        for i in range(8):
            off=.13 if feel=="swing" and i%2 else 0
            place(start+i*.5+off,drums["ride" if (b>=12 and i%2==0) else "hat"],
                  (.12 if i%2==0 else .07)*accent,.34)
        kicks=[0,2] if feel=="sparse" or bridge else [0,1.5,2.75] if feel=="funk" else [0,2,3.5]
        for pos in kicks:
            place(start+pos,drums["kick"],.48*accent)
        for pos in ([2] if bridge or feel=="sparse" else [1,3]):
            place(start+pos,drums["snare"],.35*accent,-.08)
        if b%4==3:
            for i,pos in enumerate([3.25,3.5,3.75]):
                place(start+pos,drums["tom" if i==1 else "snare"],(.12+i*.065)*accent,(i-1)*.28)
        elif feel in ["march","heavy"]:
            place(start+2.75,drums["snare"],.095,-.12)
        bass=[(0,0,.8),(1,7,.46),(1.75,10,.23),(2,0,.68),(3,7,.4),(3.5,2,.43)]
        if bridge: bass=[(0,0,1.45),(2,7,.7),(3,3,.65)]
        for at,interval,duration in bass:
            play(start+at,"bass",root-12+interval,duration,.23,0)
        for at in ([.75,2.5] if bridge else [.5,1.75,2.5,3.5]):
            for offset in [3 if b%4!=3 else 4,7]:
                play(start+at,"guitar",root+offset,.21 if not heavy else .32,.077,-.43)
        # A four-bar call, an answering lower register, a breakdown, then a tutti reprise.
        rhythm=([0,.75,1.5,2.75] if b%2==0 else [.5,1.25,2,3.25])
        if bridge:rhythm=[0,1.5,3]
        for i,at in enumerate(rhythm):
            idx=(b%2*4+i+(2 if b in [5,7,13,15] else 0))%8
            pitch=root+melody[idx]+(0 if bridge else 12)
            length=[.42,.32,.75,.55][i] if not bridge else [.95,.68,.82][i]
            voice=("vibes" if lead=="keys" else "keys") if bridge else lead
            play(start+at,voice,pitch,length,.165 if voice=="brass" else .20,.12)
            if (heavy or b>=12) and not bridge and i in [0,2]:
                play(start+at,"brass",pitch-5,length*.85,.09,-.24)
    buffer=np.tanh(buffer*1.3)
    buffer*=.88/max(.01,np.abs(buffer).max())
    subprocess.run(["ffmpeg","-loglevel","error","-y","-f","f32le","-ar",str(RATE),"-ac","2",
                    "-i","pipe:0","-c:a","libvorbis","-q:a","2",str(OUT/f"mission1-{name}.ogg")],
                   input=buffer.astype("<f4").tobytes(),check=True)


def render_phase_breaks(drums):
    """Short drum calls in the battle score's tempo, played over its continuous loop."""
    import wave
    beat = 60 / SCORES["boss-battle"][1]
    for phase, pattern in [(2, [(0, "tom"), (.5, "tom"), (1, "kick")]),
                           (3, [(0, "snare"), (.25, "snare"), (.5, "tom"), (.75, "tom"), (1, "kick")])]:
        pcm = np.zeros(round(RATE * (beat + .4)), dtype="float32")
        for at, name in pattern:
            sample = drums[name]
            start = round(at * beat * RATE)
            pcm[start:start+len(sample)] += sample * .55
        with wave.open(str(OUT / f"m1-boss-phase-{phase}.wav"), "wb") as out:
            out.setparams((1, 2, RATE, 0, "NONE", ""))
            out.writeframes((np.clip(pcm, -1, 1) * 24576).astype("<i2").tobytes())


if __name__=="__main__":
    drums=kit()
    render_phase_breaks(drums)
    for name,score in SCORES.items():
        render(name,score,drums)
