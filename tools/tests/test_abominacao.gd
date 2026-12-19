extends "res://tools/tests/test_base.gd"
## O Abominação sozinho na arena: regras, corpo, investida, soco, dano, morte e o caminho até o soldado.
## Rodar com: --fixed-fps 60

const DT := 1.0 / 60.0
const SCRIPT := "res://scripts/boss/abominacao.gd"

var main: Node
var p: Player
var boss_script: GDScript
var hits: Array[float] = []

func _initialize() -> void:
	await process_frame
	root.size = Vector2i(1600, 900) # sem janela a tela é um quadradinho: o "está na tela" precisa do formato de verdade
	main = load("res://scenes/main.tscn").instantiate()
	main.best_path = "user://teste_abominacao.txt" # nunca o recorde de verdade
	root.add_child(main)
	p = main.player
	p.hurt.connect(func(amount: float) -> void: hits.append(amount))
	main.pending = 0
	for z in get_nodes_in_group("zombies"):
		z.remove_from_group("zombies")
		z.queue_free()
	await _frames(30)
	if not ResourceLoader.exists(SCRIPT):
		check(false, "existe o " + SCRIPT)
		finish()
		return
	boss_script = load(SCRIPT)
	_test_rules()
	await _test_body_and_bullets()
	await _test_bullet_from_inside()
	await _test_rise_is_immune()
	await _test_charge_hits_once()
	await _test_charge_into_obstacle()
	await _test_charge_into_nothing()
	await _test_far_runs_before_charging()
	_test_balance_pins()
	await _test_chase_speed()
	await _test_catches_a_walking_soldier()
	await _test_charge_frequency()
	await _test_punch()
	await _test_grenade_and_bullets()
	await _test_dies_once()
	await _test_reaches_behind_obstacles()
	await _test_dead_soldier()
	await _test_wall_stops_claws()
	await _test_rise_throws_soldier_off()
	await _test_dies_on_the_310th_shot()
	finish()

# ---------------- apoio ----------------

func _frames(n: int) -> void:
	for i in n:
		await physics_frame

## Um boss novo (os antigos somem na hora) e o soldado inteiro, parado em `player_at`.
func _spawn(at: Vector3, player_at := Vector3.ZERO, walking := true) -> CharacterBody3D:
	for old in main.world.get_children():
		if old.get_script() == boss_script:
			old.free()
	p.dead = false
	TestImmortal.set_on(p, false)
	p.health = 100.0
	p.state = "aim"
	p.global_position = player_at
	p.velocity = Vector3.ZERO
	p._push = Vector3.ZERO
	main._cam_pos = player_at
	await _frames(3)
	var b: CharacterBody3D = boss_script.new()
	b.setup(main, p)
	b.position = at # antes de entrar na cena: nascer em cima do soldado arrastaria ele junto
	main.world.add_child(b)
	if walking:
		b.start_walking()
	hits.clear()
	return b

## Espera o boss chegar ao estado; devolve quantos quadros levou (-1 se não chegou).
func _until(b: CharacterBody3D, wanted: String, seconds: float) -> int:
	for i in int(seconds / DT):
		if b.state == wanted:
			return i
		await physics_frame
	return -1

