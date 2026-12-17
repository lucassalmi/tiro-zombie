"""Prepara os sons das armas para o jogo: corta, mono, tira o grave inútil, iguala o volume
com o tiro de M4 que o Lucas já aprovou e segura os picos (bom para fone de ouvido)."""
import subprocess, re, sys, os

FSL = "C:/Zombie/downloads/firearm-sound-library/arquivos/Prepared SFX Library/"
RIF = "C:/Zombie/downloads/gun-reload-sounds/assaultriflereload1.wav"
PIS = sys.argv[1]  # gravação da pistola já consertada
PUMP = "C:/Zombie/downloads/sons escopeta/86246__jeseid77__various-shotgun-pumps.aiff"
EVAN = "C:/Zombie/downloads/sons bullpup/393671__evanboyerman__auto-assault-riflegun-burst-outdoorclose-mixed.wav"
SHELL = "C:/Zombie/downloads/sons escopeta/563650__combatsfx4you__shotgun-shell-insert.wav"
OUT = "C:/Zombie/saidas/sons/armas/"
os.makedirs(OUT, exist_ok=True)

# alvo de volume (pico do volume percebido, em LUFS); a M4 (rifle_1) está em -23,3
SHOT = [
    # nome, origem, início, duração, alvo, extra
    ("ak_1", FSL + "AK-47/C_28P.wav", 0.59, 0.9, -23.0, ""),
    ("ak_2", FSL + "AK-47/C_28P.wav", 3.24, 0.9, -23.0, ""),
    ("ak_3", FSL + "AK-47/C_31P.wav", 0.32, 0.9, -22.0, ""),
    ("bullpup_1", FSL + "Savage 10 .300 Blackout/T_27P.wav", 0.93, 0.9, -23.5, ""),
    ("bullpup_2", FSL + "Savage 10 .300 Blackout/T_17P.wav", 0.84, 0.9, -23.0, ""),
    # bullpup grande: o tiro do EvanBoyerman (escolha do Lucas em 17/12); a 2ª variação é o mesmo tiro 4% mais grave
    ("bullpup_big_1", EVAN, 0.70, 0.95, -24.0, ""),
    ("bullpup_big_2", EVAN, 0.70, 0.95, -24.0, "asetrate=44100*0.96,aresample=44100,"),
]
# escopetas: o tiro gravado é um estalo curtíssimo. Para soar como calibre 12:
# grave reforçado, compressor rápido (encorpa o que vem logo depois do estalo) e um "bum" grave por baixo
SHOTGUN_BODY = "bass=g=5:f=110:w=0.8,"
SHOTGUN_COMP = "acompressor=threshold=0.08:ratio=5:attack=0.1:release=25:knee=4:makeup=6"
BUM = "aevalsrc='sin(2*PI*(95*t-62*t*t))*exp(-t/0.09)*(1-exp(-t/0.004))':s=44100:d=0.5"
SHOTGUNS = [
    # nome, origem, início, duração, volume do bum (dB)
    ("shotgun_1", FSL + "Model 12/K_22P.wav", 0.82, 1.4, -10.0),
    ("shotgun_2", FSL + "CD/H_21P.wav", 0.44, 1.4, -10.0),
    ("shotgun_3", FSL + "CD/H_21P.wav", 3.06, 1.4, -10.0),
    ("shotgun_combat_1", FSL + "Nova/O_21P.wav", 0.41, 1.2, -12.0),
    ("shotgun_combat_2", FSL + "Nova/O_21P.wav", 3.45, 1.2, -12.0),
    ("shotgun_combat_3", FSL + "Nova/O_17P.wav", 0.67, 1.2, -12.0),
]
# mecânica: força de 50 ms bem abaixo dos tiros, para a recarga nunca cobrir o tiro
MECH_TARGET = -21.0
MECH = [
    ("mag_out_1", RIF, 0.10, 0.32, ""),
    ("mag_in_1", RIF, 1.02, 0.175, ""),
    ("bolt_1", RIF, 1.195, 0.36, ""),
    ("pistol_mag_out_1", PIS, 0.09, 0.13, ""),
    ("pistol_mag_in_1", PIS, 0.555, 0.305, ""),
    ("pistol_bolt_1", PIS, 1.02, 0.40, ""),
    ("pump_1", PUMP, 2.16, 0.44, ""),
    ("pump_2", PUMP, 4.17, 0.51, ""),
    ("pump_3", PUMP, 5.14, 0.50, ""),
    ("shell_1", SHELL, 0.32, 0.40, ""),
]

