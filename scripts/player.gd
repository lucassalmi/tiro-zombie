class_name Player
extends CharacterBody3D
## Jogador: movimento, correr (arma no peito, sem atirar), deslizar,
## pistola + até duas armas principais, recarregar e granada.

signal died
signal hurt(amount: float)
signal fired
signal hit_enemy

const WALK_SPEED := 4.8
const BURN_FEEDBACK_INTERVAL := 0.6 # a queimadura avisa (dor e som) no máximo a cada tanto
const SPRINT_SPEED := 7.8
const SLIDE_SPEED := 12.0
const SLIDE_TIME := 0.8
const ACCEL := 45.0
const GUN_HEIGHT := 1.35
const BODY_RADIUS := 0.35
const PHASE_HEAL := 30.0 # vida extra na pausa entre fases
const PUSH_DECAY := 20.0 # m/s² que um empurrão perde (14 m/s levam uns 4,9 m)
const SHOT_RANGE := 70.0
const PELLET_JITTER := 0.3 # graus de tremor de cada bago no leque
const TRACED_PELLETS := [0, 4, 7] # só estes bagos deixam traço
const PUMP_ANIM := 0.42 # a bombeada depois do tiro (casa com o som: puxa perto de 0,18 s, volta perto de 0,38 s)
const PUMP_SOUND_AT := 0.08
const PUMP_VOLUME := -4.0
const RELOAD_VOLUME := -4.0
const DRY_FIRE_DB := -9.0 # gatilho com o pente vazio
const MAX_PRIMARIES := 2 # o segundo espaço se compra na loja
const MAX_GRENADES := 6
const STEP_SPRINT_DB := -21.0 # passo correndo com Shift (baixo a pedido do dono: pico uns 20 dB abaixo da M4)
const STEP_WALK_DB := -23.0 # passo andando
const STEP_PITCH := 0.06 # variação de tom entre um passo e outro
const STEP_MIN_GAP := 0.04 # s: os dois pés pousando no mesmo instante fazem um som só

const WEAPONS := Weapons.TABLE

var main: Node # main.gd (efeitos, sons, explosões)
## Camada de renderização do soldado (os zumbis ficam na camada de valor 2).
const PLAYER_RENDER_LAYER := 4
var rig: SoldierRig
var flashlight: SpotLight3D

var max_health := 100.0
var health := 100.0
var stamina := 100.0
var primaries: Array[String] = ["rifle"] # as principais levadas (1 ou 2); a pistola fica sempre
var primary := "rifle" # a principal na mão, ou a última que esteve nela
var pistol_level := 0 # melhorias compradas na loja (Weapons.damage)
var weapon := "rifle" # a que está na mão: "pistol" ou uma das primaries
var ammo := {}
var reserve := {} # -1 = infinita
var max_reserve := {}
var grenades := 3
var gear := "" # o equipamento da fase: "", "molotov" ou "mina" (tecla F)
var gear_count := 0
var armor := 0.0 # o que o colete ainda segura de golpe e explosão
var aim_point := Vector3.ZERO
var dead := false
## Travado pela abertura: sem andar, atirar, recarregar, trocar arma, granada nem deslizar.
var controls_locked := false

var state := "aim"
var _fire_cd := 0.0
var reloader := Reloader.new()
var _fire_queued := false # clique no meio da recarga de cartuchos: atira quando ela acabar
var _slide_t := 0.0
var _slide_dir := Vector3.ZERO
var _push := Vector3.ZERO # empurrão do boss, por fora do andar
var _wind := Vector3.ZERO # vento da hélice (velocidade em m/s), vale só no próximo quadro de física

