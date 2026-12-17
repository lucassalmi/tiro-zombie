extends SceneTree
# Prints da loja em várias situações.
# Uso: godot --path . -s res://tools/shop_shots.gd -- <pasta_saida>   (precisa de janela)

# nome: [loja, dinheiro, compradas, na mão, nível da pistola]
const SHOTS := {
	"loja_fase2": [2, 1000, ["rifle"], "rifle", 0],
	"loja_fase4": [4, 3200, ["rifle", "ak"], "ak", 1],
	"loja_fase4_sem_dinheiro": [4, 2600, ["rifle", "ak"], "ak", 1],
	"loja_fase7": [7, 4200, ["rifle", "shotgun", "ak", "bullpup", "shotgun_combat", "bullpup_big"], "bullpup_big", 1],
}
const SMALL_SHOT := "loja_fase7" # repetida em 1280x720
const SMALL := Vector2i(1280, 720)

var out_dir := "user://"
var main: Node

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
	HudLogic.controls_seen = true
	main.pending = 0
	main.best_phase = 0
	main.auto_aim = Vector3(0, 1.35, -10)
	for i in 60:
		await process_frame
	for shot_name in SHOTS:
		await _shot(shot_name, shot_name)
	root.size = SMALL
	for i in 30:
		await process_frame
	await _shot(SMALL_SHOT, SMALL_SHOT + "_1280")
	quit()

func _shot(setup_name: String, file_name: String) -> void:
	var c: Array = SHOTS[setup_name]
	main.close_shop()
	main.start_at_shop(c[0])
	for i in 4:
		await process_frame
	main.shop.money = c[1]
	main.shop.owned.assign(c[2])
	main.player.give_primary(c[3])
	main.player.pistol_level = c[4]
	main.shop_changed.emit()
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir.path_join(file_name + ".png"))
	print("print ", file_name, " ", root.size)
