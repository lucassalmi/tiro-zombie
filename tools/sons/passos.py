"""Receita dos passos do soldado: corta um passo por arquivo, limpa o fundo e iguala o volume.
Uso: python passos.py <concreto.aiff> <grama.wav> [pasta de saída] [pasta das imagens]
Precisa do ffmpeg no PATH e do numpy. Sem pasta de saída, grava em assets/sounds."""
import os, subprocess, sys
import numpy as np

SR = 44100
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
CONCRETE_SRC, GRASS_SRC = sys.argv[1], sys.argv[2]
OUT = sys.argv[3] if len(sys.argv) > 3 else os.path.join(ROOT, "assets", "sounds")
IMG = sys.argv[4] if len(sys.argv) > 4 else ""

# concreto: o começo de cada passo na gravação (os mais limpos e fortes, cada um sem o próximo)
CONCRETE_ONSETS = [1.226, 3.220, 4.102, 5.060, 6.498, 6.862]
CONCRETE_LEN = 0.24
CONCRETE_PRE = 0.005  # o ataque fica a poucos ms do começo
# grama: onde está a crista de cada uma das 5 roçadas (procura o ponto mais forte em volta)
GRASS_CRESTS = [0.20, 0.55, 0.92, 1.26, 1.59]
GRASS_PRE = 0.052  # a crista fica a 52 ms do começo, com entrada suave
GRASS_LEN = [0.23, 0.23, 0.23, 0.23, 0.14]  # a última para antes de uns estalos que vêm depois

# volume: força (janela de 50 ms, com o grave pesando menos, como no ouvido) igual em todos
LOUDNESS_DB = -23.7
PEAK_MAX_DB = -3.0


def db(v):
    return 20 * np.log10(v + 1e-12)


def load(path, filters):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-af", "pan=mono|c0=0.5*c0+0.5*c1," + filters,
                          "-ar", str(SR), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype=np.float32).astype(np.float64)


def denoise(x, amount, floor, n=512, hop=128):
    """Tira o fundo parado (chiado, apitos): o perfil é o que sobra nos trechos quietos de cada faixa."""
    win = np.hanning(n)
    pad = np.concatenate([np.zeros(n), x, np.zeros(n)])
    frames = np.array([pad[i:i + n] * win for i in range(0, len(pad) - n, hop)])
    spec = np.fft.rfft(frames, axis=1)
    mag = np.abs(spec)
    noise = np.percentile(mag[n // hop:-n // hop], 30, axis=0)
    gain = np.clip(1.0 - amount * (noise / (mag + 1e-12)) ** 2, floor, 1.0)
    smooth = (np.roll(gain, 1, 0) + gain + np.roll(gain, -1, 0)) / 3.0
    gain = np.maximum(smooth, gain)  # suaviza sem comer o ataque
    out = np.zeros(len(pad))
    norm = np.zeros(len(pad))
    back = np.fft.irfft(spec * gain, n, axis=1)
    for k, i in enumerate(range(0, len(pad) - n, hop)):
        out[i:i + n] += back[k] * win
        norm[i:i + n] += win ** 2
    return (out / np.maximum(norm, 1e-6))[n:n + len(x)]


def fade(x, fade_in, fade_out):
    x = x.copy()
    a, b = int(fade_in * SR), int(fade_out * SR)
    x[:a] *= np.sin(np.linspace(0, np.pi / 2, a)) ** 2
    x[-b:] *= np.sin(np.linspace(np.pi / 2, 0, b)) ** 2
    return x


def ear(x, f=500.0):
    """Filtro simples de ouvido (grave pesa menos). O teste do jogo usa a mesma conta."""
    a = 1.0 / (1.0 + 2 * np.pi * f / SR)
    y = np.zeros_like(x)
    last_x = last_y = 0.0
    for i, v in enumerate(x):
        last_y = a * (last_y + v - last_x)
        last_x = v
        y[i] = last_y
    return y


def loudness(x):
    w = int(0.05 * SR)
    y = ear(x)
    return db(max(np.sqrt(np.mean(y[i:i + w] ** 2)) for i in range(0, max(1, len(y) - w), w // 10)))


def crest(x, around):
    w = int(0.01 * SR)
    lo, hi = int((around - 0.08) * SR), int((around + 0.08) * SR)
    y = ear(x[lo - w:hi + w])
    power = np.convolve(y ** 2, np.ones(w) / w, "same")[w:-w]
    return (lo + int(np.argmax(power))) / SR


def save(name, x):
    gain = min(LOUDNESS_DB - loudness(x), PEAK_MAX_DB - db(np.abs(x).max()))
    x = x * 10 ** (gain / 20)
    path = os.path.join(OUT, name + ".ogg")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "6", path], input=x.astype(np.float32).tobytes(), check=True)
    if IMG:
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", path, "-lavfi",
                        "showwavespic=s=600x160:colors=orange", "-frames:v", "1", os.path.join(IMG, name + ".png")], check=True)
    print("%-16s força %6.1f  pico %6.1f dB  %d ms" % (name, loudness(x), db(np.abs(x).max()), len(x) * 1000 // SR))


os.makedirs(OUT, exist_ok=True)
if IMG:
    os.makedirs(IMG, exist_ok=True)

# concreto: sem o ronco abaixo de 60 Hz e sem o agudo dos passarinhos
conc = denoise(load(CONCRETE_SRC, "highpass=f=80:p=2,highpass=f=80:p=2,highpass=f=80:p=2,lowpass=f=8000:p=2,lowpass=f=8000:p=2"), 2.0, 0.1)
for n, at in enumerate(CONCRETE_ONSETS, 1):
    a = int((at - CONCRETE_PRE) * SR)
    save("step_concrete_%d" % n, fade(conc[a:a + int(CONCRETE_LEN * SR)], 0.002, 0.09))

# grama: a roçada é baixa e cresce devagar; o corte pega os 52 ms antes da crista
grass = denoise(load(GRASS_SRC, "highpass=f=120:p=2,highpass=f=120:p=2,lowpass=f=10000:p=2"), 1.5, 0.15)
for n, around in enumerate(GRASS_CRESTS, 1):
    a = int((crest(grass, around) - GRASS_PRE) * SR)
    cut = grass[max(0, a):a + int(GRASS_LEN[n - 1] * SR)]
    cut = np.concatenate([cut, np.zeros(int(GRASS_LEN[n - 1] * SR) - len(cut))])
    save("step_grass_%d" % n, fade(cut, 0.025, 0.06))