def run(args):
    return subprocess.run(args, capture_output=True, text=True, errors="replace")

def measure(path):
    r = run(["ffmpeg", "-hide_banner", "-i", path, "-af", "ebur128=peak=true", "-f", "null", "-"])
    ms = [float(m) for m in re.findall(r"M:\s*(-?[\d.]+)", r.stderr)]
    pk = re.findall(r"Peak:\s*(-?[\d.]+|-inf)", r.stderr)
    return (max(ms) if ms else -70.0), float(pk[-1]) if pk and pk[-1] != "-inf" else -99.0

def strength(path):
    """Força máxima em janelas de 50 ms (dBFS): é o que o ouvido sente num som curto."""
    import numpy as np
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-f", "f32le", "-ac", "1", "-"], capture_output=True).stdout
    x = np.frombuffer(raw, dtype=np.float32)
    w = int(0.05 * 44100)
    best = max(float(np.sqrt(np.mean(x[i:i + w] ** 2))) for i in range(0, max(1, len(x) - w), w // 2))
    return 20 * np.log10(best + 1e-9), 20 * np.log10(float(np.abs(x).max()) + 1e-9)

def base_chain(ss, t, extra, fade_out):
    fo = max(0.0, t - fade_out)
    return (f"atrim=start={ss}:duration={t},asetpts=PTS-STARTPTS,aresample=44100,"
            f"pan=mono|c0=0.5*c0+0.5*c1,{extra}highpass=f=35:p=2,"
            f"afade=t=in:d=0.003,afade=t=out:st={fo:.3f}:d={fade_out}")

def render(src, chain, out, codec="pcm_f32le"):
    r = run(["ffmpeg", "-v", "error", "-y", "-i", src, "-af", chain, "-c:a", codec, out])
    if r.returncode != 0:
        print(r.stderr); raise SystemExit(1)

tmp = OUT + "_tmp.wav"
print("TIROS (alvo de volume, resultado, pico)")
for name, src, ss, t, target, extra in SHOT:
    render(src, base_chain(ss, t, extra, 0.2), tmp)
    m, _ = measure(tmp)
    gain = target - m
    final = f"volume={gain:.2f}dB,alimiter=limit=0.891:attack=1.5:release=40:level=0"
    render(tmp, final, OUT + name + ".wav", "pcm_s16le")
    m2, p2 = measure(OUT + name + ".wav")
    print(f"  {name:30s} alvo {target:6.1f}  ficou {m2:6.1f}  pico {p2:5.1f} dBFS")

print("ESCOPETAS (grave, compressor e bum; força de 50 ms, pico)")
bum = OUT + "_bum.wav"
r = run(["ffmpeg", "-v", "error", "-y", "-f", "lavfi", "-i", BUM, "-c:a", "pcm_f32le", bum])
for name, src, ss, t, bum_db in SHOTGUNS:
    render(src, base_chain(ss, t, SHOTGUN_BODY, 0.2), tmp)
    chain = (f"[0]{SHOTGUN_COMP}[a];[1]volume={bum_db}dB,adelay=6[b];"
             "[a][b]amix=inputs=2:normalize=0:duration=first,alimiter=limit=0.891:attack=0.5:release=15:level=0")
    r = run(["ffmpeg", "-v", "error", "-y", "-i", tmp, "-i", bum, "-filter_complex", chain, "-c:a", "pcm_s16le", OUT + name + ".wav"])
    if r.returncode:
        print(r.stderr); raise SystemExit(1)
    st, pk = strength(OUT + name + ".wav")
    print(f"  {name:30s} força {st:6.1f}  pico {pk:5.1f}")
os.remove(bum)

print("MECÂNICA (agudo metálico amaciado; força de 50 ms em %.0f dBFS)" % MECH_TARGET)
for name, src, ss, t, extra in MECH:
    render(src, base_chain(ss, t, extra, 0.05) + ",treble=g=-2:f=8000", tmp)
    st, pk = strength(tmp)
    gain = min(MECH_TARGET - st, -1.0 - pk)
    render(tmp, f"volume={gain:.2f}dB", OUT + name + ".wav", "pcm_s16le")
    st2, pk2 = strength(OUT + name + ".wav")
    print(f"  {name:30s} força {st2:6.1f}  pico {pk2:5.1f}")
os.remove(tmp)
