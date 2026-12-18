extends "res://tools/tests/test_base.gd"
## A base em comum dos bosses: o cartão de dados, a herança, o peito, a biblioteca com `.res` e o atalho de teste.
## Rodar com: --fixed-fps 60

const BOSS := "res://scripts/boss/boss.gd"
const SPEC := "res://scripts/boss/boss_spec.gd"
const LOOK := "res://scripts/boss/boss_look.gd"
const FIGHT := "res://scripts/boss/boss_fight.gd"
const SCREEN := "res://scripts/boss/boss_screen.gd"
const ABOMINACAO := "res://scripts/boss/abominacao.gd"

var main: Node

func _initialize() -> void:
	await process_frame
	root.size = Vector2i(1600, 900)
	for path in [BOSS, SPEC, LOOK]:
		if not ResourceLoader.exists(path):
			check(false, "existe o " + path)
	if not _failures.is_empty():
		finish()
		return
	main = load("res://scenes/main.tscn").instantiate()
	main.best_path = "user://teste_boss_base.txt" # nunca o recorde de verdade
	root.add_child(main)
	main.pending = 0
	await _frames(10)
	_test_abominacao_card()
	_test_inheritance()
	_test_chest()
	_test_library_with_res()
	await _test_shortcut()
	finish()

func _frames(n: int) -> void:
	for i in n:
		await physics_frame

func _test_abominacao_card() -> void:
	var fight: GDScript = load(FIGHT)
	var spec = fight.call("spec_of", "abominacao")
	check(spec != null, "BossFight.spec_of devolve o cartão do Abominação")
	if spec == null:
		return
	check(spec.title == "O ABOMINAÇÃO", "o título é O ABOMINAÇÃO (veio %s)" % spec.title)
	check(spec.bar_name == "ABOMINAÇÃO", "o nome da barra é ABOMINAÇÃO")
	check(spec.arrival_text == "O ABOMINAÇÃO CHEGOU", "o aviso da chegada")
	check(is_equal_approx(spec.max_hp, 10540.0), "a vida é 10540 (veio %s)" % str(spec.max_hp))
	check(is_equal_approx(spec.height, load("res://scripts/boss/abominacao_look.gd").TARGET_HEIGHT), "a altura é a do AbominacaoLook")
	check(spec.test_weapon == "ak", "a arma do atalho é a AK")
	check(spec.volumetric_fog == false, "sem névoa em volume")
	check(spec.fell_text == "", "sem faixa de queda (ele não chama ninguém)")
	check(fight.call("title", "abominacao") == "O ABOMINAÇÃO", "BossFight.title lê o cartão")

func _test_inheritance() -> void:
	var boss: Node = load(ABOMINACAO).new()
	var base: Script = boss.get_script().get_base_script()
	check(base != null and base.resource_path == BOSS, "o Abominação herda do Boss")
	check(boss.has_signal("killed"), "o boss tem o sinal killed")
	var got: Array = []
	boss.connect("killed", func(who: Node) -> void: got.append(who))
	boss.emit_signal("killed", boss)
	check(got.size() == 1 and got[0] == boss, "o killed manda o próprio boss")
	boss.free()

func _test_chest() -> void:
	var screen: GDScript = load(SCREEN)
	check(is_equal_approx(float(screen.call("chest_height", 2.7)), 1.62), "o peito de 2,7 m fica a 1,62 m")
	check(is_equal_approx(float(screen.call("chest_height", 3.0)), 1.8), "o peito de 3,0 m fica a 1,8 m")

func _test_library_with_res() -> void:
	var anim := Animation.new()
	anim.length = 1.0
	var t := anim.add_track(Animation.TYPE_ROTATION_3D)
	anim.track_set_path(t, NodePath("Skeleton3D:mixamorig_Hips"))
	anim.rotation_track_insert_key(t, 0.0, Quaternion.IDENTITY)
	var file := "user://teste_anim.res"
	check(ResourceSaver.save(anim, file) == OK, "salvou a animação de teste")
	var lib: AnimationLibrary = load(LOOK).call("build_library", {"Teste": file}, [], NodePath("Corpo/Skeleton3D"), "mixamo_com")
	check(lib != null and lib.has_animation("Teste"), "a animação do .res entra na biblioteca")
	if lib != null and lib.has_animation("Teste"):
		var a := lib.get_animation("Teste")
		check(a.get_track_count() == 1, "ficou com a faixa")
		check(a.track_get_path(0) == NodePath("Corpo/Skeleton3D:mixamorig_Hips"), "a faixa aponta para o esqueleto dado (veio %s)" % str(a.track_get_path(0)))
		check(a.loop_mode == Animation.LOOP_NONE, "sem laço, se não estiver na lista de laços")
		check(a != anim, "é uma cópia, não a do disco")
	var looped: AnimationLibrary = load(LOOK).call("build_library", {"Teste": file}, ["Teste"], NodePath("Corpo/Skeleton3D"), "mixamo_com")
	check(looped.get_animation("Teste").loop_mode == Animation.LOOP_LINEAR, "com laço, se estiver na lista")

func _test_shortcut() -> void:
	main.start_boss_test(3)
	await _frames(3)
	check(main.player.primary == "ak", "o atalho 3b deixa a AK na mão (veio %s)" % str(main.player.primary))
	check(main.shop.owned == ["rifle", "ak"], "a loja tem a M4 e a AK (veio %s)" % str(main.shop.owned))
