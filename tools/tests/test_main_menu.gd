extends "res://tools/tests/test_base.gd"
## O menu JOGAR e VÍDEO: o que fica parado atrás dele, mouse e teclado, a qualidade trocada e guardada, o JOGAR que não
## pula a abertura nem atira, e quando ele aparece (ao abrir e depois da vitória; não na morte, no --fase= nem em teste).
## Rodar com: --fixed-fps 60

const MAIN := "res://scenes/main.tscn"
const CFG := "user://teste_menu_graficos.cfg" # nunca o arquivo de verdade
const RECORD := "user://teste_menu_recorde.txt"

var main: Node
var ms: GDScript

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _phys(n: int) -> void:
	for i in n:
		await physics_frame

func _key(code: int, pressed: bool, echo := false) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = pressed
	e.echo = echo
	Input.parse_input_event(e)

func _tap(code: int) -> void:
	_key(code, true)
	await _frames(2)
	_key(code, false)
	await _frames(2)

func _mouse(at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.global_position = at
	Input.parse_input_event(e)

func _click(at: Vector2, pressed: bool, double := false) -> void:
	var e := InputEventMouseButton.new()
	e.double_click = double
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	e.position = at
	e.global_position = at
	Input.parse_input_event(e)

func _center(i: int) -> Vector2:
	return main._menu.item_rect(i).get_center()

## A cena que o jogo abriu: tem que ser a "atual" já no _ready, e com os arquivos de teste.
func _redirect(n: Node) -> void:
	if n.scene_file_path != MAIN:
		return
	n.best_path = RECORD
	n.quality_path = CFG
	if current_scene == null:
		current_scene = n

func _open() -> void:
	await _close()
	main = load(MAIN).instantiate()
	root.add_child(main)
	await _frames(5)

func _close() -> void:
	if current_scene != null:
		current_scene.queue_free()
	await _frames(3)

## Enter depois da morte ou da vitória: a cena nova vira `main`.
func _restart() -> void:
	var old := main
	Input.action_press("restart")
	await _frames(2)
	Input.action_release("restart")
	await _frames(10)
	check(not is_instance_valid(old) and current_scene != null, "Enter recomeça")
	main = current_scene

func _write(bytes: PackedByteArray) -> void:
	var f := FileAccess.open(CFG, FileAccess.WRITE)
	f.store_buffer(bytes)

func _saved() -> String:
	return FileAccess.get_file_as_string(CFG)

func _initialize() -> void:
	await process_frame
	ms = load("res://scripts/main.gd")
	if ms.has_phase_arg(OS.get_cmdline_user_args()):
		await _test_phase_arg()
		finish()
		return
	root.size = Vector2i(1600, 900) # sem janela a tela nasce com 64x64
	node_added.connect(_redirect)
	_test_file()
	await _test_behind_the_menu()
	await _test_navigation()
	await _test_quality()
	await _test_double_click()
	await _test_play_with_enter()
	await _test_play_with_click()
	await _test_death_and_victory()
	await _test_not_opened_by_the_game()
	await _close()
	_test_child_with_phase_arg()
	for path in [CFG, RECORD]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	finish()

func _test_file() -> void:
	var q := GraphicsSettings.Quality
	check(GraphicsSettings.CONFIG_PATH == "user://graficos.cfg", "o arquivo de verdade")
	DirAccess.remove_absolute(CFG)
	check(GraphicsSettings.load_quality(CFG) == q.ALTA, "sem arquivo: ALTA")
	GraphicsSettings.save_quality(CFG, q.BAIXA)
	check(_saved() == "desempenho" and GraphicsSettings.load_quality(CFG) == q.BAIXA, "grava e lê DESEMPENHO")
	GraphicsSettings.save_quality(CFG, q.ALTA)
	check(_saved() == "alta" and GraphicsSettings.load_quality(CFG) == q.ALTA, "grava e lê ALTA")
	for junk in ["".to_utf8_buffer(), "baixa demais".to_utf8_buffer(), PackedByteArray([255, 0, 254, 128, 7])]:
		_write(junk)
		check(GraphicsSettings.load_quality(CFG) == q.ALTA, "arquivo estragado: ALTA")

func _test_behind_the_menu() -> void:
	MainMenu.done = false
	ms.intro_done = false
	GraphicsSettings.current = GraphicsSettings.Quality.ALTA
	GraphicsSettings.save_quality(CFG, GraphicsSettings.Quality.BAIXA)
	await _open()
	var p: Player = main.player
	check(main.should_show_menu() and main.in_menu and main._menu != null, "ao abrir o jogo, o menu")
	var dark: Vector2 = main._menu._dark.size
	check(dark.distance_to(Vector2(1600 * MainMenu.DARK_W, 900)) < 1.0, "o escuro cobre o lado esquerdo (%s)" % dark)
	check(GraphicsSettings.current == GraphicsSettings.Quality.BAIXA and root.msaa_3d == Viewport.MSAA_DISABLED, "a qualidade guardada vale desde a abertura")
	check(not main.in_intro, "a abertura espera o JOGAR")
	check(not main.hud.visible, "HUD escondido")
	check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "cursor visível")
	check(p.controls_locked, "soldado travado")
	check(main.cam.global_position.distance_to(Vector3(-4, 5.5, 17)) < 0.01, "câmera parada no lugar do menu")
	var fwd: Vector3 = (Vector3(-5, 1, 0) - Vector3(-4, 5.5, 17)).normalized()
	check((-main.cam.global_basis.z).distance_to(fwd) < 0.01, "câmera olhando a arena")
	var pending: int = main.pending
	var at: Vector3 = p.global_position
	var ammo: int = p.ammo[p.weapon]
	Input.action_press("move_right")
	Input.action_press("shoot")
	await _phys(120)
	Input.action_release("move_right")
	Input.action_release("shoot")
	check(main.alive_count() == 0 and main.pending == pending, "a horda não nasce")
	check(main.campaign.time == 0.0, "o relógio não anda (%.2f)" % main.campaign.time)
	check(p.global_position.distance_to(at) < 0.05 and p.ammo[p.weapon] == ammo, "não anda nem atira")
	await _tap(KEY_ESCAPE)
	check(main.in_menu and main._menu.page == "principal" and not paused, "Esc na tela principal não faz nada")

