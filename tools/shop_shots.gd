extends SceneTree
# Prints da loja em várias situações.
# Uso: godot --path . -s res://tools/shop_shots.gd -- <pasta_saida>   (precisa de janela)

# nome: [loja, dinheiro, compradas, levadas, nível da pistola, tem o segundo espaço]
const SHOTS := {
	"loja_fase2": [2, 1000, ["rifle"], ["rifle"], 0, false],
	"loja_fase4": [4, 3200, ["rifle", "ak"], ["ak"], 1, false],
	"loja_fase4_sem_dinheiro": [4, 900, ["rifle", "ak"], ["ak"], 1, false],
	"loja_fase7": [7, 4200, ["rifle", "shotgun", "ak", "bullpup", "shotgun_combat", "bullpup_big"], ["bullpup_big"], 1, false],
	"loja_espaco_a_venda": [3, 3000, ["rifle"], ["rifle"], 0, false],
	"loja_espaco_vazio": [3, 2000, ["rifle"], ["rifle"], 0, true],
	"loja_duas_armas": [3, 0, ["rifle", "ak"], ["rifle", "ak"], 0, true],
	"loja_trocar_arma": [6, 9000, ["rifle", "ak"], ["rifle", "ak"], 1, true], # BULLPUP GRANDE à venda
	"loja_fase6_nomes_compridos": [6, 0, ["rifle", "ak", "shotgun_combat", "bullpup_big"], ["shotgun_combat", "bullpup_big"], 1, true],
}
# repetidas em 1280x720
const SMALL_SHOTS: Array[String] = ["loja_fase7", "loja_espaco_a_venda", "loja_duas_armas", "loja_trocar_arma", "loja_fase6_nomes_compridos"]
const SMALL := Vector2i(1280, 720)

# equipamentos em algumas fotos: [molotovs, minas, levado, colete]
const GEAR := {
	"loja_fase4": [2, 1, "molotov", 20.0],
	"loja_fase4_sem_dinheiro": [0, 0, "", 0.0],
	"loja_fase7": [3, 0, "molotov", 50.0],
	"loja_duas_armas": [1, 3, "mina", 0.0],
}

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
	for shot_name in SMALL_SHOTS:
		await _shot(shot_name, shot_name + "_1280")
	quit()

func _shot(setup_name: String, file_name: String) -> void:
	var c: Array = SHOTS[setup_name]
	main.close_shop()
	main.start_at_shop(c[0])
	for i in 4:
		await process_frame
	main.shop.money = c[1]
	main.shop.owned.assign(c[2])
	main.shop.extra_slot = c[5]
	main.player.set_primaries(c[3])
	main.shop.slot = 1 if c[5] and (c[3] as Array).size() < 2 else 0
	main.player.pistol_level = c[4]
	var gear: Array = GEAR.get(setup_name, [0, 0, "", 0.0])
	main.shop.stock = {"molotov": gear[0], "mina": gear[1]}
	main.shop.carried = gear[2]
	main.player.armor = gear[3]
	main.shop_changed.emit()
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir.path_join(file_name + ".png"))
	print("print ", file_name, " ", root.size)