## Velocidade da corrida; o resgate diminui (RescueRules.SPRINT) e volta ao normal ao recomeçar.
var sprint_speed := SPRINT_SPEED
## Ligado, o soldado não sofre dano nem queimadura (resgate e cena final). Não é o modo imortal dos testes.
var untouchable := false
## A lanterna só acende com ele ligado (apaga no resgate, quando amanhece).
var flashlight_on := true
var _throw_t := 0.0
var _threw := false
var _throwing := "grenade" # o que está saindo da mão: "grenade" ou "molotov"
const PLACE_TIME := 0.5 # deixar a mina no chão
const PLACE_DROP := 0.32 # quando ela sai da mão
const PLACE_AHEAD := 0.6 # m à frente dos pés
var _place_t := 0.0
var _sprint_lock := false
var _since_hurt := 99.0
var _since_step := 99.0
## Quanto o passo toca mais baixo que no jogo (a cena final o afasta junto com a câmera).
var step_trim_db := 0.0
var _since_feedback := 99.0 # desde o último aviso de dor (de tiro ou de queimadura)
var _burned := 0.0 # o que queimou desde o último aviso
var spread_bonus := 0.0
var _pump_t := 0.0 # quanto falta da bombeada
var _pump_sounded := false
var _spent := {} # arma de bomba -> o cartucho do último tiro ainda está no cano

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 4
	_fill_arsenal()
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = BODY_RADIUS
	cap.height = 1.8
	shape.shape = cap
	shape.position.y = 0.9
	add_child(shape)
	rig = SoldierRig.new()
	rig.weapon = weapon
	add_child(rig)
	rig.footstep.connect(_on_footstep)
	for mi in rig.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).layers = PLAYER_RENDER_LAYER
	# lanterna presa na arma + luz suave em volta do jogador
	flashlight = SpotLight3D.new()
	flashlight.light_color = Color(0.95, 0.95, 1.0)
	flashlight.light_energy = 7.0
	flashlight.spot_range = 16.0
	flashlight.spot_angle = 26.0
	flashlight.spot_angle_attenuation = 1.6
	flashlight.shadow_enabled = GraphicsSettings.settings()["flashlight_shadow"]
	flashlight.shadow_caster_mask = 0xFFFFF & ~PLAYER_RENDER_LAYER # o soldado não faz sombra no próprio facho
	flashlight.light_cull_mask = 0xFFFFF & ~PLAYER_RENDER_LAYER # nem acende o soldado e a arma (a M4 parecia branca)
	flashlight.position = Vector3(0.15, 1.5, -0.3)
	flashlight.rotation_degrees = Vector3(-13, 0, 0)
	add_child(flashlight)
	var fill := OmniLight3D.new()
	fill.light_color = Color(0.7, 0.8, 1.0)
	fill.light_energy = 1.0
	fill.omni_range = 6.0
	fill.position = Vector3(0, 3.0, 0)
	add_child(fill)

## Pente e reserva de todas as armas, do jeito que a partida começa.
func _fill_arsenal() -> void:
	for id in WEAPONS:
		ammo[id] = WEAPONS[id]["mag"]
		reserve[id] = WEAPONS[id]["start_reserve"]
		max_reserve[id] = WEAPONS[id]["max_reserve"]

func _process(delta: float) -> void:
	_since_step += delta

## O pé tocou o chão: o som do piso debaixo dele. Também vale na corrida até o helicóptero (cena final).
## Parado o pé não levanta; correndo contra o muro as pernas correm na tela, então soa.
func _on_footstep(foot: String) -> void:
	if dead or rig.state == "slide" or _since_step < STEP_MIN_GAP or not is_visible_in_tree():
		return
	_since_step = 0.0
	var ground := "step_grass" if ArenaLayout.grass_cover(rig.foot_position(foot)) else "step_concrete"
	main.sfx.play(ground, (STEP_SPRINT_DB if rig.state == "sprint" else STEP_WALK_DB) + step_trim_db, STEP_PITCH)

func is_reloading() -> bool:
	return reloader.active()

func reload_progress() -> float:
	return reloader.progress()

func cancel_reload() -> void:
	reloader.cancel()
	_fire_queued = false

## Enche pentes e reservas e cancela a recarga.
func refill_ammo() -> void:
	for w in WEAPONS:
		ammo[w] = WEAPONS[w]["mag"]
		if max_reserve[w] >= 0:
			reserve[w] = max_reserve[w]
	cancel_reload()

## Enche munição e granadas (no mínimo `min_grenades`); a vida não muda.
func top_up(min_grenades: int) -> void:
	refill_ammo()
	grenades = maxi(grenades, min_grenades)

