extends SceneTree
# Tira prints do traço de fogo (um por calibre: pistola, M4, AK, Bullpup Grande e escopeta) e da lanterna, em câmera lenta.
# Uso: godot --path . -s res://tools/fx_shots.gd -- <pasta_saida>   (precisa de janela)
# Com "fogo" no fim: fotos do molotov (poça, corpos pegando fogo e uma mina) de dia, de noite e na chuva,
# com MSAA e com SMAA (o caso das placas RX 400/500).

var main: Node
var out_dir := "user://"
var _step := 0
var _wait := 0.0
var _tracer: Tracer = null
var _stage := 0
var _weapon_list := ["pistol", "rifle", "ak", "bullpup_big", "shotgun"]
var _wi := 0

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await process_frame
	main.pending = 0
	main.player.global_position = Vector3(0, 0, -14)
	main.auto_aim = Vector3(0, 1.35, -40)
	if args.size() > 1 and args[1] == "fogo":
		await _fire_shots()
		quit()
		return
	_wait = 1.2 # deixa a câmera chegar

func _fire_shots() -> void:
	_step = -1
	var p: Player = main.player
	for hour in [1, 4, 6]:
		for aa in ["msaa", "smaa"]:
			root.msaa_3d = Viewport.MSAA_4X if aa == "msaa" else Viewport.MSAA_DISABLED
			root.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if aa == "msaa" else Viewport.SCREEN_SPACE_AA_SMAA
			main.start_phase(hour)
			main.pending = 0
			p.untouchable = true
			p.global_position = Vector3(0, 0, 2)
			main.auto_aim = Vector3(0, 1.0, -20)
			await create_timer(1.5).timeout
			var at := Vector3(-0.5, 0, -4)
			main.break_molotov(at)
			main.place_mine(Vector3(3.0, 0, -0.5))
			for spot in [Vector3(-1.5, 0, -4.5), Vector3(0.8, 0, -3.2), Vector3(4.5, 0, -5.0)]:
				var z: Zombie = main._make_zombie(spot)
				z.speed = 0.0
				z.hp = 100000.0
				z.state = "chase"
				z.model.position.y = 0.0
				z.set_physics_process(false)
				z.catch_fire(1.0, 30.0, 1.0) # o de fora também pega, para ver o fogo no corpo
			for moment in [["quebrando", 0.12], ["queimando", 1.6], ["apagando", 3.9]]:
				await create_timer(moment[1]).timeout
				await RenderingServer.frame_post_draw
				_shot("fogo_fase%d_%s_%s" % [hour, aa, moment[0]])
			await create_timer(1.0).timeout
	await _fire_corners()

## Três poças uma em cima da outra, uma encostada no muro e uma na boca de um túnel.
func _fire_corners() -> void:
	root.msaa_3d = Viewport.MSAA_4X
	root.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	var t: Dictionary = ArenaLayout.TUNNELS[0]
	var mouth: Vector3 = (t["pos"] as Vector3) + ArenaLayout.tunnel_dir(t) * (ArenaLayout.TUNNEL_DEPTH + 0.8)
	mouth.y = 0.0
	var scenes := {"tres_pocas": [Vector3(-0.6, 0, -3), Vector3(0.4, 0, -3.4), Vector3(0.2, 0, -2.4)],
		"muro": [Vector3(0, 0, -ArenaLayout.HALF_SIZE + 0.6)], "tunel": [mouth]}
	for name in scenes:
		main.start_phase(4)
		main.pending = 0
		var at: Vector3 = scenes[name][0]
		main.player.global_position = at + Vector3(0, 0, 4.5 if at.z < 20.0 else -4.5)
		await create_timer(2.0).timeout
		for spot: Vector3 in scenes[name]:
			main.break_molotov(spot)
		await create_timer(1.6).timeout
		await RenderingServer.frame_post_draw
		_shot("fogo_" + name)

func _shot(name: String) -> void:
	root.get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("salvo ", name)

func _process(delta: float) -> bool:
	if main == null:
		return false
	if _wait > 0.0:
		_wait -= delta
		return false
	match _step:
		0:
			_shot("lanterna")
			_step = 1
		1: # dispara
			var p: Player = main.player
			var w: String = _weapon_list[_wi]
			if Weapons.is_primary(w):
				p.give_primary(w)
			else:
				p._switch(w)
			p.ammo[p.weapon] = Weapons.TABLE[p.weapon]["mag"]
			p._fire_cd = 0.0
			p._shoot()
			Engine.time_scale = 0.08
			var tr: Array = main.fx.get_children().filter(func(c: Node) -> bool: return c is Tracer and c.is_active())
			_tracer = tr[0]
			_stage = 0
			_step = 2
		2:
			if _tracer == null:
				return false
			var frac := _tracer.head_distance() / maxf(_tracer._dist, 0.01)
			
			if _stage == 0 and frac >= 0.15:
				_shot("tracer_%s_a" % _weapon_list[_wi]); _stage = 1
			elif _stage == 1 and frac >= 0.6:
				_shot("tracer_%s_b" % _weapon_list[_wi]); _stage = 2
			elif _stage == 2 and frac >= 1.0 and _tracer._fade > 0.02:
				_shot("tracer_%s_c" % _weapon_list[_wi])
				Engine.time_scale = 1.0
				_wi += 1
				_wait = 1.0
				_step = 1 if _wi < _weapon_list.size() else 3
		3:
			quit()
	return false
