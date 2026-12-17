extends SceneTree
# Fotos do Abominação para aprovar.
# Uso: godot --path . -s res://tools/boss_shots.gd -- <pasta_saida> <cena>   (precisa de janela)
#      godot --headless --path . -s res://tools/boss_shots.gd -- comparar <a.png> <b.png>
# Cenas: chao (o piso de cima, parado, para conferir que ele não mudou),
#        limpo (o mesmo piso depois de a terra abrir e sumir: tem de sair igual).

const SIZE := Vector2i(1600, 900)
const FLOOR_AT := Vector3(6, 0, 6)
const FLOOR_HEIGHT := 14.0
const FLOOR_HOUR := 3

var out_dir := "user://"
var main: Node
var cam: Camera3D

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 3 and args[0] == "comparar":
		_compare(args[1], args[2])
		return
	if args.size() > 0:
		out_dir = args[0]
	var scene := args[1] if args.size() > 1 else "chao"
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = SIZE
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	main.best_path = "user://teste_fotos.txt" # nunca o recorde de verdade
	root.add_child(main)
	current_scene = main
	await process_frame
	main.pending = 0
	cam = Camera3D.new()
	cam.fov = 40.0
	cam.far = 200.0
	main.world.add_child(cam)
	match scene:
		"chao":
			await _floor()
		"limpo":
			var ground := GroundBreak.new()
			main.world.add_child(ground)
			ground.start(main, FLOOR_AT, AbominacaoLook.TARGET_HEIGHT, 7)
			await create_timer(3.6).timeout
			ground.clear()
			await create_timer(GroundBreak.FADE_TIME + 0.5).timeout
			await _floor()
		_:
			printerr("cena desconhecida: ", scene)
			quit(1)
			return
	print("fotos salvas em ", out_dir)
	quit()

## O piso visto de cima, com tudo o que se mexe desligado, para comparar antes e depois.
func _floor() -> void:
	main.arena.lighting.set_hour(FLOOR_HOUR)
	main.arena.lighting.set_process(false) # o poste que pisca
	main.arena.lighting.fireflies.visible = false
	for grains in main.arena.find_children("*", "CPUParticles3D", true, false): # a poeira no ar
		(grains as CPUParticles3D).visible = false
	main.player.visible = false
	main.hud.visible = false
	cam.make_current()
	cam.global_position = FLOOR_AT + Vector3(0, FLOOR_HEIGHT, 0)
	cam.rotation_degrees = Vector3(-90, 0, 0)
	await _save("chao", 30)

func _save(shot: String, frames: int) -> void:
	for i in frames:
		await process_frame
	root.get_texture().get_image().save_png(out_dir.path_join(shot + ".png"))

## A maior diferença de cor (0 a 255) entre duas fotos.
func _compare(a_path: String, b_path: String) -> void:
	var a := Image.load_from_file(a_path)
	var b := Image.load_from_file(b_path)
	if a == null or b == null or a.get_size() != b.get_size():
		printerr("fotos ausentes ou de tamanhos diferentes")
		quit(1)
		return
	a.convert(Image.FORMAT_RGB8)
	b.convert(Image.FORMAT_RGB8)
	var da := a.get_data()
	var db := b.get_data()
	var worst := 0
	for i in da.size():
		worst = maxi(worst, absi(da[i] - db[i]))
	print("maior diferença: %d" % worst)
	quit()