func _test_navigation() -> void:
	var m: MainMenu = main._menu
	check(m.page == "principal" and m.hot == 0, "começa no JOGAR")
	for pair in [[KEY_DOWN, 1], [KEY_UP, 0], [KEY_S, 1], [KEY_W, 0]]:
		await _tap(pair[0])
		check(m.hot == pair[1], "tecla %s leva ao item %d" % [OS.get_keycode_string(pair[0]), pair[1]])
	_mouse(_center(1))
	await _frames(2)
	check(m.hot == 1, "mouse em cima do VÍDEO")
	_mouse(_center(0))
	await _frames(2)
	check(m.hot == 0, "mouse em cima do JOGAR")
	await _tap(KEY_DOWN)
	await _tap(KEY_ENTER)
	check(m.page == "video" and main.in_menu, "Enter no VÍDEO abre a tela de vídeo")
	await _tap(KEY_ESCAPE)
	check(m.page == "principal" and m.hot == 1 and not paused, "Esc volta para a principal")

func _test_quality() -> void:
	var m: MainMenu = main._menu
	var env: Environment = main.arena.lighting.env
	await _tap(KEY_ENTER)
	check(m.page == "video" and m.hot == 1, "a tela de vídeo abre na qualidade em uso (DESEMPENHO)")
	check(m.active_id() == "desempenho", "ao abrir, EM USO no DESEMPENHO")
	await _tap(KEY_UP)
	await _tap(KEY_ENTER)
	check(GraphicsSettings.current == GraphicsSettings.Quality.ALTA and root.msaa_3d == Viewport.MSAA_4X and env.ssao_enabled, "ALTA troca na hora")
	check(_saved() == "alta", "ALTA gravada na hora")
	check(m.active_id() == "alta", "EM USO passa para a ALTA")
	await _tap(KEY_DOWN)
	await _tap(KEY_ENTER)
	check(GraphicsSettings.current == GraphicsSettings.Quality.BAIXA and root.msaa_3d == Viewport.MSAA_DISABLED and not env.ssao_enabled, "DESEMPENHO troca na hora")
	check(_saved() == "desempenho", "DESEMPENHO gravada na hora")
	check(m.page == "video" and main.in_menu, "continua na tela de vídeo")
	check(m.active_id() == "desempenho", "EM USO passa para o DESEMPENHO")
	await _tap(KEY_DOWN)
	check(m.hot == 2 and m.active_id() == "desempenho", "com a setinha em VOLTAR, EM USO não muda")
	await _frames(40) # passa a trava de clique da troca de tela
	_click(_center(0), true)
	await _frames(2)
	_click(_center(0), false)
	await _frames(2)
	check(GraphicsSettings.current == GraphicsSettings.Quality.ALTA and m.active_id() == "alta", "clique na ALTA, de volta EM USO nela")
	await _tap(KEY_DOWN)
	await _tap(KEY_DOWN)
	check(m.hot == 2, "VOLTAR é o último")
	await _tap(KEY_ENTER)
	check(m.page == "principal" and m.hot == 1, "VOLTAR volta")

