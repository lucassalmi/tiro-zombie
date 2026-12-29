extends Node3D
## Cena principal: monta o mapa teste, câmera, jogador, HUD e a horda.
## Campanha de 7 fases: cada fase tem um total de infectados e cada morte chama mais 2 até o total sair.
## Entre uma fase e outra o jogo espera um pouco e abre a loja (regras em shop.gd).

signal shop_opened
signal shop_changed
signal shop_closed

const MAX_ALIVE := 90 # limite de zumbis vivos ao mesmo tempo (o resto espera na fila)
const CAM_OFFSET := Vector3(0, 14.5, 8.0)
const BEST_PATH := "user://recorde_fase.txt" # 0 = nenhum, 1 a 7 = fase alcançada, 8 = zerou
const START_BANNER_TIME := 3.0
const CLOSE_LOCK := 0.4
const SHOP_AFTER_FALL := 2.0 # o boss caiu: a loja abre depois disso (pedido do Lucas)
const RAIN_HOLD_TIME := 20.0 # s de luta na última fase com a chuva forte (pedido do Lucas)
const RAIN_FADE_TIME := 10.0 # s em que ela enfraquece até parar
const BLAST_RADIUS := 5.5
const BURST_RADIUS := 3.4 # estouro do estourador: só fere o soldado, menos quanto mais longe
const BURST_DAMAGE := 40.0
const BURST_CLOUD_RADIUS := 2.2
const BURST_CLOUD_LIFE := 2.5
const BURST_CLOUD_DPS := 8.0

## Fica verdadeiro depois da primeira abertura; sobrevive ao reload_current_scene.
static var intro_done := false

var fx: Fx
var sfx: Sfx
var hud: Hud
var shop_view: ShopView
var player: Player
var cam: Camera3D
var listener: AudioListener3D
var world: Node3D
var arena: Arena
var zombies_node: Node3D
var boss_fight: BossFight # só durante (e logo depois) da luta com um boss
var in_ending := false # a cena final está rodando: o jogo não responde, só o Enter depois do fim
var final_scene: FinalScene
var rescue: Rescue # só no resgate (da chegada do helicóptero até a troca de fase)

var kills := 0
var pending := 0
var campaign := Campaign.new()
var shop := Shop.new()
var shop_open := false
var shop_reward := 0 # quanto a última fase pagou (0 = loja aberta pelo teste)
var _shop_wait := -1.0 # tempo desde o fim da fase; negativo = não está esperando a loja
var _rain_t := 0.0 # s de luta na última fase, até a chuva começar a parar
var best_phase := 0 # recorde lido ao abrir a cena; não muda durante a partida
var best_path := BEST_PATH # os testes trocam o caminho
var _spawn_rng := RandomNumberGenerator.new() # os sorteios de onde o infectado nasce
var _burster_rng := RandomNumberGenerator.new() # quem nasce estourador; separado, para não mexer nos outros sorteios
var record_enabled := false
var dev_run := false # aberto pelo Jogar fase.bat
var _spawn_cd := 1.5
var _trauma := 0.0
var _cam_pos := Vector3.ZERO
var auto_aim: Variant = null # usado só pelo teste automático (tools/playtest.gd)
var in_menu := false # o menu do começo está aberto: nada anda atrás dele
var quality_path := GraphicsSettings.CONFIG_PATH # os testes trocam o caminho
var _menu: MainMenu
var in_intro := false
var _intro: Intro
var _release_lock := false # soldado continua travado até soltar as teclas de ação
var _close_lock := 0.0 # tempo mínimo travado depois de fechar a loja: segura o segundo clique de um clique duplo
var _intro_end_frame := -1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Engine.time_scale = 1.0 # a câmera lenta da cena final nunca passa para a partida seguinte
	# só a cena que o jogo abriu lê os argumentos e grava recorde
	var opened := get_tree().current_scene == self
	var args := OS.get_cmdline_user_args() if opened else PackedStringArray()
	dev_run = has_phase_arg(args)
	if should_show_menu(): # a qualidade guardada vale antes de criar a arena e o soldado
		GraphicsSettings.current = GraphicsSettings.load_quality(quality_path)
	GraphicsSettings.detect() # antes de preparar qualquer efeito
	GraphicsSettings.tell_project()
	BombFx.prepare()
	GameInput.setup()
	randomize()
	_spawn_rng.randomize()
	_burster_rng.randomize()
	_load_best()

	world = Node3D.new()
	world.name = "World"
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)
	arena = Arena.new()
	arena.name = "Arena"
	world.add_child(arena)
	arena.build()
	ZombieLook.prewarm(world)
	AbominacaoLook.prewarm()
	ReiLook.prewarm()
	Helicopter.prewarm(world)

	fx = Fx.new()
	fx.name = "Fx"
	world.add_child(fx)
	GroundBreak.prewarm(world, fx.soft_texture())
	sfx = Sfx.new()
	sfx.name = "Sfx"
	add_child(sfx)

	zombies_node = Node3D.new()
	zombies_node.name = "Zombies"
	world.add_child(zombies_node)

	player = Player.new()
	player.name = "Player"
	player.main = self
	world.add_child(player)
	GraphicsSettings.apply(GraphicsSettings.current, get_viewport(), arena.lighting, player.flashlight)
	player.hurt.connect(func(_a): hud.flash_hurt())
	player.hit_enemy.connect(func(): hud.flash_hit())
	player.died.connect(_on_player_died)

	cam = Camera3D.new()
	cam.fov = 40.0
	cam.far = 200.0
	world.add_child(cam)
	_cam_pos = player.global_position
	cam.global_position = _cam_pos + CAM_OFFSET
	cam.look_at(_cam_pos)
	cam.current = true

	# Ouvinte do som 3D: na cabeça do soldado, mas virado como a câmera (esquerda da tela = esquerda do som)
	listener = AudioListener3D.new()
	listener.name = "Listener"
	world.add_child(listener)
	listener.make_current()
	_update_listener()

	record_enabled = opened and not dev_run
	if dev_run: # testar uma fase: sem abertura e sem lista de teclas
		intro_done = true
		HudLogic.controls_seen = true

	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Hud.new()
	hud.main = self
	hud.player = player
	layer.add_child(hud)
	shop_view = ShopView.new() # depois do HUD: fica por cima
	layer.add_child(shop_view)
	shop_view.setup(self)

	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	var first := parse_phase_arg(args)
	var retry := Checkpoint.pending
	Checkpoint.pending = 0
	if retry > 0: # voltando depois de uma morte
		_resume(retry)
	else:
		Checkpoint.forget()
		if dev_run and wants_rescue_arg(args): # "7r": direto no resgate
			start_rescue_test()
		elif dev_run and wants_boss_arg(args): # "3b": direto na luta
			start_boss_test(first, wants_two_guns_arg(args))
		elif dev_run and first >= 2: # testar uma fase começa pela loja de antes dela
			start_at_shop(first)
		else:
			start_phase(first)
	if should_show_menu():
		open_menu()
	elif should_play_intro():
		start_intro()