func _flat(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()

# ---------------- testes ----------------

func _test_rules() -> void:
	var s := boss_script
	check(s.wants_charge(6.0, true, 0.0), "investe a 6 m, visível e descansado")
	for c in [[s.CHARGE_MIN_DIST - 0.5, true, 0.0], [s.CHARGE_MAX_DIST + 0.5, true, 0.0], [6.0, false, 0.0], [6.0, true, 0.5]]:
		check(not s.wants_charge(c[0], c[1], c[2]), "não investe com %s" % str(c))
	check(s.keeps_running(false, 10.5, true), "corre quando fica a mais de 10 m")
	check(s.keeps_running(false, 9.0, false), "corre quando sai da tela")
	check(s.keeps_running(true, 9.0, true), "correndo, só para a 8 m")
	check(not s.keeps_running(true, 7.5, true), "parou de correr a 7,5 m")
	check(not s.keeps_running(false, 9.0, true), "andando a 9 m continua andando")
	check(s.damage_factor(false, false) == 1.0 and s.damage_factor(false, true) == 2.0, "tiro dobra no tonto")
	check(s.damage_factor(true, false) == 4.0 and s.damage_factor(true, true) == 8.0, "granada vale 4 (8 no tonto)")
	var dir := Vector3.RIGHT
	var right := dir.cross(Vector3.UP)
	for side in [1.0, -1.0]:
		var push: Vector3 = s.push_direction(dir, Vector3.ZERO, Vector3(5, 0, 0) + right * side * 0.5)
		check(is_zero_approx(push.y) and is_equal_approx(push.length(), 1.0), "empurrão é no chão e tem tamanho 1")
		check(push.dot(dir) > 0.0 and push.dot(right) * side > 0.0, "empurra para a frente e para o lado em que o soldado está (%d)" % int(side))

func _test_body_and_bullets() -> void:
	var b := await _spawn(Vector3(7, 0, 0))
	b.charge_cd = 100.0
	check(b.collision_layer == 4, "o corpo fica na camada dos infectados (as balas acertam)")
	check(b.is_in_group("bosses") and not b.is_in_group("zombies") and main.alive_count() == 0, "é boss, não conta como infectado")
	await _frames(2)
	var from := p.global_position + Vector3(0, 1.2, 0)
	var q := PhysicsRayQueryParameters3D.create(from, b.global_position + Vector3(0, 1.2, 0), 1 | 4)
	q.exclude = [p.get_rid()]
	var hit := p.get_world_3d().direct_space_state.intersect_ray(q)
	check(not hit.is_empty() and hit["collider"] == b, "o raio do tiro acerta o boss")
	var hp: float = b.hp
	b.take_damage(34.0, Vector3.RIGHT, b.global_position, 1.6)
	check(is_equal_approx(b.hp, hp - 34.0), "o tiro tira o dano da arma")

## Na investida ele passa por dentro do soldado: o tiro que sai de dentro do corpo dele também acerta.
func _test_bullet_from_inside() -> void:
	var b := await _spawn(Vector3(7, 0, 0))
	b.charge_cd = 100.0
	b.set_physics_process(false)
	b.global_position = p.global_position + Vector3(0.3, 0, 0)
	await _frames(2)
	var found := {}
	var inside := b.global_position + Vector3(-0.3, 1.35, 0) # o soldado dentro do corpo dele
	p._cast(Weapons.TABLE[p.weapon], inside, Vector3.RIGHT, inside, false, found)
	check(found.has(b), "com o boss por cima do soldado, o tiro acerta")

## Subindo ele não leva dano nem segura bala; depois termina o rugido parado, já levando dano, e anda.
func _test_rise_is_immune() -> void:
	var b := await _spawn(Vector3(7, 0, 0), Vector3.ZERO, false)
	check(b.state == "rise" and b.collision_layer == 0, "nasce subindo, sem colisão")
	check(b.model.position.y < -2.0, "começa enterrado")
	b.explode_damage(270.0, Vector3.ZERO)
	b.take_damage(34.0, Vector3.RIGHT, b.global_position, 0.0)
	check(b.hp == boss_script.MAX_HP, "subindo não leva dano")
	var q := PhysicsRayQueryParameters3D.create(p.global_position + Vector3(0, 1.2, 0), b.global_position + Vector3(0, 1.2, 0), 1 | 4)
	q.exclude = [p.get_rid()]
	var hit := p.get_world_3d().direct_space_state.intersect_ray(q)
	check(hit.is_empty() or hit["collider"] != b, "o tiro passa por ele enquanto sobe")
	var rise := await _until(b, "arrive", 4.0)
	check(absf(rise * DT - boss_script.RISE_TIME) <= 0.1, "sobe em 2 s (%.2f)" % (rise * DT))
	check(absf(b.model.position.y) < 0.001 and b.collision_layer == 4, "no chão e com colisão")
	check(is_equal_approx(b.global_position.x, 7.0), "não andou enquanto subia")
	b.take_damage(34.0, Vector3.RIGHT, b.global_position, 0.0)
	check(is_equal_approx(b.hp, boss_script.MAX_HP - 34.0), "terminando o rugido já leva dano")
	check(await _until(b, "walk", 6.0) >= 0, "depois do rugido sai andando")

func _test_charge_hits_once() -> void:
	var b := await _spawn(Vector3(7, 0, 0))
	b.charge_cd = 0.0
	check(await _until(b, "warn", 0.5) >= 0, "a 7 m, visível, ele avisa")
	var warn := await _until(b, "charge", 2.0)
	check(absf(warn * DT - 1.0) <= 2.0 * DT, "o aviso dura 1 s (%.2f)" % (warn * DT))
	check(b.collision_mask == 1, "na investida o soldado não segura ele")
	var hit_at := Vector3.INF
	var moved := 0.0
	var frames_after := 0
	for i in 180:
		await physics_frame
		if hit_at == Vector3.INF and not hits.is_empty():
			hit_at = p.global_position
		elif hit_at != Vector3.INF:
			frames_after += 1
			if frames_after <= 90:
				moved = _flat(p.global_position - hit_at)
	check(hits.size() == 1 and hits[0] == 65.0, "uma investida tira 65, uma vez só (%s)" % str(hits))
	check(moved > 3.0, "e empurra o soldado longe (%.2f m)" % moved)
	check(b.state == "walk" or b.state == "run" or b.state == "punch", "acabou a investida e já voltou atrás dele (%s)" % b.state)
	check(b.collision_mask == 3, "e volta a não atravessar o soldado")

func _test_charge_into_obstacle() -> void:
	var car: Dictionary = ArenaLayout.OBSTACLES[0]
	var at: Vector3 = car["pos"]
	var b := await _spawn(at + Vector3(4.5, 0, 0), at + Vector3(-4.5, 0, 0))
	b.charge_cd = 0.0
	check(await _until(b, "charge", 3.0) >= 0, "investe com o obstáculo no meio")
	var inside := false
	var dazed := -1
	for i in 120:
		await physics_frame
		inside = inside or ArenaLayout.in_footprint(car, b.global_position, 0.0)
		if b.state == "dazed":
			dazed = i
			break
	check(dazed >= 0 and not inside, "bate no obstáculo, fica tonto e não atravessa")
	if dazed < 0:
		return
	check(b.is_dazed(), "is_dazed avisa que está tonto")
	var hp: float = b.hp
	b.take_damage(100.0, Vector3.LEFT, b.global_position, 0.0)
	check(is_equal_approx(hp - b.hp, 200.0), "tonto, o dano vale o dobro (%.0f)" % (hp - b.hp))
	var n := 0
	while b.state == "dazed" and n < 300:
		await physics_frame
		n += 1
	check(absf(n * DT - 2.0) <= 2.0 * DT, "fica tonto 2 s (%.2f)" % (n * DT))
	check(hits.is_empty(), "o soldado atrás do obstáculo não apanhou")

func _test_charge_into_nothing() -> void:
	var b := await _spawn(Vector3(12, 0, 0), Vector3(5, 0, 0))
	var clear := true
	for i in 37:
		clear = clear and not ArenaLayout.is_blocked(Vector3(12.0 - i * 0.5, 0, 0), 0.7)
	check(clear, "o caminho do teste está livre")
	b.charge_cd = 0.0
	check(await _until(b, "warn", 0.5) >= 0, "avisa")
	await _frames(62)
	p.global_position = Vector3(5, 0, 9) # saiu da frente depois da direção travar
	var start := b.global_position
	var braked := false
	for i in 200:
		await physics_frame
		braked = braked or b.state == "brake"
		if b.state == "walk" or b.state == "run":
			break
	var dist := _flat(b.global_position - start)
	check(braked and (b.state == "walk" or b.state == "run"), "sem bater em nada, freia e volta")
	var brake_reach: float = boss_script.CHARGE_SPEED * boss_script.BRAKE_TIME / 2.0
	check(dist > 12.0 and dist <= boss_script.CHARGE_LENGTH + brake_reach + 0.4, "anda no máximo 16 m mais o freio (%.1f)" % dist)
	check(hits.is_empty() and b.charge_cd >= boss_script.CHARGE_COOLDOWN_MIN - 0.1, "não pegou ninguém e vai esperar a próxima")

func _test_far_runs_before_charging() -> void:
	var b := await _spawn(Vector3(14, 0, 0))
	b.charge_cd = 0.0
	await _frames(2)
	check(b.state == "run", "longe e fora da tela, ele corre (%s)" % b.state)
	var from := b.global_position
	await _frames(30)
	var speed := _flat(b.global_position - from) / 0.5
	check(absf(speed - boss_script.RUN_SPEED) <= 0.3, "correndo a %.1f m/s (%.2f)" % [boss_script.RUN_SPEED, speed])
	var at_warn := -1.0
	for i in 240:
		await physics_frame
		if b.state == "warn":
			at_warn = _flat(b.global_position - p.global_position)
			break
	check(at_warn > 0.0 and at_warn <= boss_script.CHARGE_MAX_DIST, "só avisa a até %.0f m (%.1f)" % [boss_script.CHARGE_MAX_DIST, at_warn])

## Os números do pedido do Lucas (18/12): ele é um boss sozinho, então alcança quem anda e investe seguido.
func _test_balance_pins() -> void:
	var s := boss_script
	check(s.CHASE_SPEED > Player.WALK_SPEED + 1.0, "perto e na tela ele é bem mais rápido que o soldado andando (%.1f)" % s.CHASE_SPEED)
	check(s.CHASE_SPEED < Player.SPRINT_SPEED and s.RUN_SPEED < Player.SPRINT_SPEED, "mas quem corre com Shift ainda escapa dele")
	check(s.RUN_SPEED >= s.CHASE_SPEED, "de longe ele não corre menos do que de perto")
	check(s.CHARGE_SPEED >= 11.0 and s.CHARGE_SPEED > Player.SPRINT_SPEED, "a investida é mais rápida que o soldado correndo (%.1f)" % s.CHARGE_SPEED)
	check(s.CHARGE_COOLDOWN_MIN >= 2.0 and s.CHARGE_COOLDOWN_MAX <= 4.5, "investe a cada 2 a 4,5 s (%.1f a %.1f)" % [s.CHARGE_COOLDOWN_MIN, s.CHARGE_COOLDOWN_MAX])
	check(s.CHARGE_MIN_DIST <= 3.0 and s.CHARGE_MAX_DIST >= 12.0, "investe de 3 a 12 m (%.1f a %.1f)" % [s.CHARGE_MIN_DIST, s.CHARGE_MAX_DIST])
	check(s.wants_charge(s.CHARGE_MIN_DIST - 0.5, true, 0.0) == false and s.wants_charge(s.CHARGE_MAX_DIST + 0.5, true, 0.0) == false, "fora da janela de distância ele não investe")

## Soldado parado a 7 m, na tela: ele chega nele na velocidade de perseguição, e não devagar.
func _test_chase_speed() -> void:
	var b := await _spawn(Vector3(7, 0, 0))
	b.charge_cd = 100.0
	await _frames(2)
	check(b.state == "walk" or b.state == "run", "persegue (%s)" % b.state)
	var from := b.global_position
	await _frames(20)
	var speed := _flat(b.global_position - from) / (20 * DT)
	check(absf(speed - boss_script.CHASE_SPEED) <= 0.3, "persegue a %.1f m/s (%.2f)" % [boss_script.CHASE_SPEED, speed])
	check(speed > Player.WALK_SPEED + 1.0, "e passa o soldado andando (%.2f > %.1f)" % [speed, Player.WALK_SPEED])

## Um trecho livre em linha reta para o soldado fugir andando: devolve o z da linha (ou INF se nenhum serve).
func _free_lane(x_from: float, x_to: float) -> float:
	for z in [0.0, 6.0, -6.0, 12.0, -12.0, 16.0, -16.0]:
		var clear := true
		var x := x_from
		while x <= x_to:
			clear = clear and not ArenaLayout.is_blocked(Vector3(x, 0, z), 1.2)
			x += 0.5
		if clear:
			return z
	return INF

## O soldado foge em linha reta, quadro a quadro, na velocidade dele: andando é alcançado; correndo com Shift escapa.
func _test_catches_a_walking_soldier() -> void:
	var lane := _free_lane(-20.0, 6.0)
	check(lane != INF, "existe uma pista livre para o teste de fuga")
	if lane == INF:
		return
	for run in [false, true]:
		var speed: float = Player.SPRINT_SPEED if run else Player.WALK_SPEED
		var b := await _spawn(Vector3(-18, 0, lane), Vector3(-12, 0, lane))
		b.charge_cd = 100.0
		var caught := -1.0
		var gap_start := _flat(b.global_position - p.global_position)
		var gap := gap_start
		var t := 0.0
		var limit := 2.0 if run else 4.0
		while t < limit:
			await physics_frame
			t += DT
			p.global_position += Vector3(speed * DT, 0, 0)
			main._cam_pos = p.global_position
			gap = _flat(b.global_position - p.global_position)
			if caught < 0.0 and (gap < boss_script.PUNCH_RANGE or b.state == "punch"):
				caught = t
		if run:
			check(caught < 0.0 and gap > gap_start, "correndo com Shift o soldado escapa (vão %.1f → %.1f m)" % [gap_start, gap])
		else:
			check(caught > 0.0, "andando a %.1f m/s o soldado é alcançado em %.1f s (vão %.1f → %.1f m)" % [speed, caught, gap_start, gap])

## Depois de cada investida ele espera pouco: de volta à perseguição até o próximo aviso passa no máximo o teto da espera.
## O soldado fica a 8 m (dentro da janela da investida e na tela), desvia de cada investida e volta para os 8 m.
func _test_charge_frequency() -> void:
	var b := await _spawn(Vector3(6, 0, 0))
	TestImmortal.set_on(p, true)
	b.charge_cd = 0.0
	var rests: Array[float] = []
	var last: String = b.state
	var rest_from := -1.0
	var t := 0.0
	var charges := 0
	while t < 40.0 and rests.size() < 3:
		await physics_frame
		t += DT
		var now: String = b.state
		if now == "charge" and last == "warn":
			charges += 1
			var side := Vector3(-b._dir.z, 0, b._dir.x) # sai da frente: ele investe no vazio
			p.global_position = b.global_position + side * 3.0
			main._cam_pos = p.global_position
		if (now == "walk" or now == "run") and (last == "brake" or last == "dazed"):
			rest_from = t
		if now == "walk" or now == "run":
			p.global_position = b.global_position + Vector3(-8.0 if b.global_position.x > 0.0 else 8.0, 0, 0)
			main._cam_pos = p.global_position
		if now == "warn" and last != "warn" and rest_from >= 0.0:
			rests.append(t - rest_from)
			rest_from = -1.0
		last = now
	check(rests.size() >= 2, "investiu várias vezes em 40 s (%d esperas, %d investidas)" % [rests.size(), charges])
	var worst := 0.0
	for r in rests:
		worst = maxf(worst, r)
	check(worst <= boss_script.CHARGE_COOLDOWN_MAX + 0.3, "espera entre investidas de no máximo %.1f s (pior %.2f)" % [boss_script.CHARGE_COOLDOWN_MAX, worst])

func _test_punch() -> void:
	var b := await _spawn(Vector3(1.8, 0, 0))
	check(await _until(b, "punch", 0.5) >= 0, "soldado a 1,8 m leva um tapa")
	var when := -1
	var starts := 1
	var last: String = b.state
	var pushed := 0.0
	for i in 90:
		await physics_frame
		if when < 0 and not hits.is_empty():
			when = i
		if b.state == "punch" and last != "punch":
			starts += 1
		last = b.state
		if when >= 0 and i == when + 20:
			pushed = _flat(p.global_position)
			p.global_position = Vector3.ZERO # volta para perto, para ver se ele soca cedo demais
	check(when >= 0 and when * DT >= 0.3 and when * DT <= 1.0, "o golpe cai entre 0,3 e 1,0 s (%.2f)" % (when * DT))
	check(hits == ([20.0] as Array[float]), "o soco tira 20 (%s)" % str(hits))
	check(pushed > 0.5, "e empurra (%.2f m)" % pushed)
	check(starts == 1, "não soca de novo antes de 1,5 s (%d)" % starts)
	check(await _until(b, "punch", 4.0) >= 0, "depois ele soca de novo")

func _test_grenade_and_bullets() -> void:
	var b := await _spawn(Vector3(7, 0, 0))
	b.charge_cd = 100.0
	await _frames(2)
	for i in 20:
		b.take_damage(34.0, Vector3.RIGHT, b.global_position, 1.6)
	check(b.state == "walk" and is_equal_approx(b.hp, boss_script.MAX_HP - 680.0), "tiro não faz cambalear (%s)" % b.state)
	var hp: float = b.hp
	b.explode_damage(270.0, Vector3(8, 0, 0))
	check(is_equal_approx(hp - b.hp, 1080.0), "a granada vale 4 vezes (%.0f)" % (hp - b.hp))
	check(b.state == "hurt", "e faz ele tremer")
	var n := 0
	while b.state == "hurt" and n < 100:
		await physics_frame
		n += 1
	check(absf(n * DT - boss_script.HURT_TIME) <= 2.0 * DT and b.state == "walk", "treme 0,7 s e volta a andar (%.2f)" % (n * DT))

func _test_dies_once() -> void:
	var b := await _spawn(Vector3(7, 0, 0))
	var count := [0]
	b.killed.connect(func(_boss) -> void: count[0] += 1)
	b.hp = 100.0
	b.explode_damage(270.0, Vector3.ZERO)
	b.explode_damage(270.0, Vector3.ZERO)
	b.take_damage(34.0, Vector3.RIGHT, b.global_position, 0.0)
	check(count[0] == 1 and b.state == "dead", "morre uma vez só (%d)" % count[0])
	check(b.collision_layer == 0 and not b.is_in_group("bosses") and b.is_falling(), "caindo: sem colisão e fora do grupo")
	var death: float = b.anim.get_animation(AbominacaoLook.anim_name("Death")).length
	var frames := 0
	var falling := 0
	var id := b.get_instance_id()
	while is_instance_id_valid(id) and frames < 1200:
		falling += int(b.is_falling())
		await physics_frame
		frames += 1
	check(absf(falling * DT - death) <= 0.2, "is_falling até a queda acabar (%.2f de %.2f)" % [falling * DT, death])
	var total: float = death + boss_script.DEATH_LIE_TIME + boss_script.SINK_TIME
	check(absf(frames * DT - total) <= 0.2, "deita, afunda e some (%.2f de %.2f s)" % [frames * DT, total])

## Com o soldado atrás de cada obstáculo, o boss dá a volta (ou bate e depois dá a volta) e chega.
func _test_reaches_behind_obstacles() -> void:
	for o in ArenaLayout.OBSTACLES:
		var center: Vector3 = o["pos"]
		var dir := Vector3.RIGHT if center.x < 8.0 else Vector3.LEFT
		var soldier := center
		while ArenaLayout.is_blocked(soldier, 0.45):
			soldier -= dir * 0.1
		var at := soldier + dir * 9.0
		while ArenaLayout.is_blocked(at, 0.8):
			at += dir * 0.2
		var b := await _spawn(at, soldier)
		TestImmortal.set_on(p, true)
		var best := 1e9
		for i in 1500:
			p.global_position = soldier
			p._push = Vector3.ZERO
			await physics_frame
			best = minf(best, _flat(b.global_position - soldier))
			if best < 3.0:
				break
		check(best < 3.0, "chega no soldado atrás de '%s' (ficou a %.1f m, %s)" % [o["id"], best, b.state])
	TestImmortal.set_on(p, false)

func _test_dead_soldier() -> void:
	var b := await _spawn(Vector3(7, 0, 0))
	b.charge_cd = 0.0
	await _frames(2)
	p.dead = true
	await _frames(1)
	check(b.state == "idle", "soldado morto: ele para (%s)" % b.state)
	var at := b.global_position
	await _frames(60)
	check(_flat(b.global_position - at) < 0.001 and b.state == "idle" and hits.is_empty(), "e não faz mais nada")
	p.dead = false

## Atrás da barreira de concreto (fina e alta) o tapa e a investida não pegam.
func _test_wall_stops_claws() -> void:
	var wall: Dictionary = {}
	for o in ArenaLayout.OBSTACLES:
		if o["id"] == "barreira":
			wall = o
	var center: Vector3 = wall["pos"]
	var n := Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(wall["rot_y"]))
	var b := await _spawn(center - n * 1.0, center + n * 0.65)
	b.charge_cd = 100.0
	await _frames(40)
	check(b.state != "punch" and hits.is_empty(), "com a barreira no meio ele não soca (%s, %s)" % [b.state, str(hits)])
	b = await _spawn(center - n * 6.0, center + n * 0.65)
	b.charge_cd = 0.0
	check(await _until(b, "charge", 3.0) >= 0, "investe contra a barreira")
	check(await _until(b, "dazed", 2.0) >= 0, "bate nela e fica tonto")
	await _frames(int(2.9 / DT)) # o tonto inteiro e o tempo de um tapa
	check(hits.is_empty(), "nem a investida nem o tapa atravessam a barreira (%s)" % str(hits))

