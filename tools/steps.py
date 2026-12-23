# خطوات مسجلة حقيقية (Fantozzi و Kenney، رخصة CC0) إلى ملف واحد خفيف: 18 طول uint32 وبعدها الصوت s16 بـ22050
import subprocess, numpy as np, struct, sys
ST, KE, SA, OUT = sys.argv[1:5]
R = 22050
def rd(f, fl="anull"):
    b = subprocess.run(["ffmpeg", "-v", "error", "-i", f, "-ac", "1", "-af", fl, "-ar", str(R), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(b, np.float32).copy()
def fit(x, n):
    y = np.zeros(n, np.float32); m = min(n, len(x)); y[:m] = x[:m]; return y
def start(x):
    i = int(np.argmax(np.abs(x) > 0.04 * np.abs(x).max())); return x[max(0, i - 60):]
out = []
for kind in ("road", "tile", "grass"):
    for k in range(6):
        nm = ("L" if k % 2 == 0 else "R") + str(k // 2 + 1)
        thud = start(rd(f"{KE}/concrete{k % 5 + 1}.ogg", "highpass=f=45,lowpass=f=260"))
        thud /= np.abs(thud).max()
        if kind == "road":
            x = start(rd(f"{ST}/Fantozzi-Stone{nm}.ogg", "lowpass=f=5200,equalizer=f=2600:t=q:w=1.2:g=-3"))
            n = int(0.30 * R); x = fit(x, n); x /= np.abs(x).max(); x += fit(thud, n) * 0.22
        elif kind == "tile":
            x = start(rd(f"{ST}/Fantozzi-Stone{nm}.ogg", "lowpass=f=7500,aecho=1:0.5:23|37:0.16|0.09"))
            n = int(0.34 * R); x = fit(x, n); x /= np.abs(x).max(); x += fit(thud, n) * 0.14
        else:
            x = start(rd(f"{SA}/sand{k + 1}.ogg", "lowpass=f=4200"))
            n = int(0.34 * R); x = fit(x, n); x /= np.abs(x).max(); x += fit(thud, n) * 0.12
        f = int(0.05 * R); x[-f:] *= np.linspace(1, 0, f); x[:30] *= np.linspace(0, 1, 30)
        # نفس العلو لكل الخطوات
        rms = np.sqrt((x[: int(0.2 * R)] ** 2).mean()); x *= 0.13 / rms
        x = np.tanh(x * 1.1) * 0.92
        out.append((x * 32000).astype("<i2").tobytes())
open(OUT, "wb").write(struct.pack("<18I", *[len(b) for b in out]) + b"".join(out))
print("KB", sum(map(len, out)) // 1024)