# ---------------- menu ----------------

## Só no jogo aberto normalmente: ao abrir e depois da vitória (não na morte, no Jogar fase.bat nem em testes).
func should_show_menu() -> bool:
	return get_tree().current_scene == self and not MainMenu.done and not dev_run

func open_menu() -> void:
	in_menu = true
	hud.visible = false
	player.controls_locked = true
	player.aim_point = player.global_position + Vector3(-6.0, Player.GUN_HEIGHT, 1.0) # o soldado de lado
	cam.global_position = Vector3(-4, 5.5, 17)
	cam.look_at(Vector3(-5, 1.0, 0))
	_update_listener()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	_menu = MainMenu.new()
	_menu.main = self
	_menu.play_pressed.connect(_on_menu_play)
	layer.add_child(_menu)

## JOGAR: a abertura na primeira vez; depois de uma vitória, direto na fase 1.
func _on_menu_play() -> void:
	if not in_menu: # um segundo JOGAR no mesmo quadro
		return
	MainMenu.done = true
	in_menu = false
	_menu.get_parent().queue_free()
	_menu = null
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	if should_play_intro():
		start_intro()
		_intro.skip_lock = CLOSE_LOCK # o segundo clique de um clique duplo não pula a abertura
	else:
		_show_game()
		_close_lock = CLOSE_LOCK

## Liga a escolha do menu na hora e já grava.
func choose_quality(q: GraphicsSettings.Quality) -> void:
	GraphicsSettings.apply(q, get_viewport(), arena.lighting, player.flashlight)
	GraphicsSettings.save_quality(quality_path, q)
	sfx.play("click")

## A câmera e o HUD do jogo, com a faixa da fase; o soldado é solto quando as ações estiverem soltas.
func _show_game() -> void:
	_cam_pos = player.global_position
	cam.global_position = _cam_pos + CAM_OFFSET
	cam.look_at(_cam_pos)
	hud.visible = true
	hud.show_phase_banner(START_BANNER_TIME)
	_release_lock = true # o soldado é solto no _process

# ---------------- abertura ----------------

## Só a cena que o jogo abriu toca a abertura (testes e ferramentas não), e só uma vez.
func should_play_intro() -> bool:
	return get_tree().current_scene == self and not intro_done

func start_intro() -> void:
	in_intro = true
	hud.visible = false
	player.controls_locked = true
	_intro = Intro.new()
	_intro.name = "Intro"
	_intro.main = self
	_intro.finished.connect(end_intro)
	add_child(_intro)

