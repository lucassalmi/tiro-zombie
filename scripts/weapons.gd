class_name Weapons
extends RefCounted
## Tabela das 7 armas (pistola + 6 principais). Todo número e modelo de arma vive só aqui.

## As principais, na ordem da loja ("rifle" é a M4). A pistola fica sempre com o soldado.
const PRIMARIES: Array[String] = ["rifle", "shotgun", "ak", "bullpup", "shotgun_combat", "bullpup_big"]
const SHOTGUN_BACK_TIME := 0.1 # a mão volta para a bomba no fim da recarga
const DARKEN := 0.26 # o quanto da cor do modelo sobra no metal e no plástico
const WOOD_COLORS := {"Wood": Color(0.29, 0.145, 0.058), "DarkWood": Color(0.20, 0.095, 0.04)} # marrom de madeira, por material

## mag/dmg/pellets/rate/spread (graus)/recoil/shake/knock: o tiro. length (m), muzzle_y, fix_rot, fix_pos,
## offset, hands, grip_tilt (inclinação do cabo) e stock (tem coronha para o ombro): o modelo na mão. reload/bolt_time: pente; shell_time/pump_time: cartucho a cartucho.
## pose_offsets/pose_rot: ajuste da arma numa pose ("sprint" = rente ao peito). sprint_pole: para onde o cotovelo
## direito aponta no Shift. sprint_via: desvio no meio da troca mirar <-> Shift (pos, rot, pole);
## sprint_out: s que a volta leva. walk_offset: afasta a arma no ombro ao andar mirando.
## casing/eject: o calibre do estojo vazio e a janela de ejeção (medida no modelo, no espaço da arma na mão).
## price/shop_phase: preço e a fase antes da qual a loja começa a vender. upgrades (só a pistola): melhorias de dano, em ordem.
const TABLE: Dictionary = {
	"pistol": {
		"upgrades": [{"dmg": 38.0, "price": 800, "shop_phase": 2}, {"dmg": 42.0, "price": 1500, "shop_phase": 7}],
		"name": "PISTOLA", "kind": "pistol", "hold": "pistol", "model": "res://assets/models/guns/pistol.fbx",
		"mag": 12, "dmg": 34.0, "pellets": 1, "rate": 0.15, "auto": false, "spread": 1.2, "pellet_spread": 0.0,
		"recoil": 0.55, "shake": 0.16, "knock": 1.6, "tracer": "pistol", "sound": "pistol", "volume": 0.0,
		"max_reserve": -1, "start_reserve": -1, "drop": 0, "pump_after_shot": false, "snd_prefix": "pistol_",
		"casing": "9mm", "eject": Vector3(0.018, 0.105, -0.1),
		"reload": 1.1, "bolt_time": 0.3,
		"length": 0.3, "muzzle_y": 0.58, "fix_rot": Vector3.ZERO, "fix_pos": Vector3.ZERO, "pose_offsets": {"throw": Vector3(0.0, 0.0, 0.0), "sprint": Vector3(-0.07, -0.015, 0.123)}, "pose_rot": {"sprint": Vector3(-15.0, -2.0, 5.0)}, "sprint_out": 0.09, "offset": Vector3(0.05, -0.025, -0.025), "grip_tilt": 12.0, "stock": false, "hands": {"right": Vector3(-0.003, 0.001, -0.002), "trigger": Vector3(0.0, 0.035, -0.063), "left": Vector3(-0.008, -0.011, 0.0), "mag": Vector3(0.0, -0.06, 0.01), "bolt": Vector3(0.0, 0.1, 0.03)},
	},
	"rifle": {
		"name": "M4", "price": 0, "shop_phase": 1, "kind": "rifle", "hold": "rifle", "model": "res://assets/models/guns/rifle.fbx",
		"mag": 30, "dmg": 26.0, "pellets": 1, "rate": 0.09, "auto": true, "spread": 2.6, "pellet_spread": 0.0,
		"recoil": 0.32, "shake": 0.12, "knock": 1.6, "tracer": "rifle", "sound": "rifle", "volume": -3.0,
		"max_reserve": 300, "start_reserve": 180, "drop": 30, "pump_after_shot": false, "snd_prefix": "",
		"casing": "556", "eject": Vector3(0.028, 0.118, -0.168),
		"reload": 1.9, "bolt_time": 0.4,
		"length": 1.0, "muzzle_y": 0.64, "fix_rot": Vector3.ZERO, "fix_pos": Vector3.ZERO, "pose_offsets": {"aim": Vector3(0.045, 0.015, -0.065), "slide": Vector3(0.0650, -0.0500, -0.0350), "reload": Vector3(0.0600, 0.0200, -0.0650), "sprint": Vector3(0.123, -0.095, 0.017), "throw": Vector3(-0.0200, -0.0375, -0.0250)}, "pose_rot": {"sprint": Vector3(26.0, 30.0, 53.0), "reload": Vector3(-8.0, 0.0, 0.0), "throw": Vector3(8.0, -4.0, -12.0), "slide": Vector3(16.0, 0.0, 8.0)}, "sprint_pole": Vector3(0.95, -0.7, 0.26), "sprint_out": 0.130, "sprint_via": {"pos": Vector3(0.072, 0.011, -0.060), "rot": Vector3(33.912, -4.043, 11.229), "pole": Vector3(0.179, 0.800, 0.147), "settle": Vector3(0.045, -0.005, -0.032)}, "offset": Vector3(0.042, -0.004, 0.038), "grip_tilt": 21.0, "stock": true, "hands": {"right": Vector3(-0.004, 0.021, -0.012), "trigger": Vector3(0.0, 0.05, -0.072), "left": Vector3(0.015, 0.09, -0.3), "mag": Vector3(0.0, 0.03, -0.17), "bolt": Vector3(0.0, 0.14, -0.02)},
	},
	"ak": {
		"name": "AK-47", "price": 2000, "shop_phase": 3, "kind": "rifle", "hold": "rifle", "model": "res://assets/models/guns/ak.fbx",
		"mag": 30, "dmg": 34.0, "pellets": 1, "rate": 0.105, "auto": true, "spread": 3.0, "pellet_spread": 0.0,
		"recoil": 0.42, "shake": 0.14, "knock": 1.8, "tracer": "rifle_762", "sound": "ak", "volume": -3.0,
		"max_reserve": 300, "start_reserve": 300, "drop": 30, "pump_after_shot": false, "snd_prefix": "",
		"casing": "762", "eject": Vector3(0.028, 0.112, -0.137),
		"reload": 2.1, "bolt_time": 0.45,
		"length": 0.92, "muzzle_y": 0.583, "fix_rot": Vector3.ZERO, "fix_pos": Vector3(-0.077, 0.0, 0.0), "pose_offsets": {"aim": Vector3(0.0115, 0.0388, -0.0335), "slide": Vector3(0.0440, 0.0400, -0.0100), "reload": Vector3(0.0400, 0.0200, -0.0200), "sprint": Vector3(0.01, -0.1, 0.063), "throw": Vector3(0.0000, 0.0000, 0.0000)}, "pose_rot": {"sprint": Vector3(19.4, 47.0, 58.0), "aim": Vector3(3.0, 0.0, 0.0), "slide": Vector3(-9.0, 0.0, 6.0), "throw": Vector3(0.0, 0.0, -12.0)}, "sprint_pole": Vector3(0.73, -0.54, 0.21), "sprint_out": 0.084, "sprint_via": {"pos": Vector3(0.071, -0.067, 0.095), "rot": Vector3(-29.011, -12.030, -37.763), "pole": Vector3(0.596, 0.467, -0.548), "settle": Vector3(0.006, -0.013, 0.013)}, "offset": Vector3(0.06, -0.016, -0.013), "grip_tilt": 20.0, "stock": true, "hands": {"right": Vector3(-0.001, 0.014, 0.001), "trigger": Vector3(0.0, 0.044, -0.054), "left": Vector3(0.016, 0.076, -0.3), "mag": Vector3(0.0, 0.026, -0.149), "bolt": Vector3(0.0, 0.105, -0.088)},
	},
	"bullpup": {
		"name": "BULLPUP", "price": 3000, "shop_phase": 4, "kind": "rifle", "hold": "rifle", "mag_grip": "mag_rear", "model": "res://assets/models/guns/bullpup.fbx",
		"mag": 40, "dmg": 30.0, "pellets": 1, "rate": 0.083, "auto": true, "spread": 2.0, "pellet_spread": 0.0,
		"recoil": 0.3, "shake": 0.12, "knock": 1.6, "tracer": "rifle_762", "sound": "bullpup", "volume": -3.0,
		"max_reserve": 320, "start_reserve": 320, "drop": 30, "pump_after_shot": false, "snd_prefix": "",
		"casing": "556", "eject": Vector3(0.03, 0.136, 0.152),
		"reload": 2.2, "bolt_time": 0.4,
		"length": 0.83, "muzzle_y": 0.776, "fix_rot": Vector3.ZERO, "fix_pos": Vector3.ZERO, "reload_pose": {"shoulder": false, "pos": Vector3(0.135, -0.004, -0.435), "rot": Vector3(36.1, -7.8, -21.6)}, "pose_offsets": {"aim": Vector3(0.0538, -0.0054, -0.0437), "slide": Vector3(0.1050, -0.0100, -0.0400), "sprint": Vector3(0.096, -0.109, 0.007), "throw": Vector3(-0.025, -0.075, -0.05)}, "pose_rot": {"sprint": Vector3(12.7, 29.6, 47.2), "throw": Vector3(16.0, -8.0, -8.0), "aim": Vector3(0.0, 0.0, 6.0)}, "sprint_pole": Vector3(1.07, -0.35, 0.15), "sprint_out": 0.109, "walk_offset": Vector3(0.012, 0.0, -0.01), "sprint_via": {"pos": Vector3(0.046, 0.082, -0.060), "rot": Vector3(4.688, 0.276, 30.113), "pole": Vector3(-0.514, 0.742, 0.800), "settle": Vector3(0.024, -0.047, -0.044)}, "offset": Vector3(0.039, 0.018, 0.023), "grip_tilt": 19.0, "stock": true, "hands": {"right": Vector3(-0.001, 0.014, 0.015), "trigger": Vector3(0.0, 0.045, -0.069), "left": Vector3(0.014, 0.104, -0.235), "mag": Vector3(0.0, 0.03, 0.18), "bolt": Vector3(0.0, 0.13, -0.2)},
	},
	"bullpup_big": {
		"name": "BULLPUP GRANDE", "price": 4500, "shop_phase": 6, "kind": "rifle", "hold": "rifle", "mag_grip": "mag_rear_big", "model": "res://assets/models/guns/bullpup_big.fbx",
		"mag": 60, "dmg": 35.0, "pellets": 1, "rate": 0.083, "auto": true, "spread": 2.2, "pellet_spread": 0.0,
		"recoil": 0.36, "shake": 0.13, "knock": 1.8, "tracer": "rifle_big", "sound": "bullpup_big", "volume": -3.0,
		"max_reserve": 360, "start_reserve": 360, "drop": 30, "pump_after_shot": false, "snd_prefix": "",
		"casing": "556", "eject": Vector3(0.03, 0.119, 0.152),
		"reload": 2.5, "bolt_time": 0.45,
		"length": 0.85, "muzzle_y": 0.817, "fix_rot": Vector3.ZERO, "fix_pos": Vector3(-0.05, 0.0, 0.0), "reload_pose": {"shoulder": false, "pos": Vector3(0.135, -0.072, -0.364), "rot": Vector3(42.7, 21.5, 17.0)}, "pose_offsets": {"aim": Vector3(0.0580, 0.0500, -0.0575), "slide": Vector3(0.0800, 0.0400, 0.0200), "sprint": Vector3(0.1145, -0.048, -0.025), "throw": Vector3(0.0500, -0.0880, -0.0250)}, "pose_rot": {"sprint": Vector3(29.9, 21.9, 49.8), "throw": Vector3(8.0, -8.0, -38.0), "aim": Vector3(-3.0, 0.0, 0.0)}, "sprint_pole": Vector3(0.67, -0.47, 0.37), "sprint_out": 0.080, "sprint_via": {"pos": Vector3(0.023, -0.139, 0.011), "rot": Vector3(21.106, 2.941, 7.167), "pole": Vector3(0.696, 0.692, 0.800), "settle": Vector3(0.015, -0.015, 0.018)}, "offset": Vector3(0.0315, -0.006, 0.06), "grip_tilt": 25.0, "stock": true, "support_grip": "foregrip", "hands": {"right": Vector3(-0.001, 0.018, 0.022), "trigger": Vector3(0.0, 0.046, -0.056), "left": Vector3(0.015, 0.04, -0.305), "mag": Vector3(0.0, 0.042, 0.151), "bolt": Vector3(0.0, 0.118, -0.168)},
	},
	"shotgun": {
		"name": "ESCOPETA", "price": 1000, "shop_phase": 2, "kind": "shotgun", "hold": "rifle", "model": "res://assets/models/guns/shotgun.fbx",
		"mag": 6, "dmg": 22.0, "pellets": 8, "rate": 0.55, "auto": false, "spread": 1.5, "pellet_spread": 4.0,
		"recoil": 0.8, "shake": 0.22, "knock": 3.0, "tracer": "pellet", "sound": "shotgun", "volume": 0.0,
		"max_reserve": 48, "start_reserve": 48, "drop": 8, "pump_after_shot": true, "snd_prefix": "",
		"casing": "12", "eject": Vector3(0.028, 0.002, -0.13),
		"shell_time": 0.45, "pump_time": 0.4, "falloff_start": 10.0, "falloff_end": 20.0, "falloff_min": 0.6,
		"length": 0.82, "muzzle_y": 0.08, "fix_rot": Vector3.ZERO, "fix_pos": Vector3(-0.15, -0.18, 0.0), "pose_offsets": {"aim": Vector3(0.025, 0.02, -0.02), "slide": Vector3(0.045, 0.02, 0.0), "reload": Vector3(0.0450, -0.0200, -0.0200), "sprint": Vector3(0.027, -0.0285, 0.133), "throw": Vector3(-0.025, 0.0, 0.0)}, "pose_rot": {"throw": Vector3(0.0, 0.0, 0.0), "sprint": Vector3(21.5, 41.0, 25.0)}, "sprint_pole": Vector3(0.96, -0.49, 0.15), "sprint_out": 0.086, "sprint_via": {"pos": Vector3(0.066, -0.039, 0.006), "rot": Vector3(-19.371, -21.551, 7.329), "pole": Vector3(-0.285, 0.424, 0.045), "settle": Vector3(0.015, -0.002, -0.011)}, "offset": Vector3(0.068, -0.0005, 0.011), "grip_tilt": 18.0, "stock": true, "hands": {"right": Vector3(-0.002, -0.075, -0.005), "trigger": Vector3(0.0, -0.051, -0.051), "left": Vector3(0.016, -0.031, -0.29), "port": Vector3(0.0, -0.016, -0.098)},
	},
	"shotgun_combat": {
		"name": "ESCOPETA DE COMBATE", "price": 3000, "shop_phase": 5, "kind": "shotgun", "hold": "rifle", "model": "res://assets/models/guns/shotgun_combat.fbx",
		"mag": 8, "dmg": 22.0, "pellets": 8, "rate": 0.42, "auto": false, "spread": 1.5, "pellet_spread": 4.5,
		"recoil": 0.7, "shake": 0.2, "knock": 2.4, "tracer": "pellet", "sound": "shotgun_combat", "volume": 0.0,
		"max_reserve": 64, "start_reserve": 64, "drop": 10, "pump_after_shot": false, "snd_prefix": "",
		"casing": "12", "eject": Vector3(0.028, 0.027, -0.214),
		"shell_time": 0.38, "pump_time": 0.35, "falloff_start": 10.0, "falloff_end": 20.0, "falloff_min": 0.6,
		"length": 0.66, "muzzle_y": 0.26, "fix_rot": Vector3.ZERO, "fix_pos": Vector3(0.02, -0.155, 0.0), "pose_offsets": {"aim": Vector3(0.1050, 0.1080, -0.0250), "slide": Vector3(0.0450, 0.1000, -0.0750), "sprint": Vector3(0.0515, -0.09, -0.015), "reload": Vector3(0.0200, 0.0000, 0.0000)}, "pose_rot": {"slide": Vector3(8.0, 0.0, 8.0), "aim": Vector3(3.0, 5.0, 3.0), "sprint": Vector3(18.0, 35.0, -4.0)}, "sprint_out": 0.049, "sprint_via": {"pos": Vector3(-0.002, 0.007, 0.000), "rot": Vector3(-10.791, -9.300, 14.485), "pole": Vector3(0.332, -0.457, -0.426)}, "offset": Vector3(0.0185, 0.073, 0.15), "grip_tilt": 25.0, "stock": false, "hands": {"right": Vector3(-0.004, -0.038, -0.042), "trigger": Vector3(0.0, -0.027, -0.106), "left": Vector3(0.017, 0.017, -0.445), "port": Vector3(0.0, 0.0, -0.153)},
	},
}