## Pausa entre fases: enche a munição e recupera um pouco de vida.
func refill_for_phase() -> void:
	refill_ammo()
	health = minf(max_health, health + PHASE_HEAL)

func _physics_process(delta: float) -> void:
	if dead:
		velocity = velocity.move_toward(Vector3.ZERO, ACCEL * delta)
		velocity.y = 0.0
		move_and_slide()
		rig.state = "dead"
		rig.move_speed = 0.0
		rig.update_rig(delta)
		return

	_since_hurt += delta
	_since_feedback += delta
	if _since_hurt > 4.0 and health < max_health:
		health = min(max_health, health + 7.0 * delta)

	var locked := controls_locked
	var input := Vector2.ZERO if locked else Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var move_dir := Vector3(input.x, 0.0, input.y)
	if move_dir.length() > 1.0:
		move_dir = move_dir.normalized()

	var to_aim := aim_point - global_position
	to_aim.y = 0.0
	var aim_dir := to_aim.normalized() if to_aim.length() > 0.2 else -global_transform.basis.z

	# ----- troca de arma / recarga -----
	if locked:
		pass
	elif Input.is_action_just_pressed("weapon_1"):
		_switch("pistol")
	elif Input.is_action_just_pressed("weapon_2"):
		_switch(primaries[0])
	elif Input.is_action_just_pressed("weapon_3") and primaries.size() > 1:
		_switch(primaries[1])
	if not locked and main.dev_run and Input.is_action_just_pressed("weapon_debug"): # só para testar (Jogar fase.bat)
		_debug_next_primary()
	if not locked and Input.is_action_just_pressed("reload"):
		_start_reload()
	_tick_reload(delta)

	# ----- estado -----
	var wants_sprint := not locked and Input.is_action_pressed("sprint") and move_dir.length() > 0.3 and not _sprint_lock
	if state == "slide":
		_slide_t -= delta
		if _slide_t <= 0.0:
			state = "sprint" if wants_sprint else "aim"
	elif state == "place":
		_place_t += delta
		if _place_t >= PLACE_DROP and not _threw:
			_threw = true
			_set_down_mine()
		if _place_t >= PLACE_TIME:
			state = "aim"
	elif state == "throw":
		_throw_t += delta
		if _throw_t >= 0.22 and not _threw:
			_threw = true
			_release_throw()
		if _throw_t >= 0.5:
			state = "aim"
	else:
		state = "sprint" if wants_sprint else "aim"
		if not locked and Input.is_action_just_pressed("slide") and move_dir.length() > 0.3 and stamina >= 12.0 and (state == "sprint" or velocity.length() > 3.5):
			state = "slide"
			_slide_t = SLIDE_TIME
			_slide_dir = move_dir.normalized()
			stamina -= 12.0
			velocity = _slide_dir * SLIDE_SPEED
			main.sfx.play("whoosh", -14.0)
		elif not locked and Input.is_action_just_pressed("grenade") and grenades > 0:
			_start_throw("grenade")
		elif not locked and Input.is_action_just_pressed("gear") and gear == "molotov" and gear_count > 0:
			_start_throw("molotov")
		elif not locked and Input.is_action_just_pressed("gear") and gear == "mina" and gear_count > 0 \
				and main.can_place_mine(_mine_spot()):
			state = "place"
			_place_t = 0.0
			_threw = false

	# ----- stamina -----
	if state == "sprint":
		stamina = max(0.0, stamina - 20.0 * delta)
		if stamina <= 0.0:
			_sprint_lock = true
	elif state != "slide":
		stamina = min(100.0, stamina + (14.0 if state == "aim" and move_dir.length() > 0.1 else 22.0) * delta)
	if _sprint_lock and stamina > 30.0:
		_sprint_lock = false

	# ----- movimento -----
	var target_vel := Vector3.ZERO
	match state:
		"sprint":
			target_vel = move_dir * sprint_speed
		"slide":
			var k := _slide_t / SLIDE_TIME
			var sp: float = lerp(WALK_SPEED * 0.6, SLIDE_SPEED, k * k)
			target_vel = _slide_dir * sp
		"throw":
			target_vel = move_dir * WALK_SPEED * 0.6
		"place":
			target_vel = Vector3.ZERO # agachado
		_:
			target_vel = move_dir * WALK_SPEED * (0.75 if is_reloading() else 1.0)
	if state == "slide":
		velocity = Vector3(target_vel.x, 0.0, target_vel.z)
	else:
		var hv := Vector3(velocity.x, 0, velocity.z).move_toward(target_vel, ACCEL * delta)
		velocity = Vector3(hv.x, 0.0, hv.z)
	_move_with_push(delta)

	# ----- rotação -----
	var face := aim_dir
	if state == "sprint" or state == "slide":
		face = _slide_dir if state == "slide" else (move_dir.normalized() if move_dir.length() > 0.1 else aim_dir)
	var want_yaw := atan2(-face.x, -face.z)
	if state != "place": # agachado, não gira: a mina vai para onde ele olhava
		rotation.y = lerp_angle(rotation.y, want_yaw, 1.0 - exp(-delta * (10.0 if state == "sprint" else 22.0)))

	# ----- tiro -----
	_tick_pump(delta)
	_fire_cd -= delta
	spread_bonus = move_toward(spread_bonus, 0.0, delta * 8.0)
	var w: Dictionary = WEAPONS[weapon]
	var trigger: bool = not locked and (Input.is_action_pressed("shoot") if w["auto"] else Input.is_action_just_pressed("shoot"))
	if trigger and state == "aim":
		if is_reloading():
			_interrupt_reload()
		elif ammo[weapon] <= 0:
			if Input.is_action_just_pressed("shoot"):
				main.sfx.play("dry_fire" if Weapons.is_primary(weapon) else "click", DRY_FIRE_DB)
				_start_reload()
		elif _fire_cd <= 0.0:
			_shoot()
	if _fire_queued and not is_reloading():
		_fire_queued = false # fora da mira o tiro da fila é descartado, para não sair de surpresa depois
		if state == "aim" and not locked and ammo[weapon] > 0:
			_shoot()

	# ----- visual -----
	var local_v := global_transform.basis.inverse() * velocity
	rig.move_local = Vector2(local_v.x, -local_v.z).normalized()
	rig.move_speed = Vector2(velocity.x, velocity.z).length()
	var reloading := is_reloading() and _pump_t <= 0.0
	if state == "aim" and reloading:
		rig.state = "reload"
	else:
		rig.state = state
	rig.throw_progress = clamp(_throw_t / 0.5, 0.0, 1.0)
	rig.place_progress = clamp(_place_t / PLACE_TIME, 0.0, 1.0)
	rig.pump = pump_progress()
	rig.reload_step = reloader.step() if reloading else ""
	rig.reload_t = reloader.step_progress()
	rig.update_rig(delta)
	flashlight.visible = flashlight_on and (state == "aim" or state == "throw" or state == "place")