func end_intro() -> void:
	if not in_intro:
		return
	in_intro = false
	intro_done = true
	_intro_end_frame = Engine.get_process_frames()
	hud.show_controls()
	_show_game()

func _actions_held() -> bool:
	for a in ["shoot", "grenade", "gear", "slide", "reload"]:
		if Input.is_action_pressed(a):
			return true
	return false

# ---------------- campanha ----------------

## Número da fase pedida em --fase=N (Jogar fase.bat; "3b" = a fase 3 direto no boss, "3b2" = com duas armas, "7r" = direto no resgate); sem pedido válido, a fase 1.
static func parse_phase_arg(args: PackedStringArray) -> int:
	for a in args:
		var v := a.trim_prefix("--fase=").to_lower().trim_suffix("b2").trim_suffix("b").trim_suffix("r")
		if a.begins_with("--fase=") and v.is_valid_int():
			return clampi(v.to_int(), 1, Phases.count())
	return 1

static func has_phase_arg(args: PackedStringArray) -> bool:
	for a in args:
		if a.begins_with("--fase="):
			return true
	return false

## "--fase=3b" ou "3b2": começar já na luta com o boss (só nas fases que têm um).
static func wants_boss_arg(args: PackedStringArray) -> bool:
	for a in args:
		var v := a.trim_prefix("--fase=").to_lower()
		if v.ends_with("b2"):
			v = v.trim_suffix("2")
		if a.begins_with("--fase=") and v.ends_with("b") and v.trim_suffix("b").is_valid_int():
			return Phases.boss_of(v.trim_suffix("b").to_int()) != ""
	return false

## "--fase=3b2": a luta com o espaço comprado e duas armas.
static func wants_two_guns_arg(args: PackedStringArray) -> bool:
	for a in args:
		if a.to_lower().ends_with("b2") and wants_boss_arg(PackedStringArray([a])):
			return true
	return false

## "--fase=7r": começar já no resgate (só a última fase tem resgate).
static func wants_rescue_arg(args: PackedStringArray) -> bool:
	for a in args:
		var v := a.trim_prefix("--fase=").to_lower()
		if a.begins_with("--fase=") and v.ends_with("r") and v.trim_suffix("r").is_valid_int():
			return v.trim_suffix("r").to_int() == Phases.count()
	return false

## Só há vivos quando testes e ferramentas trocam de fase.
func _clear_infected() -> void:
	fx.marks.clear()
	_clear_fire()
	arena.vegetation.restore_burnt()
	_clear_mines()
	for z in get_tree().get_nodes_in_group("zombies"):
		z.remove_from_group("zombies")
		z.queue_free()

## Some com o chão que queima, as garrafas no ar e os estouros pendentes (troca de fase, loja e cena final).
func _clear_fire() -> void:
	fx.fire.clear()
	fx.burst.clear()
	arena.vegetation.settle_fire()
	for group in [GroundHazard.GROUP, Molotov.GROUP, Zombie.BURSTING_GROUP]:
		for n in get_tree().get_nodes_in_group(group):
			n.remove_from_group(group)
			n.queue_free()

func start_phase(n: int) -> void:
	_end_rescue()
	_clear_infected()
	_end_boss_fight()
	campaign.start(n)
	_rain_t = 0.0
	arena.lighting.set_hour(n)
	_set_flashlight(n)
	pending = campaign.take(campaign.stats()["start"])
	_spawn_cd = 1.5
	hud.show_phase_banner(START_BANNER_TIME)
	_save_record(record_now())

## A lanterna segue a tabela das horas (DayCycle): só acende à noite.
func _set_flashlight(phase: int) -> void:
	player.flashlight_on = DayCycle.hour(phase)["flashlight"]
	fx.smoke.night(player.flashlight_on) # a fumaça do cano escurece junto

# ---------------- boss ----------------

func _start_boss() -> void:
	_end_boss_fight()
	boss_fight = BossFight.new()
	world.add_child(boss_fight)
	boss_fight.boss_killed.connect(_on_boss_killed)
	boss_fight.fight_over.connect(_on_fight_over)
	boss_fight.start(self, Phases.boss_of(campaign.phase))

func _end_boss_fight() -> void:
	if boss_fight != null and is_instance_valid(boss_fight):
		boss_fight.free_now()
	boss_fight = null

## O boss caiu: conta como uma morte. Quem fecha a fase é o `fight_over` (ele caiu e não sobrou extra).
func _on_boss_killed() -> void:
	kills += 1

## A luta acabou: a fase fecha como no último infectado (menos se o soldado já morreu).
func _on_fight_over() -> void:
	if player.dead:
		return
	match campaign.on_boss_killed():
		"phase_done":
			_phase_done()
			if boss_fight != null:
				boss_fight.clear()
		"rescue":
			_start_rescue()