## O clique duplo (ou triplo) no VÍDEO não pode apertar o DESEMPENHO, que nasce quase no mesmo lugar.
func _test_double_click() -> void:
	var m: MainMenu = main._menu
	await _frames(40)
	check(m.page == "principal" and GraphicsSettings.current == GraphicsSettings.Quality.ALTA and _saved() == "alta", "antes do clique duplo: principal, em ALTA")
	var at := _center(1)
	_click(at, true)
	await _frames(2)
	_click(at, false)
	await _frames(2)
	check(m.page == "video", "clique no VÍDEO abre a tela de vídeo")
	check(m.item_rect(1).has_point(at), "o ponto do VÍDEO cai em cima do DESEMPENHO")
	for double in [true, false]: # o segundo e o terceiro cliques
		_click(at, true, double)
		await _frames(2)
		_click(at, false)
		await _frames(2)
	check(m.page == "video" and GraphicsSettings.current == GraphicsSettings.Quality.ALTA and _saved() == "alta", "clique duplo ou triplo no VÍDEO não troca a qualidade")
	await _frames(40)
	_click(_center(1), true)
	await _frames(2)
	_click(_center(1), false)
	await _frames(2)
	check(GraphicsSettings.current == GraphicsSettings.Quality.BAIXA and _saved() == "desempenho", "passada a trava, o clique no DESEMPENHO funciona")
	_click(_center(0), true)
	await _frames(2)
	_click(_center(0), false)
	await _frames(2)
	check(GraphicsSettings.current == GraphicsSettings.Quality.ALTA and _saved() == "alta", "de volta à ALTA")
	await _tap(KEY_ESCAPE)
	check(m.page == "principal" and m.hot == 1, "Esc volta depois dos cliques")

func _test_play_with_enter() -> void:
	await _tap(KEY_UP)
	await _frames(60) # o tempo no menu não conta para a abertura
	var p: Player = main.player
	var ammo: int = p.ammo[p.weapon]
	_key(KEY_ENTER, true)
	await _frames(3)
	check(MainMenu.done and not main.in_menu and main._menu == null, "Enter no JOGAR sai do menu")
	check(main.in_intro and main._intro.t < 0.2, "a abertura começa do zero")
	_key(KEY_ENTER, true, true) # a tecla segurada se repetindo
	await _frames(20)
	check(main.in_intro, "a tecla do JOGAR não pula a abertura")
	_key(KEY_ENTER, false)
	await _frames(40)
	await _tap(KEY_K)
	check(not main.in_intro and main.hud.visible, "depois, uma tecla pula como sempre")
	await _phys(10)
	check(p.ammo[p.weapon] == ammo and not p.controls_locked, "sem tiro, e o soldado solto")

