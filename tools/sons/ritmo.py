"""Monta os exemplos da pasta ritmo/: recargas no tempo do jogo e 1 s de rajada de cada fuzil.
Uso: python ritmo.py <pasta dos sons> <pasta com m4_1..4.wav (a M4 de hoje)>"""
import subprocess, random, sys, os
SONS, M4 = sys.argv[1], sys.argv[2]
os.makedirs(os.path.join(SONS, "ritmo"), exist_ok=True)

def mix(out, events, tail=0.4):
    """events: (arquivo sem .wav ou caminho completo, tempo em s, volume em dB, tom)"""
    args, parts = ["ffmpeg", "-v", "error", "-y"], []
    for i, (f, t, vol, pitch) in enumerate(events):
        path = f if f.endswith(".wav") else os.path.join(SONS, f + ".wav")
        args += ["-i", path]
        parts.append(f"[{i}]asetrate=44100*{pitch:.4f},aresample=44100,volume={vol}dB,adelay={int(t * 1000)}[a{i}]")
    n = len(events)
    chain = ";".join(parts) + ";" + "".join(f"[a{i}]" for i in range(n))
    chain += f"amix=inputs={n}:normalize=0:duration=longest,apad=pad_dur={tail},alimiter=limit=0.891:level=0"
    r = subprocess.run(args + ["-filter_complex", chain, os.path.join(SONS, "ritmo", out)], capture_output=True, text=True)
    print(r.stderr.strip() or "ok " + out)

random.seed(3)
# momentos do som dentro de cada passo (igual ao Reloader.SOUND_AT do plano)
AT = {"mag_out": 0.4, "mag_in": 0.8, "bolt": 0.4, "shell": 0.5, "pump": 0.3}
# M4 vazia: reload 1,9 s (mag_out 25%, pouch 35%, mag_in 25%) + ferrolho 0,4 s
mix("1_recarga_fuzil_vazio.wav", [("mag_out_1", 0.475 * AT["mag_out"], -4, 1),
    ("mag_in_1", 1.14 + 0.475 * AT["mag_in"], -4, 1), ("bolt_1", 1.615 + 0.4 * AT["bolt"], -4, 1)])
# pistola vazia: reload 1,1 s + ferrolho 0,3 s
mix("2_recarga_pistola_vazia.wav", [("pistol_mag_out_1", 0.275 * AT["mag_out"], -4, 1),
    ("pistol_mag_in_1", 0.66 + 0.275 * AT["mag_in"], -4, 1), ("pistol_bolt_1", 0.935 + 0.3 * AT["bolt"], -4, 1)])
# escopetas: o pente inteiro, como no jogo. Cada tiro solta os 8 bagos juntos (1 som).
# Na de bomba, a bomba toca 0,08 s depois de cada tiro, menos no tiro que esvazia o pente.
# A recarga vazia põe um cartucho por vez e termina com a bomba.
def escopeta(out, shots, files, rate, pump_after_shot, shell_time, pump_time):
    ev, t = [], 0.0
    for i in range(shots):
        t = i * rate
        ev.append((random.choice(files), t, 0, 1 + random.uniform(-0.08, 0.08)))
        if pump_after_shot and i < shots - 1:
            ev.append((random.choice(["pump_1", "pump_2", "pump_3"]), t + 0.08, -4, 1))
    t0 = t + rate
    for k in range(shots):
        ev.append(("shell_1", t0 + k * shell_time + shell_time * AT["shell"], -4, 1 + random.uniform(-0.08, 0.08)))
    ev.append(("pump_3", t0 + shots * shell_time + pump_time * AT["pump"], -4, 1))
    mix(out, ev)

escopeta("3_escopeta_pente_inteiro.wav", 6, ["shotgun_1", "shotgun_2", "shotgun_3"], 0.55, True, 0.45, 0.4)
escopeta("8_escopeta_de_combate_pente_inteiro.wav", 8, ["shotgun_combat_1", "shotgun_combat_2", "shotgun_combat_3"], 0.42, False, 0.38, 0.35)
# 1 s de rajada, como no jogo (tom variando 8%, volume -3 dB)
m4 = [os.path.join(M4, f"m4_{i}.wav") for i in range(1, 5)]
for name, rate, files in (("4_rajada_ak.wav", 0.105, ["ak_1", "ak_2", "ak_3"]),
                          ("5_rajada_bullpup.wav", 0.083, ["bullpup_1", "bullpup_2"]),
                          ("6_rajada_bullpup_grande.wav", 0.083, ["bullpup_big_1", "bullpup_big_2"]),
                          ("7_rajada_m4_de_hoje.wav", 0.09, m4)):
    mix(name, [(random.choice(files), i * rate, -3, 1 + random.uniform(-0.08, 0.08)) for i in range(int(1.0 / rate))], tail=0.6)