## "3b" no Jogar fase.bat: a fase com a horda já vencida, direto na luta, com a arma em que a vida do boss foi pensada.
## "3b2" (`two_guns`): o espaço comprado, essa arma na mão e a segunda no outro.
func start_boss_test(n: int, two_guns := false) -> void:
	start_phase(n)
	campaign.skip_to_boss()
	pending = 0
	var spec := BossFight.spec_of(Phases.boss_of(n))
	var guns: Array[String] = [spec.test_weapon]
	if two_guns:
		guns.append(spec.test_second)
	shop.extra_slot = two_guns
	shop.owned.assign(["rifle"])
	for id in guns:
		if not shop.owned.has(id):
			shop.owned.append(id)
	player.set_primaries(guns, spec.test_weapon)
	_start_boss()

## "7r" no Jogar fase.bat: a fase 7 com a horda vencida, direto no resgate, com a bullpup grande e a pistola nível 2.
func start_rescue_test(corner := -1) -> void:
	start_phase(Phases.count())
	arena.lighting.apply(_dry_dawn()) # no jogo a chuva já parou há muito quando o resgate chega
	campaign.skip_to_rescue()
	shop.owned.assign(["rifle", ReiDosEsporos.TEST_WEAPON])
	player.give_primary(ReiDosEsporos.TEST_WEAPON)
	player.pistol_level = 2
	_start_rescue(corner)

## Caiu o último da fase: paga, avisa e começa a esperar a loja.
func _phase_done() -> void:
	pending = 0
	_pick_up_mines()
	player.refill_for_phase()
	var finished := campaign.phase - 1
	shop_reward = shop.earn(finished)
	hud.notify(Shop.phase_done_text(finished, shop_reward), Shop.MAX_WAIT)
	hud.show_phase_banner(0.0) # a fita mostra a fase que acabou completa, sem faixa por cima
	_save_record(campaign.phase)
	_shop_wait = 0.0

# ---------------- resgate ----------------

## Os 250 da fase 7 caíram: começa a corrida de 60 s. A vida não enche; munição e granadas sim.
func _start_rescue(corner := -1) -> void:
	pending = campaign.take(RescueRules.START_CALL)
	player.top_up(RescueRules.MIN_GRENADES)
	player.sprint_speed = RescueRules.SPRINT
	_set_flashlight(Phases.count()) # o resgate amanhece: apagada
	var h := _dry_dawn()
	h["lamps"] = 0.0
	arena.lighting.go_to(h, RescueRules.LIGHTS_OFF_TIME)
	hud.notify(RescueRules.START_MESSAGE, RescueRules.START_MESSAGE_TIME)
	if corner < 0:
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		corner = RescueRules.pick_corner(rng, player.global_position)
	rescue = Rescue.new()
	world.add_child(rescue)
	rescue.start(self, corner)
	rescue.door_reached.connect(start_ending)

## A hora da última fase sem chuva. A tabela do DayCycle é const: só se escreve numa cópia.
func _dry_dawn() -> Dictionary:
	var h := DayCycle.hour(Phases.count()).duplicate()
	h["rain"] = 0.0
	return h

## Na luta da última fase a chuva começa forte e, passado um tempo de jogo, enfraquece até parar.
func _tick_rain(delta: float) -> void:
	if campaign.phase != Phases.count() or campaign.state != "fight" or _rain_t >= RAIN_HOLD_TIME:
		return
	_rain_t += delta
	if _rain_t >= RAIN_HOLD_TIME:
		arena.lighting.rain.sound.drain(RAIN_FADE_TIME)
		arena.lighting.go_to(_dry_dawn(), RAIN_FADE_TIME)

## Desfaz o que o resgate mudou; toda troca de fase chama isto primeiro.
func _end_rescue() -> void:
	if final_scene != null:
		final_scene.free_now()
		final_scene = null
	in_ending = false
	if rescue != null:
		rescue.free_now()
		rescue = null
	player.sprint_speed = Player.SPRINT_SPEED
	player.untouchable = false

## O soldado chegou à porta: a cena final assume o jogo.
func start_ending() -> void:
	if in_ending or rescue == null:
		return
	campaign.start_ending()
	_clear_fire()
	_clear_mines()
	in_ending = true
	arena.lighting.rain.sound.reset() # a cena final não tem chuva nem gotejar
	hud.visible = false
	player.controls_locked = true
	player.untouchable = true
	rescue.hand_over()
	final_scene = FinalScene.new()
	world.add_child(final_scene)
	final_scene.start(self, rescue)

## "VOCÊ FOI RESGATADO": a campanha acabou (o recorde, o mouse e o jogo parado).
func finish_campaign() -> void:
	pending = 0
	campaign.finish()
	_save_record(Phases.count() + 1)
	player.controls_locked = true
	_release_lock = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