## Escurece o metal e o plástico da arma e dá cor de madeira aos materiais "Wood" e "DarkWood".
static func darken(model: Node) -> void:
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for i in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(i) as BaseMaterial3D
			if mat == null:
				continue
			var painted := mat.duplicate() as BaseMaterial3D
			var c := mat.albedo_color
			painted.albedo_color = WOOD_COLORS.get(mat.resource_name, Color(c.r * DARKEN, c.g * DARKEN, c.b * DARKEN, c.a))
			m.set_surface_override_material(i, painted)

static func is_primary(id: String) -> bool:
	return PRIMARIES.has(id)

static func pistol_max_level() -> int:
	return TABLE["pistol"]["upgrades"].size()

## Dano de cada tiro (ou de cada bago). O nível só vale para a pistola.
static func damage(id: String, pistol_level := 0) -> float:
	var level := clampi(pistol_level, 0, pistol_max_level())
	if id != "pistol" or level == 0:
		return TABLE[id]["dmg"]
	return TABLE["pistol"]["upgrades"][level - 1]["dmg"]

## Todo o dano da principal cheia: (pente + reserva máxima) × dano × bagos. A pistola não conta (reserva sem fim).
static func full_damage(id: String) -> float:
	var w: Dictionary = TABLE[id]
	return (w["mag"] + w["max_reserve"]) * w["dmg"] * w["pellets"]