## Empurrão (investida e soco do boss): soma só na hora de mover, para não entrar na aceleração do andar.
func push(v: Vector3) -> void:
	if dead:
		return
	_push += Vector3(v.x, 0.0, v.z)

## Vento da hélice: velocidade (m/s) que entra uma vez no próximo movimento. Quem quer vento chama todo quadro.
func wind(v: Vector3) -> void:
	if dead:
		return
	_wind += Vector3(v.x, 0.0, v.z)

func _move_with_push(delta: float) -> void:
	var walk := velocity
	velocity = walk + _push + _wind
	move_and_slide()
	if _push != Vector3.ZERO or _wind != Vector3.ZERO: # sem empurrão nem vento, o que o move_and_slide devolveu vale (desliza na parede)
		velocity = walk
		_push = _push.move_toward(Vector3.ZERO, PUSH_DECAY * delta)
		_wind = Vector3.ZERO
	global_position.y = 0.0
	# Espremido pela horda numa quina, o corpo a corpo vence o muro e o soldado saía do mapa: aqui ele nunca passa da face.
	var limit := ArenaLayout.HALF_SIZE - BODY_RADIUS
	global_position.x = clampf(global_position.x, -limit, limit)
	global_position.z = clampf(global_position.z, -limit, limit)

func _unhandled_input(event: InputEvent) -> void:
	if dead or controls_locked:
		return
	if event.is_action_pressed("weapon_next"):
		_cycle_weapon(1)
	elif event.is_action_pressed("weapon_prev"):
		_cycle_weapon(-1)

