extends SceneTree
# Prints do posto militar: a arena de cima, a vista do jogo, cada obstáculo de perto e um trecho do muro.
# Uso: godot --path . -s res://tools/posto_shots.gd -- <pasta_saida>   (precisa de janela)

const SIZE := Vector2i(1600, 900)
const TOP_HEIGHT := 78.0
const TOP_FOV := 40.0
const CLOSE_FOV := 55.0
const AMMO_AT := Vector3(3.0, 0.0, -3.0)
## nome: [câmera, para onde ela olha]; os obstáculos em 3/4, a uns 8 m
const SHOTS := {
	"barreira": [Vector3(14.6, 4.2, -3.6), Vector3(9, 0.9, -9)],
	"barris": [Vector3(12.6, 4.2, 10.0), Vector3(18, 0.6, 5)],
	"caixotes": [Vector3(-3.0, 4.2, 14.0), Vector3(-8, 0.9, 9)],
	"caminhonete": [Vector3(10.6, 4.2, -12.6), Vector3(5, 0.9, -18)],
	"container": [Vector3(0.6, 4.6, 24.0), Vector3(-5, 0.9, 18)],
	"sacos": [Vector3(-12.2, 4.2, -0.6), Vector3(-18, 0.6, -5)],
	"muro": [Vector3(2.5, 5.0, -15.5), Vector3(2.5, 1.8, -28.4)],
}

var out_dir := "user://"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = SIZE
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await process_frame
	main.pending = 0
	main.auto_aim = Vector3(0, 1.35, -10)
	await _save("jogo", 90)
	main.hud.visible = false
	var cam := Camera3D.new()
	cam.far = 300.0
	main.world.add_child(cam)
	cam.make_current()
	await _shoot_ammo_box(main, cam) # com a luz do jogo: é o brilho que precisa aparecer
	_late_afternoon(main)
	cam.fov = TOP_FOV
	cam.global_position = Vector3(0, TOP_HEIGHT, 0)
	cam.rotation_degrees = Vector3(-90, 0, 0)
	await _save("cima", 10)
	cam.fov = CLOSE_FOV
	for shot in SHOTS:
		cam.look_at_from_position(SHOTS[shot][0], SHOTS[shot][1])
		await _save(shot, 10)
	print("prints salvos em ", out_dir)
	quit()

## A caixa de munição que cai dos infectados, no chão, perto.
func _shoot_ammo_box(main: Node, cam: Camera3D) -> void:
	var drop := Pickup.new()
	drop.kind = "ammo"
	main.world.add_child(drop)
	drop.global_position = AMMO_AT
	cam.fov = CLOSE_FOV
	cam.look_at_from_position(AMMO_AT + Vector3(1.3, 1.5, 1.6), AMMO_AT + Vector3(0, 0.4, 0))
	await _save("municao", 40)
	drop.queue_free()

## Luz de fim de tarde (a da fase 1) para as peças aparecerem; "jogo.png" fica com a luz que o jogo tem.
func _late_afternoon(main: Node) -> void:
	var lighting: Node = main.arena.lighting
	var env: Environment = (lighting.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
	env.background_color = Color(0.55, 0.45, 0.35)
	env.ambient_light_color = Color(0.75, 0.68, 0.60)
	env.ambient_light_energy = 0.70
	env.fog_light_color = Color(0.50, 0.42, 0.35)
	env.fog_density = 0.006
	var sun := lighting.find_children("*", "DirectionalLight3D", true, false)[0] as DirectionalLight3D
	sun.light_color = Color(1.0, 0.78, 0.55)
	sun.light_energy = 1.3
	sun.rotation_degrees = Vector3(-24, 60, 0)

func _save(shot: String, frames: int) -> void:
	for i in frames:
		await process_frame
	root.get_texture().get_image().save_png(out_dir.path_join(shot + ".png"))
