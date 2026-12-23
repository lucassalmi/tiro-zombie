class_name Pickup
extends Node3D
## Item no chão (munição ou granada). Pega encostando.

const AMMO_SOUND_DB := -6.0
const GRENADE_SOUND_DB := -9.0
const AMMO_BOX_SCALE := 1.9 # o modelo tem 26 cm de comprimento: no jogo fica com uns 50 cm

var kind := "ammo"
var main: Node
var player: Player
var _t := 0.0
var _vis: Node3D

func _ready() -> void:
	_vis = Node3D.new()
	add_child(_vis)
	if kind == "grenade":
		var g: Node3D = load("res://assets/models/grenade.glb").instantiate()
		var box := SoldierRig.local_aabb(g)
		var s: float = 0.35 / max(box.size.x, box.size.y)
		g.scale = Vector3.ONE * s
		g.position = -box.get_center() * s
		_vis.add_child(g)
	else:
		var ammo := PostoKit.make("municao")
		ammo.scale = Vector3.ONE * AMMO_BOX_SCALE
		ammo.position.y = -PostoKit.size("municao").y * AMMO_BOX_SCALE / 2.0 # gira em volta do próprio meio
		_vis.add_child(ammo)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.85, 0.3) if kind == "ammo" else Color(0.4, 1.0, 0.4)
	l.light_energy = 1.0
	l.omni_range = 2.2
	l.position.y = 0.6
	add_child(l)

func _process(delta: float) -> void:
	_t += delta
	_vis.position.y = 0.45 + sin(_t * 3.0) * 0.08
	_vis.rotation.y += delta * 2.0
	if _t > 25.0:
		queue_free()
		return
	if player and not player.dead and player.global_position.distance_to(global_position) < 1.3:
		if kind == "ammo":
			var gun := player.ammo_box_target() # lido antes de encher: é o nome do aviso
			main.notify(Weapons.drop_text(gun, player.add_primary_ammo()))
			main.sfx.play("ammo_pickup", AMMO_SOUND_DB)
		else:
			if main.boss_fight != null and main.boss_fight.holds_grenades():
				main.notify("+1 GRANADA GUARDADA" if main.boss_fight.store_grenade() else "GRANADAS CHEIAS")
			else:
				player.grenades = min(player.grenades + 1, Player.MAX_GRENADES)
				main.notify("+1 GRANADA")
			main.sfx.play("pickup", GRENADE_SOUND_DB)
		queue_free()
