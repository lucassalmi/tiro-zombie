class_name SpawnPicker
extends RefCounted
## Escolhe onde o próximo infectado nasce: no anel de 2 a 8 m na frente da boca de um túnel, fora da tela, com mais chance
## nos túneis mais perto do soldado. Se nenhum túnel serve, qualquer ponto fora da tela; se nada está fora da tela, a regra
## de antes (qualquer ponto longe do soldado). Só escolhe: quem cria o infectado é o `main`.

const MIN_SOLDIER_DISTANCE := 13.0 # o infectado nunca nasce mais perto do soldado do que isto
const RING_MIN := 2.0 # o anel, medido da beira da frente da boca
const RING_MAX := 8.0
const NEAR_DISTANCE := 8.0 # abaixo disso a chance do túnel para de crescer
const SPOT_TRIES := 12 # tentativas por túnel
const FALLBACK_TRIES := 40 # tentativas em qualquer lugar fora da tela
const OLD_RULE_TRIES := 30 # a regra de antes, quando nada está fora da tela
const SCREEN_SLACK := 0.05 # a folga da borda da tela, em fração dela
const HEAD_HEIGHT := 1.8
const RISE_LOOKAHEAD := 0.9 # a subida do chão (0,8 s) e a terra (0,9 s): o ponto tem que ficar fora da tela até aqui, com o soldado andando
const RING_HALF_ANGLE := PI / 2.0 # o anel é o meio círculo que olha para dentro da arena

## Devolve {"pos": Vector3, "tunnel": int}; tunnel = -1 quando o ponto não veio de um túnel.
## `is_hidden.call(p) -> bool` diz se o ponto do chão está fora da tela. `velocity` é a do soldado: a câmera anda com ele durante a subida,
## então o ponto também tem que estar fora da tela de onde ela vai estar quando a subida acabar.
static func pick(rng: RandomNumberGenerator, soldier: Vector3, is_hidden: Callable, velocity: Vector3 = Vector3.ZERO) -> Dictionary:
	var open: Array[int] = []
	for i in ArenaLayout.TUNNELS.size():
		open.append(i)
	while not open.is_empty():
		var index := _draw_tunnel(rng, soldier, open)
		var t: Dictionary = ArenaLayout.TUNNELS[index]
		for k in SPOT_TRIES:
			var p := ring_point(t, rng)
			if spot_ok(p, soldier, is_hidden, velocity):
				return {"pos": p, "tunnel": index}
		open.erase(index)
	for k in FALLBACK_TRIES:
		var p := _random_point(rng)
		if spot_ok(p, soldier, is_hidden, velocity):
			return {"pos": p, "tunnel": -1}
	return {"pos": _old_rule(rng, soldier), "tunnel": -1}

## Verdadeiro se os pés e a cabeça estão fora da tela. A margem negativa cresce a tela para fora: a folga fica do lado de fora.
static func hidden(cam: Camera3D, p: Vector3) -> bool:
	return not BossScreen.on_screen(cam, p, -SCREEN_SLACK) and not BossScreen.on_screen(cam, p + Vector3(0, HEAD_HEIGHT, 0), -SCREEN_SLACK)

## A chance do túnel: 1 / distância², sem passar de NEAR_DISTANCE (do soldado até a beira da frente da boca).
static func tunnel_weight(soldier: Vector3, t: Dictionary) -> float:
	var mouth := ArenaLayout.tunnel_mouth(t)
	var d := maxf(Vector2(mouth.x - soldier.x, mouth.z - soldier.z).length(), NEAR_DISTANCE)
	return 1.0 / (d * d)

## Um ponto do anel na frente da boca: de −90° a 90° em volta da direção para dentro, espalhado por igual na área.
static func ring_point(t: Dictionary, rng: RandomNumberGenerator) -> Vector3:
	var dir := ArenaLayout.tunnel_dir(t)
	var angle := atan2(dir.z, dir.x) + rng.randf_range(-RING_HALF_ANGLE, RING_HALF_ANGLE)
	var radius := sqrt(rng.randf_range(RING_MIN * RING_MIN, RING_MAX * RING_MAX))
	var mouth := ArenaLayout.tunnel_mouth(t)
	return Vector3(mouth.x + cos(angle) * radius, 0.0, mouth.z + sin(angle) * radius)

## Dentro da arena (longe do muro), fora dos obstáculos e das bocas, longe do soldado e fora da tela.
static func spot_ok(p: Vector3, soldier: Vector3, is_hidden: Callable, velocity: Vector3 = Vector3.ZERO) -> bool:
	var limit := ArenaLayout.HALF_SIZE - ArenaLayout.SPAWN_WALL_MARGIN
	if absf(p.x) > limit or absf(p.z) > limit:
		return false
	if ArenaLayout.is_blocked(p, ArenaLayout.SPAWN_OBSTACLE_MARGIN):
		return false
	if Vector2(p.x - soldier.x, p.z - soldier.z).length() < MIN_SOLDIER_DISTANCE:
		return false
	if not is_hidden.call(p):
		return false
	var drift := Vector3(velocity.x, 0.0, velocity.z) * RISE_LOOKAHEAD # a câmera anda com o soldado: o ponto fica onde ela estará
	return drift.length() < 0.1 or is_hidden.call(p - drift)

## Sorteia um túnel entre os que ainda não foram descartados, com chance proporcional ao peso.
static func _draw_tunnel(rng: RandomNumberGenerator, soldier: Vector3, open: Array[int]) -> int:
	var total := 0.0
	for i in open:
		total += tunnel_weight(soldier, ArenaLayout.TUNNELS[i])
	var roll := rng.randf() * total
	for i in open:
		roll -= tunnel_weight(soldier, ArenaLayout.TUNNELS[i])
		if roll <= 0.0:
			return i
	return open[-1]

static func _random_point(rng: RandomNumberGenerator) -> Vector3:
	var limit := ArenaLayout.HALF_SIZE - ArenaLayout.SPAWN_WALL_MARGIN
	return Vector3(rng.randf_range(-limit, limit), 0.0, rng.randf_range(-limit, limit))

## A regra de antes: o primeiro ponto a MIN_SOLDIER_DISTANCE do soldado e fora dos obstáculos; senão, o último sorteado.
static func _old_rule(rng: RandomNumberGenerator, soldier: Vector3) -> Vector3:
	var pos := Vector3.ZERO
	for i in OLD_RULE_TRIES:
		pos = _random_point(rng)
		if pos.distance_to(soldier) > MIN_SOLDIER_DISTANCE and not ArenaLayout.is_blocked(pos, ArenaLayout.SPAWN_OBSTACLE_MARGIN):
			break
	return pos
