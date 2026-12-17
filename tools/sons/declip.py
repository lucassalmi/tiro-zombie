"""Conserta picos estourados: acha os trechos achatados (2+ pontos iguais e altos)
e recalcula esses pontos pelo padrão do som em volta (interpolação autorregressiva)."""
import sys, subprocess
import numpy as np

src, dst = sys.argv[1], sys.argv[2]
raw = subprocess.run(["ffmpeg", "-v", "error", "-i", src, "-f", "f32le", "-ac", "2", "-ar", "44100", "-"], capture_output=True, check=True).stdout
x = np.frombuffer(raw, dtype=np.float32).reshape(-1, 2).astype(np.float64).copy()
P, HALF = 20, 300

def flat_runs(s):
    runs, n, i = [], len(s), 0
    while i < n - 1:
        if abs(s[i]) > 0.5 and abs(s[i + 1] - s[i]) < 1e-6:
            j = i + 1
            while j + 1 < n and abs(s[j + 1] - s[i]) < 1e-6:
                j += 1
            runs.append((i, j + 1))
            i = j + 1
        else:
            i += 1
    return runs

def repair(s, a, b):
    lo, hi = max(P, a - HALF), min(len(s), b + HALF)
    w = s[lo:hi].copy()
    miss = np.zeros(len(w), bool); miss[a - lo:b - lo] = True
    # coeficientes AR com os pontos bons
    rows = [t for t in range(P, len(w)) if not miss[t - P:t + 1].any()]
    X = np.array([w[t - P:t][::-1] for t in rows]); y = np.array([w[t] for t in rows])
    coef = np.linalg.lstsq(X, y, rcond=None)[0]
    filt = np.concatenate([[1.0], -coef])  # e_t = w_t - sum a_k w_{t-k}
    # erro de predição como matriz: E = A w
    m = len(w) - P
    A = np.zeros((m, len(w)))
    for r in range(m):
        A[r, r:r + P + 1] = filt[::-1]
    Au, Ak = A[:, miss], A[:, ~miss]
    wu = np.linalg.lstsq(Au, -Ak @ w[~miss], rcond=None)[0]
    level = abs(s[a]); sign = np.sign(s[a])
    k = np.arange(1, len(wu) + 1)
    bump = level * (1.0 + 0.06 * np.sin(np.pi * k / (len(wu) + 1)) + 0.004 * k)  # topo arredondado mínimo
    # o pico real passava do teto, mas sem exagero; os limites seguem a curva, então não sobra topo reto
    s[a:b] = sign * np.minimum(np.maximum(sign * wu, bump), bump * 1.18)

total = 0
for c in range(2):
    runs = flat_runs(x[:, c])
    for a, b in runs:
        repair(x[:, c], a, b)
    total += len(runs)
left = sum(len(flat_runs(x[:, c])) for c in range(2))
peak = np.abs(x).max()
print(f"trechos consertados: {total}, achatados que sobraram: {left}, pico novo: {peak:.3f}")
subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f64le", "-ar", "44100", "-ac", "2", "-i", "-", "-c:a", "pcm_f32le", dst], input=x.tobytes(), check=True)