## Pistola, principal 1, principal 2 e de volta (step -1 faz o caminho contrário).
func _cycle_weapon(step: int) -> void:
	var order: Array[String] = ["pistol"]
	order.append_array(primaries)
	_switch(order[posmod(order.find(weapon) + step, order.size())])

func _switch(w: String) -> void:
	if w == weapon or state == "throw" or state == "place":
		return
	if Weapons.is_primary(w):
		primary = w
	_hold(w)
	main.sfx.play("click", -12.0)

## Põe na mão direto: o _switch recusa durante a granada.
func _hold(w: String) -> void:
	weapon = w
	cancel_reload()
	_pump_t = 0.0
	_fire_cd = 0.25
	rig.set_weapon(w)

## Põe uma principal num espaço (-1 = o da `primary`): cheia e já na mão. O espaço seguinte ao último
## acrescenta uma arma. Recusa a que já está no outro espaço.
func give_primary(id: String, slot := -1) -> bool:
	if not Weapons.is_primary(id):
		return false
	if slot < 0:
		slot = primaries.find(primary)
	var held := primaries.find(id)
	if slot > primaries.size() or slot >= MAX_PRIMARIES or (held >= 0 and held != slot):
		return false
	if slot == primaries.size():
		primaries.append(id)
	else:
		primaries[slot] = id
	primary = id
	_fill(id)
	_hold(id)
	return true

## Troca a lista inteira (1 ou 2, sem repetir), cheias, com `hand` (ou a primeira) na mão.
func set_primaries(ids: Array, hand := "") -> void:
	primaries.assign(ids)
	for id in primaries:
		_fill(id)
	primary = hand if primaries.has(hand) else primaries[0]
	_hold(primary)

func _fill(id: String) -> void:
	ammo[id] = WEAPONS[id]["mag"]
	reserve[id] = max_reserve[id]

## Tecla T de teste: a próxima principal que não esteja no outro espaço.
func _debug_next_primary() -> void:
	var next := Weapons.next_primary(primary)
	while next != primary and primaries.has(next):
		next = Weapons.next_primary(next)
	give_primary(next)

func _start_reload() -> void:
	if not reloader.active():
		reloader.start(WEAPONS[weapon], ammo[weapon], reserve[weapon])

## Anda a recarga: toca o barulho e põe a munição na hora de cada passo.
func _tick_reload(delta: float) -> void:
	if _pump_t > 0.0: # a bombeada do tiro termina antes de a mão ir buscar cartucho
		return
	for e in reloader.tick(delta):
		if e.begins_with("sound:"):
			main.sfx.play(WEAPONS[weapon]["snd_prefix"] + e.trim_prefix("sound:"), RELOAD_VOLUME)
			if e == "sound:pump" and _spent.get(weapon, false): # a bomba que termina a recarga vazia
				_eject_casing()
		elif e == "mag_in":
			_load_mag()
		elif e == "shell":
			_load_shell()

func _load_mag() -> void:
	var take: int = WEAPONS[weapon]["mag"] - ammo[weapon]
	if reserve[weapon] >= 0:
		take = mini(take, reserve[weapon])
		reserve[weapon] -= take
	ammo[weapon] += take

func _load_shell() -> void:
	if reserve[weapon] == 0 or ammo[weapon] >= WEAPONS[weapon]["mag"]:
		return
	ammo[weapon] += 1
	if reserve[weapon] > 0:
		reserve[weapon] -= 1

## Só as escopetas: com um cartucho no pente, o clique corta a recarga e o tiro sai quando ela acabar.
func _interrupt_reload() -> void:
	if WEAPONS[weapon]["kind"] == "shotgun" and ammo[weapon] >= 1:
		reloader.interrupt()
		_fire_queued = true