# ---------------- loja ----------------

## Abre depois do último infectado, quando a metade rastejando da granada some.
func _tick_shop_wait(delta: float) -> void:
	if _shop_wait < 0.0:
		return
	_shop_wait += delta
	if boss_fight != null and boss_fight.boss_falling(): # caindo, faltam SHOP_AFTER_FALL depois do chão
		_shop_wait = minf(_shop_wait, Shop.MIN_WAIT - SHOP_AFTER_FALL)
	if Shop.ready_to_open(_shop_wait, get_tree().get_nodes_in_group("crawlers").size()):
		open_shop()

func open_shop() -> void:
	_shop_wait = -1.0
	shop_open = true
	fx.smoke.cut()
	_clear_fire()
	_pick_up_mines()
	player.cancel_gear()
	shop.stow(player.gear, player.gear_count)
	player.gear = ""
	player.gear_count = 0
	Checkpoint.save(campaign.phase, self) # é para cá que se volta se morrer na fase seguinte a esta
	player.refill_ammo() # o que se gastou na espera volta
	# espaço comprado e ainda vazio: as compras já vão para ele
	shop.slot = 1 if shop.extra_slot and player.primaries.size() < Player.MAX_PRIMARIES else 0
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	shop_opened.emit()

## PRÓXIMA FASE: fecha a loja e começa a contagem.
func close_shop() -> void:
	if not shop_open:
		return
	shop_open = false
	player.gear_count = shop.hand_out()
	player.gear = shop.carried if player.gear_count > 0 else ""
	_rain_t = 0.0
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	campaign.leave_shop()
	arena.lighting.go_to_hour(campaign.phase, Campaign.BREAK_TIME) # o dia passa durante a contagem
	hud.clear_notice()
	hud.show_phase_banner(Campaign.BREAK_TIME)
	if record_enabled and best_phase > 0 and campaign.phase == best_phase + 1:
		hud.notify("NOVO RECORDE")
	player.controls_locked = true # o clique em PRÓXIMA FASE não vira tiro
	_release_lock = true
	_close_lock = CLOSE_LOCK
	sfx.play("click")
	shop_closed.emit()

func shop_buy(id: String) -> bool:
	if player.primaries.has(id) or not shop.buy(id, campaign.phase):
		return false
	player.give_primary(id, shop.slot)
	sfx.play("pickup")
	shop_changed.emit()
	return true

func shop_equip(id: String) -> bool:
	if not shop.owned.has(id) or player.primaries.has(id):
		return false
	player.give_primary(id, shop.slot)
	sfx.play("click")
	shop_changed.emit()
	return true

func shop_buy_slot() -> bool:
	if not shop.buy_slot(campaign.phase):
		return false
	sfx.play("pickup")
	shop_changed.emit()
	return true

## Escolhe o espaço (0 ou 1) que as compras trocam.
func shop_pick_slot(i: int) -> bool:
	var count := Player.MAX_PRIMARIES if shop.extra_slot else 1
	if i < 0 or i >= count or i == shop.slot:
		return false
	shop.slot = i
	sfx.play("click")
	shop_changed.emit()
	return true

func shop_upgrade_pistol() -> bool:
	if not shop.pay_pistol_upgrade(player.pistol_level, campaign.phase):
		return false
	player.pistol_level += 1
	sfx.play("pickup")
	shop_changed.emit()
	return true

## Molotov, mina ou colete.
func shop_buy_gear(id: String) -> bool:
	var have: float = player.armor if id == Shop.VEST else float(shop.stock.get(id, 0))
	if not shop.pay_gear(id, have, campaign.phase):
		return false
	if id == Shop.VEST:
		player.armor = Shop.GEAR[id]["max"]
	sfx.play("pickup")
	shop_changed.emit()
	return true

func shop_carry_gear(id: String) -> bool:
	if not shop.carry(id):
		return false
	sfx.play("click")
	shop_changed.emit()
	return true

## Teste pelo Jogar fase.bat: começa na loja de antes da fase n, com o dinheiro das anteriores.
func start_at_shop(n: int) -> void:
	_end_rescue()
	_clear_infected()
	_end_boss_fight()
	campaign.start(n)
	arena.lighting.set_hour(n - 1) # a hora da fase que "acabou"
	_set_flashlight(n - 1)
	campaign.enter_shop()
	pending = 0
	shop.money = Shop.dev_money(n)
	shop_reward = 0
	_shop_wait = Shop.MIN_WAIT # abre no primeiro quadro, pelo caminho de sempre

## Depois de uma morte: a loja antes da fase n, com o que se tinha lá; a fase 1 não tem loja antes.
func _resume(n: int) -> void:
	if n < 2:
		start_phase(1)
		return
	start_at_shop(n)
	Checkpoint.restore(n, self)

