class_name Pickup
extends Node3D
## Item no chão (munição, granada, vida, caixa de munição). Pega encostando.

## Um tipo por linha: cor da luz, o que dá e a frase que aparece ao pegar.
const KINDS := {
	"municao_rifle": {"cor": Color(1.0, 0.85, 0.3), "rotulo": "MUNIÇÃO M4", "arma": "rifle", "qtd": 60},
	"municao_shotgun": {"cor": Color(1.0, 0.45, 0.2), "rotulo": "CARTUCHOS 12", "arma": "shotgun", "qtd": 12},
	"municao_sniper": {"cor": Color(0.55, 0.8, 1.0), "rotulo": "BALAS DE SNIPER", "arma": "sniper", "qtd": 10},
	"caixa_municao": {"cor": Color(0.6, 0.9, 1.0), "rotulo": "CAIXA DE MUNIÇÃO", "arma": "", "qtd": 0},
	"granada": {"cor": Color(0.4, 1.0, 0.4), "rotulo": "GRANADA", "arma": "", "qtd": 1},
	"vida": {"cor": Color(1.0, 0.3, 0.35), "rotulo": "KIT MÉDICO", "arma": "", "qtd": 35},
}
const MAX_GRENADES := 6
const LIFETIME := 32.0
const PICK_RANGE := 1.4

var kind := "municao_rifle"
var main: Node
var player: Player
var _t := 0.0
var _vis: Node3D

func _ready() -> void:
	_vis = Node3D.new()
	add_child(_vis)
	match kind:
		"granada":
			_build_grenade()
		"vida":
			_build_box(Color(0.82, 0.82, 0.84), Color(0.85, 0.15, 0.2), Vector3(0.4, 0.28, 0.3))
		"caixa_municao":
			_build_box(Color(0.22, 0.26, 0.15), Color(0.95, 0.8, 0.2), Vector3(0.75, 0.42, 0.44))
		"municao_shotgun":
			_build_box(Color(0.45, 0.14, 0.10), Color(0.75, 0.68, 0.3), Vector3(0.42, 0.26, 0.26))
		"municao_sniper":
			_build_box(Color(0.16, 0.22, 0.34), Color(0.55, 0.8, 1.0), Vector3(0.46, 0.22, 0.22))
		_:
			_build_box(Color(0.28, 0.33, 0.18), Color(0.9, 0.7, 0.15), Vector3(0.5, 0.3, 0.3))
	var l := OmniLight3D.new()
	l.light_color = KINDS[kind]["cor"]
	l.light_energy = 1.2
	l.omni_range = 2.4
	l.position.y = 0.6
	add_child(l)

func _build_grenade() -> void:
	var g: Node3D = load("res://assets/models/grenade.glb").instantiate()
	var box := SoldierRig._local_aabb(g)
	var s: float = 0.35 / max(box.size.x, box.size.y)
	g.scale = Vector3.ONE * s
	g.position = -box.get_center() * s
	_vis.add_child(g)

## Caixote com uma faixa por cima (a faixa marca o tipo).
func _build_box(body: Color, stripe: Color, size: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = body
	mi.material_override = m
	_vis.add_child(mi)
	var st := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(size.x + 0.02, size.y * 0.2, size.z + 0.02)
	st.mesh = sm
	var m2 := StandardMaterial3D.new()
	m2.albedo_color = stripe
	m2.emission_enabled = true
	m2.emission = stripe
	m2.emission_energy_multiplier = 0.35
	st.material_override = m2
	st.position.y = size.y * 0.18
	_vis.add_child(st)

func _process(delta: float) -> void:
	_t += delta
	_vis.position.y = 0.45 + sin(_t * 3.0) * 0.08
	_vis.rotation.y += delta * 2.0
	if _t > LIFETIME:
		queue_free()
		return
	if player and not player.dead and player.global_position.distance_to(global_position) < PICK_RANGE:
		_take()

func _take() -> void:
	var info: Dictionary = KINDS[kind]
	var texto := ""
	match kind:
		"granada":
			if player.grenades >= MAX_GRENADES:
				return
			player.grenades += 1
			texto = "+1 GRANADA"
		"vida":
			if player.health >= player.max_health:
				return
			player.heal(info["qtd"])
			texto = "+%d VIDA" % int(info["qtd"])
		"caixa_municao":
			var r := player.add_ammo("rifle", 120)
			var s := player.add_ammo("shotgun", 24)
			var n := player.add_ammo("sniper", 10)
			if r == 0 and s == 0 and n == 0:
				return
			texto = "CAIXA DE MUNIÇÃO"
		_:
			var got := player.add_ammo(info["arma"], info["qtd"])
			if got == 0:
				return
			texto = "+%d %s" % [got, info["rotulo"]]
	main.sfx.play("pickup", -9.0)
	main.notify(texto)
	queue_free()