func _test_play_with_click() -> void:
	MainMenu.done = false
	ms.intro_done = false
	await _open()
	var p: Player = main.player
	var ammo: int = p.ammo[p.weapon]
	var at := _center(0)
	_click(at, true) # dois cliques no mesmo quadro, como os acumulados numa travada
	_click(at, false)
	_click(at, true, true)
	await _frames(3)
	check(MainMenu.done and main.in_intro, "clique no JOGAR começa a abertura")
	var intros := root.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is Intro)
	check(intros.size() == 1 and not main.in_menu and main._menu == null, "dois JOGAR no mesmo quadro: uma entrada só")
	_click(at, false)
	_click(at, true) # o segundo clique de um clique duplo
	await _frames(20)
	check(main.in_intro, "o clique do JOGAR não pula a abertura")
	check(p.ammo[p.weapon] == ammo, "nenhum tiro sai")
	_click(at, false)

	# sem abertura (depois de uma vitória) não há quem segure o segundo clique antes do menu
	MainMenu.done = false
	ms.intro_done = true
	await _open()
	at = _center(0)
	_click(at, true)
	_click(at, false)
	_click(at, true, true)
	await _frames(3)
	_click(at, false)
	check(not main.in_menu and main._menu == null and not main.in_intro and main.hud.visible, "dois JOGAR no mesmo quadro sem abertura: entra uma vez")
	await _close()

func _test_death_and_victory() -> void:
	MainMenu.done = true
	ms.intro_done = true
	GraphicsSettings.save_quality(CFG, GraphicsSettings.Quality.ALTA)
	GraphicsSettings.current = GraphicsSettings.Quality.BAIXA # escolhida nesta partida
	await _open()
	check(not main.in_menu and main._menu == null, "com o menu já visto, abre direto")
	main.player.take_damage(1.0e9)
	await _frames(3)
	await _restart()
	check(not main.in_menu and main._menu == null and not main.in_intro, "morrer e apertar Enter: sem menu")
	check(GraphicsSettings.current == GraphicsSettings.Quality.BAIXA and root.msaa_3d == Viewport.MSAA_DISABLED, "a qualidade fica")

	main.start_phase(7)
	main.campaign.finish()
	var old := main
	_key(KEY_ENTER, true) # o Enter de verdade, que fica segurado
	await _frames(12)
	check(not is_instance_valid(old) and current_scene != null, "Enter recomeça depois de ganhar")
	main = current_scene
	check(main.in_menu and not main.in_intro, "vencer e apertar Enter: menu")
	_key(KEY_ENTER, true, true) # o Enter da vitória ainda segurado
	await _frames(5)
	check(main.in_menu, "o Enter segurado não aperta o JOGAR")
	_key(KEY_ENTER, false)
	await _frames(200) # mais que a faixa e a lista
	await _tap(KEY_ENTER)
	check(not main.in_menu and not main.in_intro, "JOGAR vai direto, sem repetir a abertura")
	check(main.campaign.phase == 1 and main.hud.visible and main.hud.logic.banner_on(), "fase 1 com a faixa")
	check(main.cam.global_position.distance_to(main.player.global_position + main.CAM_OFFSET) < 1.0, "câmera do jogo")
	await _phys(150) # o primeiro infectado nasce em 1,5 s
	check(not main.player.controls_locked, "soldado solto")
	check(main.alive_count() > 0 and main.campaign.time > 0.0, "a fase anda")

func _test_not_opened_by_the_game() -> void:
	await _close()
	MainMenu.done = false
	var other: Node = load(MAIN).instantiate()
	current_scene = null
	node_added.disconnect(_redirect)
	other.best_path = RECORD
	root.add_child(other)
	await _frames(3)
	check(not other.should_show_menu() and not other.in_menu, "teste ou ferramenta (não é a cena atual): sem menu")
	current_scene = other
	other.dev_run = true
	check(not other.should_show_menu(), "no Jogar fase.bat não há menu")
	await _close()
	MainMenu.done = true

## O --fase= vem da linha de comando: este mesmo teste roda de novo com ele.
func _test_child_with_phase_arg() -> void:
	var args := ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--fixed-fps", "60",
		"-s", "res://tools/tests/test_main_menu.gd", "--", "--fase=3"]
	var out := []
	var code := OS.execute(OS.get_executable_path(), args, out, true)
	check(code == 0, "com --fase=3 não há menu: %s" % str(out))

func _test_phase_arg() -> void:
	node_added.connect(_redirect)
	MainMenu.done = false
	await _open()
	check(main.dev_run and not main.should_show_menu() and not main.in_menu and main._menu == null, "--fase=3: sem menu")
	await _close()
