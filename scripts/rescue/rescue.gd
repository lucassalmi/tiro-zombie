class_name Rescue
extends Node3D
## O helicóptero do resgate dentro da partida: aparece 20 s antes, o atirador cobre a corrida, o vento da hélice empurra,
## pousa num canto (sem esmagar ninguém) e espera o soldado chegar à porta. Filho de `main.world`: o Esc congela tudo.

signal door_reached # uma vez só, quando o soldado chega na porta

const EXIT_WALL_MARGIN := 0.6 # m: a saída do pouso fica pelo menos tanto para dentro do muro
const CLEAR_SOLDIER := 1.6 # m: quem estava embaixo no pouso vai para tanto à frente da porta (1,5 já contaria como chegar)

var heli: Helicopter
var gunner: DoorGunner
var corner := 0
var smoke: CPUParticles3D
var dust: CPUParticles3D

var _main: Node
var _rest := Transform3D.IDENTITY
var _appeared := false
var _gun_mode := ""
var _door_sent := false
var _handed := false
var _dust_fade := -1.0 # >= 0: a poeira está sumindo (segundos desde o pouso)
var _freed := false

## Monta o helicóptero (escondido) e o atirador; a fumaça e a poeira ficam no mundo, nos pontos do canto.
func start(main: Node, p_corner: int) -> void:
	_main = main
	corner = p_corner
	_rest = ArenaLayout.heli_rest(corner)
	heli = Helicopter.new()
	add_child(heli)
	heli.build()
	heli.global_transform = Helicopter.arrival_xf(_rest, RescueRules.ARRIVE_AT)
	heli.visible = false
	gunner = DoorGunner.new()
	gunner.setup(main, heli)
	gunner.set_mode("seated")
	gunner.set_process(false) # só atira a partir de FIRE_FROM
	smoke = Helicopter.make_smoke(_rest)
	add_child(smoke)
	smoke.global_position = _rest * Helicopter.SMOKE_POS
	dust = Helicopter.make_dust()
	add_child(dust)
	dust.global_position = _rest.origin

func _left() -> float:
	return _main.campaign.rescue_left

func _process(delta: float) -> void:
	if _main == null or _handed or _freed:
		return
	var camp: Campaign = _main.campaign
	var left := camp.rescue_left
	if not camp.landed:
		if left <= RescueRules.ARRIVE_AT:
			_arrive(left)
		if left <= 0.0:
			_land()
	if camp.landed:
		_tick_landed()
	else:
		_tick_gunner(left)
		_tick_dust()
	if _dust_fade >= 0.0:
		_fade_dust(delta)

func _arrive(left: float) -> void:
	if not _appeared:
		_appeared = true
		heli.visible = true
		heli.play_loop()
	heli.global_transform = Helicopter.arrival_xf(_rest, left)
	heli.spin()

func _tick_gunner(left: float) -> void:
	var want := ""
	if left <= RescueRules.FIRE_UNTIL:
		want = "lowering"
	elif left <= RescueRules.FIRE_FROM:
		want = "seated"
	if want == "" or want == _gun_mode:
		return
	_gun_mode = want
	gunner.set_process(true)
	gunner.set_mode(want)

## Altura da base do helicóptero e quanto vento isso dá (0 em cima, 1 no chão).
func _wash_strength() -> float:
	if not _appeared:
		return 0.0
	return clampf(1.0 - heli.global_position.y / RescueRules.WASH_HEIGHT, 0.0, 1.0)

## A poeira solta e fica mais forte conforme ele desce.
func _tick_dust() -> void:
	var k := _wash_strength()
	if k <= 0.0:
		dust.emitting = false
		dust.visible = false
		return
	var mast := Vector3(heli.global_position.x, 0.0, heli.global_position.z)
	dust.global_position = mast
	dust.color = Color(1, 1, 1, k)
	if not dust.emitting:
		dust.visible = true
		dust.emitting = true

func _physics_process(_delta: float) -> void:
	if _main == null or _handed or _freed or _main.campaign.landed:
		return
	var k := _wash_strength()
	if k <= 0.0:
		return
	var mast := Vector3(heli.global_position.x, 0.0, heli.global_position.z)
	var toward_out := heli.global_basis * Vector3.RIGHT
	toward_out.y = 0.0
	toward_out = toward_out.normalized()
	for z in get_tree().get_nodes_in_group("zombies"):
		if (z as Zombie).state != "dead":
			_blow(z, mast, toward_out, k)
	_blow(_main.player, mast, toward_out, k)

func _blow(body, mast: Vector3, toward_out: Vector3, k: float) -> void:
	var to: Vector3 = body.global_position - mast
	to.y = 0.0
	var d: float = to.length()
	if d >= RescueRules.WASH_RADIUS:
		return
	var dir: Vector3 = toward_out if d < 0.1 else to / d
	body.wind(dir * RescueRules.WASH_PUSH * (1.0 - d / RescueRules.WASH_RADIUS) * k)

