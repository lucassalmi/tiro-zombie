extends SceneTree
# Tira prints do traço de fogo (um por calibre: pistola, M4, AK, Bullpup Grande e escopeta) e da lanterna, em câmera lenta.
# Uso: godot --path . -s res://tools/fx_shots.gd -- <pasta_saida>   (precisa de janela)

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
	_wait = 1.2 # deixa a câmera chegar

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