# ---------------- loop ----------------

func infected_count() -> int:
	return alive_count() + pending

func _process(delta: float) -> void:
	Engine.max_fps = GraphicsSettings.fps_limit(get_tree().paused) # a placa folga o resto de cada quadro
	_close_lock = maxf(0.0, _close_lock - delta)
	if _release_lock and _close_lock == 0.0 and not in_intro and not _actions_held():
		player.controls_locked = false
		_release_lock = false
	if in_menu:
		return # o menu responde sozinho; a câmera fica parada e nada nasce
	# Esc que pulou a abertura neste mesmo quadro não pausa
	var won := campaign.state == "won"
	if in_ending: # a cena final: só o Enter, e só depois da dica
		if won and final_scene != null and final_scene.enter_ready() and Input.is_action_just_pressed("restart"):
			Engine.time_scale = 1.0
			get_tree().paused = false
			MainMenu.done = false # depois da vitória volta o menu
			get_tree().reload_current_scene()
		return
	if Input.is_action_just_pressed("pause") and not player.dead and not won and not in_intro and not shop_open and Engine.get_process_frames() != _intro_end_frame:
		get_tree().paused = not get_tree().paused
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if get_tree().paused else Input.MOUSE_MODE_HIDDEN
	if (player.dead or won) and Input.is_action_just_pressed("restart"):
		if player.dead: # volta uma fase (depois da vitória é partida nova)
			Checkpoint.pending = Checkpoint.retry_phase(campaign.phase)
		else:
			MainMenu.done = false
		get_tree().paused = false
		get_tree().reload_current_scene()
		return
	if get_tree().paused:
		return
	if in_intro:
		return # a abertura cuida da câmera; nada nasce e a mira fica parada

	if not player.dead:
		if campaign.tick(delta) == "fight": # acabou a pausa entre fases
			_set_flashlight(campaign.phase)
			pending = campaign.take(campaign.stats()["start"])
			_spawn_cd = 0.5
		_tick_shop_wait(delta)
		_tick_rain(delta)

	# mira: projeta o mouse num plano na altura da arma
	if auto_aim != null:
		player.aim_point = auto_aim
	else:
		var mouse := get_viewport().get_mouse_position()
		var o := cam.project_ray_origin(mouse)
		var n := cam.project_ray_normal(mouse)
		if absf(n.y) > 0.001:
			var tt := (Player.GUN_HEIGHT - o.y) / n.y
			if tt > 0.0:
				player.aim_point = o + n * tt

	# câmera seguindo com um pouco de antecipação na direção da mira
	var lead := player.aim_point - player.global_position
	lead.y = 0.0
	lead = lead.limit_length(4.0) * 0.3
	var target := player.global_position + lead
	_cam_pos = _cam_pos.lerp(target, 1.0 - exp(-delta * 6.0))
	_trauma = max(0.0, _trauma - delta * 1.8)
	var s := _trauma * _trauma
	var off := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * s * 0.6
	cam.global_position = _cam_pos + CAM_OFFSET + off
	cam.look_at(_cam_pos + off * 0.5)
	_update_listener()

	# horda
	_spawn_cd -= delta
	var alive_cap := mini(MAX_ALIVE, campaign.stats()["alive"])
	if (campaign.state == "fight" or campaign.state == "rescue") and pending > 0 and _spawn_cd <= 0.0 and not player.dead and alive_count() < alive_cap:
		_spawn_zombie()
		pending -= 1
		_spawn_cd = 0.12 if pending > 6 else 0.35

func _update_listener() -> void:
	listener.global_position = player.global_position + Vector3(0, 1.6, 0)
	listener.global_basis = cam.global_basis

func shake(amount: float) -> void:
	_trauma = min(1.0, _trauma + amount)

## Aviso de caixa pega. Na espera da loja não troca o aviso da fase e do dinheiro.
func notify(t: String) -> void:
	if _shop_wait < 0.0:
		hud.notify(t)

func alive_count() -> int:
	return get_tree().get_nodes_in_group("zombies").size()

# ---------------- zumbis ----------------

## O ponto está fora da tela (os pés e a cabeça)? É assim que o SpawnPicker sabe onde ninguém vê o infectado nascer.
func _is_hidden(p: Vector3) -> bool:
	return SpawnPicker.hidden(cam, p)

## Nasce perto da boca de um túnel, fora da tela, e a boca geme (a regra toda é do SpawnPicker).
func _spawn_zombie() -> void:
	var spot := SpawnPicker.pick(_spawn_rng, player.global_position, _is_hidden, player.velocity)
	var z := _make_zombie(spot["pos"], _roll_burster())
	z.killed.connect(_on_zombie_killed)
	if spot["tunnel"] >= 0:
		arena.tunnels[spot["tunnel"]].try_groan(sfx)