func _shoot() -> void:
	var w: Dictionary = WEAPONS[weapon]
	_fire_cd = w["rate"]
	ammo[weapon] -= 1
	rig.snap_to_aim()
	var muzzle := rig.get_muzzle_transform()
	var flash_dir := _fire_pellets(w, muzzle.origin)
	main.fx.muzzle_flash(Transform3D(Tracer.aim_basis(flash_dir), muzzle.origin), w["kind"], rig.muzzle)
	main.sfx.play(w["sound"], w["volume"])
	main.shake(w["shake"])
	if not w["pump_after_shot"]: # na de bomba o cartucho só sai na bombada
		_eject_casing()
	rig.recoil = min(rig.recoil + w["recoil"], 1.0)
	fired.emit()
	if ammo[weapon] <= 0:
		_start_reload() # recarga vazia já termina com a bomba
	if w["pump_after_shot"]:
		_spent[weapon] = true
	if w["pump_after_shot"] and not reloader.active(): # inclusive no último tiro sem reserva: o cartucho sai na bombada
		_pump_t = PUMP_ANIM
		_pump_sounded = false

## Um projétil, ou o leque de bagos da escopeta. Cada infectado leva um golpe só, com a soma.
## Devolve a direção do clarão: da boca para onde os projéteis foram (alvo colado: a da mira).
func _fire_pellets(w: Dictionary, muzzle: Vector3) -> Vector3:
	var origin := global_position + Vector3(0, GUN_HEIGHT, 0)
	var aim := _aimed_dir(origin, w["spread"])
	var pellets: int = w["pellets"]
	var hits := {} # infectado -> {dmg, dir, at}
	var ends := Vector3.ZERO
	for i in pellets:
		var dir := aim
		if pellets > 1:
			var fan: float = w["pellet_spread"]
			var deg := lerpf(-fan, fan, float(i) / (pellets - 1)) + randf_range(-PELLET_JITTER, PELLET_JITTER)
			dir = aim.rotated(Vector3.UP, deg_to_rad(deg))
		ends += _cast(w, origin, dir, muzzle, pellets == 1 or i in TRACED_PELLETS, hits)
	for body in hits:
		var h: Dictionary = hits[body]
		body.take_damage(h["dmg"], h["dir"], h["at"], w["knock"])
	if not hits.is_empty():
		hit_enemy.emit()
	var line := ends / pellets - muzzle
	return line.normalized() if line.dot(aim) >= Tracer.CLOSE_STREAK else aim

## Para a mira, com a dispersão da arma (maior andando e atirando em rajada).
func _aimed_dir(origin: Vector3, spread: float) -> Vector3:
	var to_aim := aim_point - origin
	to_aim.y = 0.0
	var dir := to_aim.normalized() if to_aim.length() > 0.5 else -global_transform.basis.z
	var moving := Vector2(velocity.x, velocity.z).length() > 1.0
	var spread_deg := spread * (1.6 if moving else 1.0) + spread_bonus
	spread_bonus = min(spread_bonus + 0.8, 5.0)
	return dir.rotated(Vector3.UP, deg_to_rad(randf_range(-spread_deg, spread_deg)))

## Acha o que o projétil acerta: soma o dano no infectado; a parede ganha faísca. Devolve onde ele parou.
func _cast(w: Dictionary, origin: Vector3, dir: Vector3, muzzle: Vector3, traced: bool, hits: Dictionary) -> Vector3:
	var end := origin + dir * SHOT_RANGE
	var q := PhysicsRayQueryParameters3D.create(origin, end, 1 | 4)
	q.exclude = [get_rid()]
	q.hit_from_inside = true # na investida o Abominação passa por dentro do soldado: o tiro sai de dentro do corpo dele
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var wall_normal := Vector3.ZERO
	var surface := "metal"
	if hit:
		end = hit["position"]
		var col: Object = hit["collider"]
		if col and col.has_method("take_damage"):
			if not hits.has(col):
				hits[col] = {"dmg": 0.0, "dir": dir, "at": end}
			hits[col]["dmg"] += Weapons.damage(weapon, pistol_level) * Weapons.falloff(w, origin.distance_to(end))
		else:
			wall_normal = hit["normal"]
			if col and col.has_meta("surface"):
				surface = col.get_meta("surface")
	if traced:
		main.fx.tracer(Tracer.safe_start(muzzle, end, dir), end, w["tracer"], wall_normal, surface, rig.muzzle)
	return end

func pump_progress() -> float:
	return 0.0 if _pump_t <= 0.0 else 1.0 - _pump_t / PUMP_ANIM

