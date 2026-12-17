class_name Weapons
extends RefCounted
## Tabela das 7 armas (pistola + 6 principais). Todo número e modelo de arma vive só aqui.

## As principais, na ordem da loja ("rifle" é a M4). A pistola fica sempre com o soldado.
const PRIMARIES: Array[String] = ["rifle", "shotgun", "ak", "bullpup", "shotgun_combat", "bullpup_big"]
const SHOTGUN_BACK_TIME := 0.1 # a mão volta para a bomba no fim da recarga

## mag/dmg/pellets/rate/spread (graus)/recoil/shake/knock: o tiro. length (m), muzzle_y, fix_rot, fix_pos,
## offset e hands: o modelo na mão. reload/bolt_time: pente; shell_time/pump_time: cartucho a cartucho.
const TABLE: Dictionary = {
	"pistol": {
		"name": "PISTOLA", "kind": "pistol", "hold": "pistol", "model": "res://assets/models/guns/pistol.fbx",
		"mag": 12, "dmg": 34.0, "pellets": 1, "rate": 0.15, "auto": false, "spread": 1.2, "pellet_spread": 0.0,
		"recoil": 0.55, "shake": 0.16, "knock": 1.6, "tracer": "pistol", "sound": "pistol", "volume": 0.0,
		"max_reserve": -1, "start_reserve": -1, "drop": 0, "pump_after_shot": false, "snd_prefix": "pistol_",
		"reload": 1.1, "bolt_time": 0.3,
		"length": 0.3, "muzzle_y": 0.58, "fix_rot": Vector3.ZERO, "fix_pos": Vector3.ZERO, "offset": Vector3.ZERO, "hands": {"left": Vector3(-0.05, -0.06, 0.05), "mag": Vector3(0.0, -0.06, 0.01), "bolt": Vector3(0.0, 0.1, 0.03)},
	},
	"rifle": {
		"name": "M4", "kind": "rifle", "hold": "rifle", "model": "res://assets/models/guns/rifle.fbx",
		"mag": 30, "dmg": 26.0, "pellets": 1, "rate": 0.09, "auto": true, "spread": 2.6, "pellet_spread": 0.0,
		"recoil": 0.32, "shake": 0.12, "knock": 1.6, "tracer": "rifle", "sound": "rifle", "volume": -3.0,
		"max_reserve": 300, "start_reserve": 180, "drop": 30, "pump_after_shot": false, "snd_prefix": "",
		"reload": 1.9, "bolt_time": 0.4,
		"length": 1.0, "muzzle_y": 0.64, "fix_rot": Vector3.ZERO, "fix_pos": Vector3.ZERO, "offset": Vector3.ZERO, "hands": {"left": Vector3(-0.02, -0.05, -0.335165), "mag": Vector3(0.0, 0.03, -0.17), "bolt": Vector3(0.0, 0.14, -0.02)},
	},
	"ak": {
		"name": "AK-47", "kind": "rifle", "hold": "rifle", "model": "res://assets/models/guns/ak.fbx",
		"mag": 30, "dmg": 34.0, "pellets": 1, "rate": 0.105, "auto": true, "spread": 3.0, "pellet_spread": 0.0,
		"recoil": 0.42, "shake": 0.14, "knock": 1.8, "tracer": "rifle", "sound": "ak", "volume": -3.0,
		"max_reserve": 300, "start_reserve": 300, "drop": 30, "pump_after_shot": false, "snd_prefix": "",
		"reload": 2.1, "bolt_time": 0.45,
		"length": 1.05, "muzzle_y": 0.583, "fix_rot": Vector3.ZERO, "fix_pos": Vector3(-0.077, 0.0, 0.0), "offset": Vector3(0.0, 0.0, -0.02), "hands": {"left": Vector3(-0.02, -0.05, -0.3), "mag": Vector3(0.0, 0.03, -0.17), "bolt": Vector3(0.0, 0.12, -0.1)},
	},
	"bullpup": {
		"name": "BULLPUP", "kind": "rifle", "hold": "rifle", "model": "res://assets/models/guns/bullpup.fbx",
		"mag": 40, "dmg": 30.0, "pellets": 1, "rate": 0.083, "auto": true, "spread": 2.0, "pellet_spread": 0.0,
		"recoil": 0.3, "shake": 0.12, "knock": 1.6, "tracer": "rifle", "sound": "bullpup", "volume": -3.0,
		"max_reserve": 320, "start_reserve": 320, "drop": 30, "pump_after_shot": false, "snd_prefix": "",
		"reload": 2.2, "bolt_time": 0.4,
		"length": 0.83, "muzzle_y": 0.776, "fix_rot": Vector3.ZERO, "fix_pos": Vector3.ZERO, "offset": Vector3(0.0, 0.0, -0.01), "hands": {"left": Vector3(-0.02, -0.04, -0.27), "mag": Vector3(0.0, 0.03, 0.18), "bolt": Vector3(0.0, 0.13, -0.2)},
	},
	"bullpup_big": {
		"name": "BULLPUP GRANDE", "kind": "rifle", "hold": "rifle", "model": "res://assets/models/guns/bullpup_big.fbx",
		"mag": 60, "dmg": 35.0, "pellets": 1, "rate": 0.083, "auto": true, "spread": 2.2, "pellet_spread": 0.0,
		"recoil": 0.36, "shake": 0.13, "knock": 1.8, "tracer": "rifle", "sound": "bullpup_big", "volume": -3.0,
		"max_reserve": 360, "start_reserve": 360, "drop": 30, "pump_after_shot": false, "snd_prefix": "",
		"reload": 2.5, "bolt_time": 0.45,
		"length": 1.01, "muzzle_y": 0.817, "fix_rot": Vector3.ZERO, "fix_pos": Vector3(-0.05, 0.0, 0.0), "offset": Vector3(-0.08, 0.0, -0.14), "hands": {"left": Vector3(-0.02, -0.03, -0.24), "mag": Vector3(0.0, 0.05, 0.18), "bolt": Vector3(0.0, 0.14, -0.2)},
	},
	"shotgun": {
		"name": "ESCOPETA", "kind": "shotgun", "hold": "rifle", "model": "res://assets/models/guns/shotgun.fbx",
		"mag": 6, "dmg": 22.0, "pellets": 8, "rate": 0.55, "auto": false, "spread": 1.5, "pellet_spread": 4.0,
		"recoil": 0.8, "shake": 0.22, "knock": 3.0, "tracer": "pellet", "sound": "shotgun", "volume": 0.0,
		"max_reserve": 48, "start_reserve": 48, "drop": 8, "pump_after_shot": true, "snd_prefix": "",
		"shell_time": 0.45, "pump_time": 0.4, "falloff_start": 10.0, "falloff_end": 20.0, "falloff_min": 0.6,
		"length": 1.01, "muzzle_y": 0.08, "fix_rot": Vector3.ZERO, "fix_pos": Vector3(-0.15, -0.18, 0.0), "offset": Vector3.ZERO, "hands": {"left": Vector3(-0.02, -0.08, -0.32), "port": Vector3(0.0, -0.02, -0.12)},
	},
	"shotgun_combat": {
		"name": "ESCOPETA DE COMBATE", "kind": "shotgun", "hold": "rifle", "model": "res://assets/models/guns/shotgun_combat.fbx",
		"mag": 8, "dmg": 22.0, "pellets": 8, "rate": 0.42, "auto": false, "spread": 1.5, "pellet_spread": 4.5,
		"recoil": 0.7, "shake": 0.2, "knock": 2.4, "tracer": "pellet", "sound": "shotgun_combat", "volume": 0.0,
		"max_reserve": 64, "start_reserve": 64, "drop": 10, "pump_after_shot": false, "snd_prefix": "",
		"shell_time": 0.38, "pump_time": 0.35, "falloff_start": 10.0, "falloff_end": 20.0, "falloff_min": 0.6,
		"length": 0.86, "muzzle_y": 0.26, "fix_rot": Vector3.ZERO, "fix_pos": Vector3(0.02, -0.155, 0.0), "offset": Vector3(-0.04, -0.04, 0.17), "hands": {"left": Vector3(-0.02, -0.07, -0.51), "port": Vector3(0.0, 0.0, -0.2)},
	},
}

static func is_primary(id: String) -> bool:
	return PRIMARIES.has(id)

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