## Este que vai nascer é um estourador? Só a horda sorteia (nem extras do Rei, nem cena final).
func _roll_burster() -> bool:
	if _burster_rng.randf() >= campaign.stats().get("burster", 0.0):
		return false
	var alive := get_tree().get_nodes_in_group("zombies").filter(func(z: Zombie) -> bool: return z.burster)
	return alive.size() < Zombie.MAX_BURSTERS

## Um infectado da força da fase, saindo do chão em `pos` (a ordem dos sorteios é a de sempre).
func _make_zombie(pos: Vector3, burster := false) -> Zombie:
	var z := Zombie.new()
	z.setup_phase(self, player, campaign.stats())
	if burster:
		z.make_burster(campaign.stats()["walk_bonus"])
	z.position = pos
	z.rotation.y = randf() * TAU
	zombies_node.add_child(z)
	fx.dirt_burst(pos)
	sfx.play_at("zombie_rise", pos, -12.0)
	return z

## Extra da luta do boss: infectado igual aos outros, fora da conta da fase (a horda é a do boss).
func spawn_extra(pos: Vector3) -> Zombie:
	var z := _make_zombie(pos)
	z.add_to_group(BossFight.EXTRA_GROUP)
	z.killed.connect(_on_extra_killed)
	return z

## O extra caiu: entra em kills e pode soltar munição, mas não anda a fase nem a fita.
func _on_extra_killed(z: Zombie) -> void:
	kills += 1
	if not player.dead:
		_roll_drop(z.global_position, false)
	if boss_fight != null and is_instance_valid(boss_fight):
		boss_fight.on_extra_killed() # o último extra com o boss já caído fecha a luta (mesmo com o soldado morto)

func _on_zombie_killed(z: Zombie) -> void:
	# as mortes do atirador do helicóptero e quem se estoura sozinho não contam nas MORTES
	if z.last_hit_by != DoorGunner.SOURCE and z.last_hit_by != Zombie.SELF_BURST:
		kills += 1
	if player.dead: # granada que ainda estava no ar: a campanha não anda depois da morte
		return
	var ev := campaign.on_kill()
	if ev != "": # o número pula em todo kill que conta, inclusive o último da fase
		hud.on_kill()
	match ev:
		"kill":
			pending += campaign.take(2)
			_roll_drop(z.global_position)
		"boss": # o último caiu: quem fecha a fase é o boss
			pending = 0
			_start_boss()
		"phase_done":
			_phase_done()
		"rescue": # o 250º: começa o resgate
			_roll_drop(z.global_position)
			_start_rescue()
		"rescue_kill":
			pending += campaign.take(RescueRules.PER_KILL)
			_roll_drop(z.global_position)

func _roll_drop(pos: Vector3, allow_grenade := true) -> void:
	var r := randf()
	if r < 0.16 and player.needs_ammo():
		_drop("ammo", pos)
	elif r < 0.22 and allow_grenade and player.grenades < Player.MAX_GRENADES:
		_drop("grenade", pos)

func _drop(kind: String, pos: Vector3) -> void:
	var p := Pickup.new()
	p.kind = kind
	p.main = self
	p.player = player
	p.position = Vector3(pos.x, 0, pos.z)
	world.add_child(p)

# ---------------- granada ----------------

func spawn_grenade(pos: Vector3, vel: Vector3) -> void:
	var g := Grenade.new()
	g.main = self
	g.position = pos
	g.linear_velocity = vel
	world.add_child(g)

func spawn_molotov(pos: Vector3, vel: Vector3) -> void:
	var m := Molotov.new()
	m.main = self
	m.position = pos
	m.linear_velocity = vel
	world.add_child(m)

## A garrafa quebrou no chão: o fogo abre ali.
func break_molotov(pos: Vector3) -> void:
	var at := Vector3(pos.x, 0.0, pos.z)
	sfx.play_at("molotov_break", at, 2.0, 0.06)
	arena.vegetation.burn_circle(at, Molotov.FIRE_RADIUS)
	var pool := GroundHazard.new()
	pool.position = at
	pool.setup(self, Molotov.FIRE_RADIUS, Molotov.FIRE_LIFE, Molotov.FIRE_INFECTED_DPS, Molotov.FIRE_BOSS_DPS,
		Molotov.FIRE_SOLDIER_DPS, Molotov.FIRE_AFTERBURN)
	world.add_child(pool)
	if sfx.has_sound("fire_loop"): # a gravação ainda vai chegar
		fx.fire.loop = sfx.pick("fire_loop")
	fx.fire.add_pool(at, Molotov.FIRE_RADIUS, Molotov.FIRE_LIFE)
	fx.scorch(at, Molotov.FIRE_RADIUS * 2.0 + 0.4)

