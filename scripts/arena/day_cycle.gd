class_name DayCycle
extends RefCounted
## As 7 horas do dia, uma por fase: do fim de tarde (fase 1) à noite fechada (6) e ao amanhecer (7).
## Só esta tabela guarda as cores da luz e a chuva. A linha 4 é a noite que o jogo sempre teve.

const DEFAULT_PHASE := 4 # a hora que a arena tem até alguém pedir outra

## "lamps": 0 = luzes e postes apagados. "wall_tint": a cor que multiplica o concreto do muro (de dia, mais fria, para a luz quente não o deixar com cor de barro). "flashlight": a lanterna do soldado (só à noite). "rain": a força da chuva, de 0 a 1.
const HOURS: Array[Dictionary] = [
	{ # 1: fim de tarde
		"sky": Color(0.55, 0.45, 0.35), "ambient": Color(0.75, 0.68, 0.60), "ambient_energy": 0.70,
		"sun_color": Color(1.0, 0.78, 0.55), "sun_energy": 1.3, "sun_rot": Vector3(-24, 60, 0),
		"fog": Color(0.50, 0.42, 0.35), "fog_density": 0.006, "lamps": 0.0, "wall_tint": Color(0.82, 0.95, 1.12), "flashlight": false, "rain": 0.0,
	},
	{ # 2: pôr do sol
		"sky": Color(0.45, 0.25, 0.20), "ambient": Color(0.74, 0.58, 0.54), "ambient_energy": 0.85,
		"sun_color": Color(1.0, 0.55, 0.35), "sun_energy": 1.6, "sun_rot": Vector3(-18, 70, 0),
		"fog": Color(0.35, 0.20, 0.18), "fog_density": 0.007, "lamps": 0.0, "wall_tint": Color(0.7, 0.98, 1.27), "flashlight": false, "rain": 0.0,
	},
	{ # 3: anoitecendo
		"sky": Color(0.14, 0.12, 0.19), "ambient": Color(0.60, 0.54, 0.70), "ambient_energy": 0.72,
		"sun_color": Color(0.80, 0.62, 0.80), "sun_energy": 0.7, "sun_rot": Vector3(-40, -20, 0),
		"fog": Color(0.15, 0.12, 0.18), "fog_density": 0.008, "lamps": 1.0, "wall_tint": Color(0.74, 0.76, 0.83), "flashlight": true, "rain": 0.5,
	},
	{ # 4: noite (a de sempre)
		"sky": Color(0.02, 0.025, 0.035), "ambient": Color(0.38, 0.44, 0.58), "ambient_energy": 0.46,
		"sun_color": Color(0.62, 0.72, 0.95), "sun_energy": 0.5, "sun_rot": Vector3(-58, -35, 0),
		"fog": Color(0.045, 0.060, 0.085), "fog_density": 0.008, "lamps": 1.0, "wall_tint": Color(0.68, 0.71, 0.82), "flashlight": true, "rain": 0.5,
	},
	{ # 5: noite alta
		"sky": Color(0.02, 0.025, 0.035), "ambient": Color(0.38, 0.44, 0.58), "ambient_energy": 0.42,
		"sun_color": Color(0.62, 0.72, 0.95), "sun_energy": 0.42, "sun_rot": Vector3(-58, -35, 0),
		"fog": Color(0.045, 0.060, 0.085), "fog_density": 0.009, "lamps": 1.0, "wall_tint": Color(0.68, 0.71, 0.82), "flashlight": true, "rain": 0.5,
	},
	{ # 6: noite fechada
		"sky": Color(0.012, 0.015, 0.022), "ambient": Color(0.38, 0.44, 0.58), "ambient_energy": 0.36,
		"sun_color": Color(0.62, 0.72, 0.95), "sun_energy": 0.30, "sun_rot": Vector3(-58, -35, 0),
		"fog": Color(0.03, 0.04, 0.06), "fog_density": 0.011, "lamps": 1.0, "wall_tint": Color(0.68, 0.71, 0.82), "flashlight": true, "rain": 0.8,
	},
	{ # 7: amanhecer
		"sky": Color(0.40, 0.42, 0.50), "ambient": Color(0.62, 0.62, 0.70), "ambient_energy": 0.60,
		"sun_color": Color(1.0, 0.82, 0.70), "sun_energy": 0.9, "sun_rot": Vector3(-15, -110, 0),
		"fog": Color(0.45, 0.45, 0.52), "fog_density": 0.009, "lamps": 1.0, "wall_tint": Color(0.9, 0.96, 1.05), "flashlight": false, "rain": 1.0,
	},
]

static func hour(phase: int) -> Dictionary:
	return HOURS[clampi(phase, 1, HOURS.size()) - 1]

## Mistura duas horas: t = 0 é "a", t = 1 é "b".
static func blend(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var out := {}
	for key in a:
		if a[key] is bool: # liga ou desliga não se mistura: troca no meio
			out[key] = b[key] if t >= 0.5 else a[key]
		else:
			out[key] = lerp(a[key], b[key], t)
	return out
