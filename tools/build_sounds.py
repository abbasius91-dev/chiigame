"""Render Castle Escape's mono 16-bit sounds with the Python standard library."""
from array import array
from math import exp, sin, tau, sqrt
from pathlib import Path
from random import Random
import wave

RATE = 22050
OUT = Path(__file__).resolve().parents[1] / "assets/sounds"
OUT.mkdir(parents=True, exist_ok=True)
rng = Random(713)


def track(seconds):
    return array("f", [0]) * round(seconds * RATE)


def save(name, data):
    peak = max(map(abs, data))
    samples = array("h", (round(x * 30000 / peak) for x in data))
    with wave.open(str(OUT / (name + ".wav")), "wb") as wav:
        wav.setparams((1, 2, RATE, 0, "NONE", ""))
        wav.writeframes(samples.tobytes())
    print(name, "rms", round(sqrt(sum(x*x for x in samples)/len(samples))/32768, 3))


def voice(data, start, length, hz, gain, shape="tri", end=None, decay=2, attack=.003):
    offset = round(start * RATE)
    phase = noise = 0
    for i in range(round(length * RATE)):
        t = i / RATE
        u = t / length
        freq = hz if end is None else end + (hz - end) * (1-u)**3
        phase = (phase + freq / RATE) % 1
        if shape == "air":
            noise += min(1, freq * 5 / RATE) * (rng.uniform(-1, 1) - noise)
            value = noise
        elif shape == "pulse":
            value = .75 if phase < .25 else -.25
        elif shape == "sine":
            value = sin(tau * phase)
        else:
            value = round((4 * abs(phase - .5) - 1) * 8) / 8
        env = min(1, t / attack, (length-t) / .018) * exp(-decay*u)
        data[(offset+i) % len(data)] += gain * env * value


def effect(name, seconds, *parts):
    data = track(seconds)
    for part in parts:
        voice(data, *part)
    save(name, data)


effect("sword", .26, (0,.155,4100,1,"air",300,1,.055),
       (.014,.14,980,.19,"tri",105,1,.038), (.065,.19,1850,.09,"sine",1610,5))
effect("bow", .32, (0,.055,3900,.65,"air",550), (0,.23,485,.65,"pulse",188,4),
       (.005,.31,248,.55,"tri",196,4), (.04,.22,2400,.35,"air",420,2,.04))
effect("impact", .13, (0,.075,4400,1,"air",920,4), (0,.12,275,.8,"tri",58,4),
       (0,.08,1300,.35,"pulse",390,5))
effect("enemy_hurt", .21, (.016,.18,180,.8,"pulse",61,3),
       (.015,.19,930,1,"air",170), (.02,.15,145,.5,"tri",54))
effect("hero_hurt", .38, (0,.16,320,.7,"tri",80), (.045,.15,415,.65,"pulse",278),
       (.149,.22,246,.75,"pulse",123), (.15,.23,124,.45,"tri",62))
effect("pickup", .44, (0,.11,659,.55,"pulse"), (.065,.13,988,.5,"pulse"),
       (.135,.29,1318,.65,"tri",None,4), (.145,.28,1976,.15,"sine",None,5))

# Sixteen bars, 96 BPM. Echoes wrap back into the first bar.
beat = .625
music = track(64 * beat)
roots = [38,34,41,36,38,34,31,33,38,41,36,34,31,38,33,33]
melody = [
    [74,0,0,69,72,0,69,0], [65,0,0,0,0,67,69,0],
    [72,0,0,76,77,0,76,0], [72,0,67,0,0,0,0,0],
    [74,0,0,69,72,0,77,0], [76,0,74,0,0,0,69,0],
    [70,0,0,67,62,0,65,0], [64,0,0,0,73,0,0,0],
    [77,0,76,0,74,0,0,69], [72,0,0,0,69,0,0,0],
    [67,0,72,0,76,0,74,0], [70,0,0,0,65,0,0,0],
    [67,0,0,69,70,0,74,0], [69,0,0,65,62,0,0,0],
    [64,0,0,69,73,0,76,0], [69,0,0,0,0,0,0,0]]


def pitch(note):
    return 440 * 2**((note-69)/12)


for bar, root in enumerate(roots):
    start = bar * beat * 4
    third = 3 if root in (38,31) else 4
    for step, interval in enumerate([0,7,12,third+12,7,12,19,12]):
        t = start + step * beat / 2
        voice(music,t,.29,pitch(root+12+interval),.13,"tri",None,3)
        if step in (0, 4, 7):
            voice(music,t,.29 if step == 7 else 1.12,pitch(root + (7 if step==7 else 0)),.32)
        if step in (0, 5):
            voice(music,t,.19,150,.24,"sine",45,4)
        if step in (2, 6):
            voice(music,t,.13,2700,.12,"air",650,4)
        note = melody[bar][step]
        if note:
            for delay, level in [(0,.29),(.75*beat,.075)]:
                voice(music,t+delay,.54,pitch(note),level,"pulse",None,3,.012)
                voice(music,t+delay,.65,pitch(note)/2,level*.45)
save("castle", music)

# A different loop length lets the cave sounds drift against the score.
cave = track(23)
for i in range(len(cave)):
    t = i / RATE
    cave[i] = .042*sin(tau*55*t + sin(tau*3*t/23)) + .025*sin(tau*82*t)
for t in range(0,23,2):
    voice(cave,t,5,135,.42,"air",45,1.5,1.8)
for t in [.85,1.24,5.6,9.3,10.4,16.2,20.72,22.86]:
    f = rng.choice([550,733,880,1100])
    for delay, level in [(0,.34),(.16,.12),(.33,.055),(.54,.03)]:
        voice(cave,t+delay,.21,f*.63,level,"sine",f,6)
for t in [3.8,14.35]:
    for f in [220,329,557,824]:
        voice(cave,t,1.9,f,.038,"sine",None,4,.025)
save("dungeon", cave)