func _land() -> void:
	var camp: Campaign = _main.campaign
	if camp.landed:
		return
	camp.land()
	if not _appeared:
		_appeared = true
		heli.visible = true
		heli.play_loop()
	heli.global_transform = _rest
	_clear_under()
	heli.set_hull(true)
	ArenaLayout.add_temp_block(_rest, Helicopter.FOOTPRINT)
	_main.arena.navigation.bake_async(ArenaLayout.heli_outline(_rest), Helicopter.HULL_SIZE.y)
	_main.arena.vegetation.hide_grass_near(_rest.origin, RescueRules.GRASS_RADIUS)
	_main.arena.hide_decor_under(_rest, Helicopter.FOOTPRINT)
	smoke.visible = true
	smoke.emitting = true
	_dust_fade = 0.0
	gunner.set_process(true)
	gunner.set_mode("descending")
	_main.hud.notify(RescueRules.RUN_TEXT, BossFight.STICKY_MESSAGE_TIME)

## Quem está embaixo sai: o soldado vai para a frente da porta; os infectados, para fora da pegada.
func _clear_under() -> void:
	var inv := _rest.affine_inverse()
	var player: Player = _main.player
	var local := inv * player.global_position
	if Helicopter.FOOTPRINT.has_point(Vector2(local.x, local.z)):
		var out := _rest.basis * Vector3.RIGHT
		var spot := heli.door_point() + out * CLEAR_SOLDIER
		player.global_position = Vector3(spot.x, 0.0, spot.z)
		player.velocity = Vector3.ZERO
	var rect := Helicopter.FOOTPRINT.grow(RescueRules.CLEAR_MARGIN)
	for node in get_tree().get_nodes_in_group("zombies"):
		var z := node as Zombie
		if z == null or z.state == "dead":
			continue
		var zl := inv * z.global_position
		if not rect.has_point(Vector2(zl.x, zl.z)):
			continue
		if z.state == "rise":
			z.remove_from_group("zombies")
			z.queue_free()
			continue
		z.global_position = _rest * _exit_point(rect.grow(0.15), zl, _rest)

## O ponto mais perto, fora do retângulo (no espaço do helicóptero), a partir de um ponto de dentro. Só vale saída que
## fique dentro do muro (`rest` leva o ponto para o mundo): perto da ponta da cauda a mais próxima podia ser atrás dele.
static func _exit_point(rect: Rect2, p: Vector3, rest := Transform3D.IDENTITY) -> Vector3:
	var options: Array[Array] = [
		[p.x - rect.position.x, Vector3(rect.position.x, 0.0, p.z)],
		[rect.end.x - p.x, Vector3(rect.end.x, 0.0, p.z)],
		[p.z - rect.position.y, Vector3(p.x, 0.0, rect.position.y)],
		[rect.end.y - p.z, Vector3(p.x, 0.0, rect.end.y)],
	]
	options.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var lim := ArenaLayout.HALF_SIZE - EXIT_WALL_MARGIN
	for o: Array in options:
		var w: Vector3 = rest * (o[1] as Vector3)
		if absf(w.x) <= lim and absf(w.z) <= lim:
			return o[1]
	return options[0][1]

func _tick_landed() -> void:
	heli.spin()
	var hud = _main.hud
	if hud.logic.message_t <= 0.0 and _main.campaign.state == "rescue": # uma caixa pega trocou o aviso: a faixa volta
		hud.notify(RescueRules.RUN_TEXT, BossFight.STICKY_MESSAGE_TIME)
	if _main.player.dead or _main.campaign.state != "rescue" or _door_sent:
		return
	var door := heli.door_point()
	var p: Vector3 = _main.player.global_position
	if Vector2(p.x - door.x, p.z - door.z).length() < RescueRules.REACH:
		_door_sent = true
		door_reached.emit()

func _fade_dust(delta: float) -> void:
	_dust_fade += delta
	var k := 1.0 - _dust_fade / RescueRules.DUST_FADE
	if k <= 0.0:
		dust.emitting = false
		dust.visible = false
		_dust_fade = -1.0
		return
	dust.color = Color(1, 1, 1, k)

## O soldado chegou e a cena final assume: o helicóptero, a fumaça e os bloqueios ficam, o resto sai.
func hand_over() -> void:
	_handed = true
	set_process(false)
	set_physics_process(false)
	if gunner != null:
		gunner.get_parent().remove_child(gunner)
		gunner.queue_free()
		gunner = null
	if dust != null:
		dust.emitting = false
		dust.visible = false
	if heli != null and heli.loop_3d != null:
		heli.loop_3d.stop()

## Tira tudo do mundo (troca de fase, recomeço).
func free_now() -> void:
	_freed = true
	set_process(false)
	set_physics_process(false)
	var landed: bool = _main.campaign.landed
	ArenaLayout.clear_temp_blocks()
	_main.arena.restore_decor()
	_main.arena.vegetation.restore_grass()
	if landed:
		_main.arena.navigation.bake_now() # numa troca de fase um tranco curto não aparece
	if _main.hud.logic.message == RescueRules.RUN_TEXT:
		_main.hud.notify("", 0.0)
	if heli != null:
		heli.set_hull(false)
		if heli.loop_3d != null:
			heli.loop_3d.stop()
	if get_parent() != null:
		get_parent().remove_child(self)
	queue_free()