func _tick_pump(delta: float) -> void:
	if _pump_t <= 0.0:
		return
	_pump_t = maxf(0.0, _pump_t - delta)
	if not _pump_sounded and PUMP_ANIM - _pump_t >= PUMP_SOUND_AT:
		_pump_sounded = true
		main.sfx.play("pump", PUMP_VOLUME)
		_eject_casing()

func _eject_casing() -> void:
	_spent[weapon] = false
	main.fx.casings.eject(weapon, rig.gun_pivot.global_transform)

func _start_throw(kind: String) -> void:
	state = "throw"
	_throw_t = 0.0
	_threw = false
	_throwing = kind
	rig.thrown = kind

## A loja abriu no meio do gesto: a garrafa ou a mina que ainda não saiu da mão volta, sem gastar.
func cancel_gear() -> void:
	if _threw or (state != "place" and (state != "throw" or _throwing != "molotov")):
		return
	state = "aim"
	_threw = true

func _mine_spot() -> Vector3:
	var at := global_position - global_basis.z * PLACE_AHEAD
	return Vector3(at.x, 0.0, at.z)

func _set_down_mine() -> void:
	var at := _mine_spot()
	if main.can_place_mine(at): # empurrado para cima de uma peça: fica na mão
		gear_count -= 1
		main.place_mine(at)

## Solta o que está na mão: o mesmo arco e o mesmo alcance para a granada e o molotov.
func _release_throw() -> void:
	var start := global_position + global_transform.basis * Vector3(-0.25, 1.9, -0.3)
	var target := aim_point
	target.y = 0.0
	var flat := target - global_position
	flat.y = 0.0
	if flat.length() > 18.0:
		target = global_position + flat.normalized() * 18.0
	var t: float = clamp(flat.length() / 13.0, 0.45, 1.1)
	var g := 9.8
	var v := (target - start) / t
	v.y = ((target.y + 0.15) - start.y + 0.5 * g * t * t) / t
	if _throwing == "molotov":
		gear_count -= 1
		main.spawn_molotov(start, v)
	else:
		grenades -= 1
		main.spawn_grenade(start, v)
	main.sfx.play("whoosh", -18.0)

func take_damage(amount: float) -> void:
	if dead or untouchable:
		return
	var soaked := minf(armor, amount) # o colete primeiro
	armor -= soaked
	health -= amount - soaked
	_since_hurt = 0.0
	_since_feedback = 0.0
	hurt.emit(amount)
	main.sfx.play("hurt", -4.0)
	if health <= 0.0:
		_die()

## Queimadura (a névoa do Rei dos Esporos): tira vida na hora, a cada chamada, mas o aviso de dor e o som saem
## só de tempos em tempos, senão disparariam todo quadro.
func burn(amount: float) -> void:
	if dead or untouchable:
		return
	health -= amount
	_since_hurt = 0.0
	_burned += amount
	if _since_feedback >= BURN_FEEDBACK_INTERVAL or health <= 0.0:
		hurt.emit(_burned)
		main.sfx.play("hurt", -4.0)
		_burned = 0.0
		_since_feedback = 0.0
	if health <= 0.0:
		_die()

func _die() -> void:
	health = 0.0
	dead = true
	state = "dead"
	cancel_reload()
	rig.play_once("Death", 0.1)
	flashlight.visible = false # caído, o facho não fica aceso no chão
	died.emit()

## Falta reserva em alguma das principais levadas?
func needs_ammo() -> bool:
	return reserve[ammo_box_target()] < max_reserve[ammo_box_target()]

## Quem a caixa de munição enche: a `primary`; se ela está cheia, a outra que precisa.
func ammo_box_target() -> String:
	if reserve[primary] < max_reserve[primary]:
		return primary
	for id in primaries:
		if reserve[id] < max_reserve[id]:
			return id
	return primary

## Caixa de munição: enche a reserva de uma principal e diz quanto entrou.
func add_primary_ammo() -> int:
	var id := ammo_box_target()
	var before: int = reserve[id]
	reserve[id] = mini(max_reserve[id], before + int(WEAPONS[id]["drop"]))
	return reserve[id] - before