## A FORÇA da loja: dano por segundo, arredondado.
static func power(id: String, pistol_level := 0) -> int:
	var w: Dictionary = TABLE[id]
	return roundi(damage(id, pistol_level) * w["pellets"] / w["rate"])

## A barra cheia da FORÇA.
static func max_power() -> int:
	var best := power("pistol", pistol_max_level())
	for id in PRIMARIES:
		best = maxi(best, power(id))
	return best

## A barra cheia do PENTE.
static func max_mag() -> int:
	var best := 0
	for id in TABLE:
		best = maxi(best, TABLE[id]["mag"])
	return best

## Parte do dano que sobra à distância dist: 1,0 nas armas sem queda.
static func falloff(w: Dictionary, dist: float) -> float:
	if not w.has("falloff_start"):
		return 1.0
	var k := clampf(inverse_lerp(w["falloff_start"], w["falloff_end"], dist), 0.0, 1.0)
	return lerpf(1.0, w["falloff_min"], k)

## Aviso da caixa de munição; amount 0 = a reserva já estava cheia.
static func drop_text(id: String, amount: int) -> String:
	if amount <= 0:
		return "MUNIÇÃO CHEIA"
	var w: Dictionary = TABLE[id]
	var unit := "CARTUCHOS" if w["kind"] == "shotgun" else "MUNIÇÃO"
	return "+%d %s %s" % [amount, unit, w["name"]]

static func next_primary(id: String) -> String:
	return PRIMARIES[(PRIMARIES.find(id) + 1) % PRIMARIES.size()]
