"""Synthesize the project's original mono sound cues and a loopable town theme."""
from array import array
from math import exp, pi, sin
from pathlib import Path
import wave

OUTPUT = Path(__file__).resolve().parents[1] / "art" / "audio"
RATE = 16000


def cue(melody, duration, gain):
    samples = array("h")
    for i in range(round(duration * RATE)):
        time = i / RATE
        value = 0
        for start, pitch in melody:
            t = time - start
            if 0 <= t <= 1.5:
                hz = 440 * 2 ** ((pitch - 69) / 12)
                attack = min(1, t / 0.026)
                release = min(1, (1.5 - t) / 0.12)
                value += attack * release * exp(-t * 4.5) * (sin(2*pi*t*hz) + 0.21*sin(2*pi*t*hz*2))
        samples.append(round(max(-1, min(1, value * gain)) * 32767))
    return samples


def write(name, melody, duration, gain):
    with wave.open(str(OUTPUT / f"{name}.wav"), "wb") as file:
        file.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
        file.writeframes(cue(melody, duration, gain).tobytes())


if __name__ == "__main__":
    OUTPUT.mkdir(parents=True, exist_ok=True)
    write("welcome-cat", [(0, 72), (.105, 76), (.225, 79)], 1.5, .18)
    write("district-event", [(0, 57), (.10, 64), (.27, 69)], 1.7, .20)
    pattern = ((48, 55, 60, 64), (45, 52, 57, 60), (41, 48, 53, 57), (43, 50, 55, 59))
    notes = [(bar*2.6+beat*.53, key) for bar, chord in enumerate(pattern*2) for beat, key in enumerate(chord)]
    write("evening-in-the-alley", notes, 20.8, .12)