## Ele nunca sobe por dentro do soldado: quem está em cima do buraco é jogado para o lado.
func _test_rise_throws_soldier_off() -> void:
	var at := Vector3(0, 0, -6)
	var b := await _spawn(at, at + Vector3(0.2, 0, 0), false)
	var gap: float = b.CAPSULE_RADIUS + b.PLAYER_RADIUS
	await _frames(20)
	check(b.state == "rise", "ainda está subindo (%s)" % b.state)
	check(_flat(p.global_position - b.global_position) >= gap - 0.05, "o soldado sai de cima do buraco (%.2f m)" % _flat(p.global_position - b.global_position))
	p.global_position = at + Vector3(0, 0, 0.3) # tenta voltar para cima
	await _frames(20)
	check(_flat(p.global_position - b.global_position) >= gap - 0.05, "e não volta enquanto ele sobe (%.2f m)" % _flat(p.global_position - b.global_position))

## Pedido do Lucas: morre no 310º tiro (a AK leva 330). A pistola bate igual à AK e tem munição sem fim.
func _test_dies_on_the_310th_shot() -> void:
	for gun in ["ak", "pistol"]:
		var b := await _spawn(Vector3(8, 0, 0))
		b.charge_cd = 100.0
		var dmg: float = Weapons.TABLE[gun]["dmg"]
		for i in 309:
			b.take_damage(dmg, Vector3.RIGHT, b.global_position, 0.0)
		check(b.state != "dead" and b.hp > 0.0, "%s: com 309 tiros ele ainda está de pé (vida %.0f)" % [gun, b.hp])
		b.take_damage(dmg, Vector3.RIGHT, b.global_position, 0.0)
		check(b.state == "dead", "%s: o 310º derruba" % gun)
