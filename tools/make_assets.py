"""Generates the sound effects and app icon. Original, synthesised from scratch."""
import wave
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw

RATE = 44100
OUT = Path(__file__).resolve().parent.parent / "Resources"
rng = np.random.default_rng(7)

def t(seconds):
    return np.arange(int(RATE * seconds)) / RATE

def click(seconds, body_hz, decay, noise, body):
    x = t(seconds)
    n = np.diff(rng.standard_normal(len(x) + 1))          # bright noise: the contact
    return noise * n * np.exp(-x * decay * 3) + body * np.sin(2 * np.pi * body_hz * x) * np.exp(-x * decay)

def at(total, *parts):
    out = np.zeros(int(RATE * total))
    for start, sig in parts:
        i = int(RATE * start)
        out[i:i + len(sig)] += sig[:len(out) - i]
    return out

def save(name, sig, peak):
    fade = int(RATE * 0.004)
    sig[-fade:] *= np.linspace(1, 0, fade)
    sig = sig / np.abs(sig).max() * peak
    with wave.open(str(OUT / f"{name}.wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
        w.writeframes((sig * 32767).astype("<i2").tobytes())

# clack: key down then key up
save("clack", at(0.16, (0, click(0.07, 190, 70, 0.55, 1.0)), (0.075, click(0.06, 320, 95, 0.45, 0.5))), 0.55)
save("open", at(0.14, (0, click(0.10, 115, 45, 0.20, 1.0)), (0.035, click(0.06, 420, 90, 0.25, 0.4))), 0.40)
save("tick", at(0.05, (0, click(0.04, 1900, 170, 0.35, 0.45))), 0.18)
save("pin", at(0.20, (0, click(0.05, 880, 80, 0.2, 0.8)), (0.06, click(0.13, 1320, 32, 0.05, 0.8))), 0.35)
save("trash", at(0.18, (0, click(0.09, 150, 40, 0.6, 0.5)), (0.07, click(0.09, 90, 40, 0.4, 0.8))), 0.40)

# Icon: a chunky cream keycap with an orange legend of two stacked sheets.
S = 1024
img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
d.rounded_rectangle((90, 130, 934, 950), 190, fill=(185, 172, 145, 255))
d.rounded_rectangle((90, 80, 934, 880), 190, fill=(231, 223, 203, 255))
d.rounded_rectangle((180, 140, 844, 780), 130, fill=(248, 244, 233, 255))
d.rounded_rectangle((330, 270, 610, 590), 40, outline=(228, 87, 46, 255), width=38)
d.rounded_rectangle((430, 350, 710, 670), 40, fill=(228, 87, 46, 255))
for y in (430, 505, 580):
    d.rounded_rectangle((485, y, 655, y + 26), 13, fill=(248, 244, 233, 255))
img.save(OUT / "AppIcon.icns")
img.resize((256, 256), Image.LANCZOS).save("/tmp/icon-preview.png")