## O estourador estourou em `pos`: fere só o soldado e deixa uma nuvem que o queima. Nenhum infectado sofre.
func spore_burst(pos: Vector3) -> void:
	var at := Vector3(pos.x, 0.0, pos.z)
	fx.burst.spawn(at)
	fx.blood_pool(at, 2.4, 1.5)
	if sfx.has_sound("burster_pop"): # a gravação ainda vai chegar
		sfx.play_at("burster_pop", at, 2.0)
	var d := Vector2(at.x - player.global_position.x, at.z - player.global_position.z).length()
	shake(clamp(0.6 - d / 20.0, 0.1, 0.5))
	# fase vencida (a loja a caminho ou aberta), cena final ou vitória: só o que se vê
	if shop_open or in_ending or campaign.state in ["shop", "ending", "won"]:
		return
	var cloud := GroundHazard.new()
	cloud.position = at
	cloud.setup(self, BURST_CLOUD_RADIUS, BURST_CLOUD_LIFE, 0.0, 0.0, BURST_CLOUD_DPS, 0.0)
	world.add_child(cloud)
	if d < BURST_RADIUS:
		player.take_damage(BURST_DAMAGE * (1.0 - d / BURST_RADIUS))

## Há lugar para uma mina em `at`? Dentro da arena, fora das peças e dos poços.
func can_place_mine(at: Vector3) -> bool:
	var edge := ArenaLayout.HALF_SIZE - 0.2
	return absf(at.x) < edge and absf(at.z) < edge and not ArenaLayout.is_blocked(at, MineModel.DIAMETER / 2.0)

func place_mine(at: Vector3) -> void:
	var m := Mine.new()
	m.main = self
	m.position = Vector3(at.x, 0.0, at.z)
	world.add_child(m)

## Some com as minas sem explodir (troca de fase e cena final).
func _clear_mines() -> void:
	for m in get_tree().get_nodes_in_group(Mine.GROUP):
		m.remove_from_group(Mine.GROUP)
		m.queue_free()

## Fim da fase: o que ficou no chão volta para o soldado.
func _pick_up_mines() -> void:
	player.gear_count += get_tree().get_nodes_in_group(Mine.GROUP).size()
	_clear_mines()

## Explosão de granada ou de mina (`boss_share`: quanto dela o boss leva; abaixo de 1 não o interrompe).
func explode(pos: Vector3, boss_share := 1.0) -> void:
	fx.explosion(pos)
	sfx.play("explosion", 0.0, 0.1)
	var d_player := pos.distance_to(player.global_position)
	shake(clamp(1.1 - d_player / 25.0, 0.3, 1.0))
	for group in ["zombies", "bosses"]:
		for body in get_tree().get_nodes_in_group(group):
			_blast(body, pos, boss_share)
	if d_player < 4.0 and not player.dead and campaign.state != "won": # depois de ganhar, nada tira a vitória
		player.take_damage(45.0 * (1.0 - d_player / 4.0))

## A explosão num infectado ou num boss: mais dano e empurrão quanto mais perto.
func _blast(body: Node3D, pos: Vector3, boss_share: float) -> void:
	var d := body.global_position.distance_to(pos)
	if d >= BLAST_RADIUS:
		return
	var k := 1.0 - d / BLAST_RADIUS
	var push := body.global_position - pos
	push.y = 0.0
	var amount := 70.0 + 200.0 * k
	var shove := push.normalized() * (2.0 + 9.0 * k)
	if body is Boss:
		body.explode_damage(amount * boss_share, shove, boss_share >= 1.0)
	else:
		body.explode_damage(amount, shove)

# ---------------- fim de jogo ----------------

func _on_player_died() -> void:
	fx.smoke.cut() # a arma do caído para de soltar fumaça
	fx.marks.clear()
	arena.lighting.rain.sound.hush()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

# ---------------- recorde (fase mais longe) ----------------

## Recorde contando esta partida.
func hint_best() -> int:
	return 0 if dev_run else best_phase # testando uma fase não há recorde a passar

func record_now() -> int:
	if not record_enabled:
		return best_phase
	if campaign.state == "won":
		return Phases.count() + 1
	return maxi(best_phase, campaign.phase)

## Valor do arquivo; arquivo ausente ou com lixo vale 0.
func _read_record() -> int:
	if not FileAccess.file_exists(best_path):
		return 0
	var t := FileAccess.get_file_as_string(best_path).strip_edges()
	if not t.is_valid_int():
		return 0
	var v := t.to_int()
	return v if v >= 0 and v <= Phases.count() + 1 else 0

func _load_best() -> void:
	best_phase = _read_record()

func _save_record(v: int) -> void:
	if not record_enabled or v <= _read_record():
		return
	var f := FileAccess.open(best_path, FileAccess.WRITE)
	if f:
		f.store_string(str(v))
