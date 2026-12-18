class_name HudMinimap
extends RefCounted
## Minimapa no canto de cima, à direita: o pátio visto de cima, com as brechas do muro,
## os obstáculos, os itens caídos e um ponto para cada infectado.
## Fica preso no mapa inteiro (não gira nem anda com o soldado): é fácil de ler no meio do tiroteio.

const SIZE := 150.0 # lado do minimapa, em pixels, na escala 1
const MARGIN := 18.0
const TOP := 16.0
const BACK := Color(0.035, 0.042, 0.052, 0.95)
const BORDER := Color(0.92, 0.72, 0.14, 0.55)
const WALL := Color(0.80, 0.75, 0.62, 0.95)
const WALL_WIDTH := 2.0
const BLOCK := Color(0.58, 0.58, 0.54, 0.55)
const GATE := Color(1.0, 0.22, 0.16)
const GATE_WIDTH := 3.0
const PLAYER_COLOR := Color(0.92, 0.95, 1.0)
const PLAYER_SIZE := 5.0
const AIM_LENGTH := 11.0
const ITEM_COLOR := Color(0.45, 1.0, 0.55, 0.9)
const ITEM_SIZE := 2.0
const CRAWLER_COLOR := Color(0.55, 0.12, 0.12, 0.85)
## Cor e tamanho do ponto por tipo de infectado.
const DOTS := {
	Zombie.Kind.ZOMBIEGIRL: {"cor": Color(0.86, 0.26, 0.22), "r": 2.4},
	Zombie.Kind.ROMERO: {"cor": Color(0.86, 0.26, 0.22), "r": 2.4},
	Zombie.Kind.PARASITE: {"cor": Color(1.0, 0.45, 0.10), "r": 4.2},
	Zombie.Kind.PUMPKINHULK: {"cor": Color(1.0, 0.70, 0.10), "r": 4.8},
	Zombie.Kind.DOG: {"cor": Color(0.95, 0.55, 0.75), "r": 2.0},
}

## Trechos de muro e manchas do cenário do mapa que está valendo: as duas listas só mudam
## quando o mapa muda, e o minimapa redesenha a cada quadro.
static var _cache_id := ""
static var _cache_walls: Array = []
static var _cache_blocks: Array = []

static func _cache() -> void:
	var id := ArenaLayout.map_id()
	if id == _cache_id:
		return
	_cache_id = id
	var half := ArenaLayout.HALF_SIZE
	var gates := ArenaLayout.gates()
	_cache_walls = []
	for side in ["norte", "sul", "oeste", "leste"]:
		var span := Arena.wall_span(side)
		for run in Arena.wall_runs(side, gates, span.x, span.y):
			var a: float = run[0]
			var b: float = run[1]
			match side:
				"norte":
					_cache_walls.append([Vector3(a, 0, -half), Vector3(b, 0, -half)])
				"sul":
					_cache_walls.append([Vector3(a, 0, half), Vector3(b, 0, half)])
				"oeste":
					_cache_walls.append([Vector3(-half, 0, a), Vector3(-half, 0, b)])
				_:
					_cache_walls.append([Vector3(half, 0, a), Vector3(half, 0, b)])
	# só o que a arena monta de verdade: os retângulos na boca das brechas ficam de fora
	_cache_blocks = ArenaLayout.scenery_collision().filter(
		func(r: Dictionary) -> bool: return not ArenaLayout.blocks_gate(r["pos"], r["tamanho"]))

## Canto do minimapa na tela.
static func rect(vs: Vector2, s: float) -> Rect2:
	var side := SIZE * s
	return Rect2(vs.x - side - MARGIN * s, TOP * s, side, side)

## Converte um ponto do mundo (XZ) para dentro do minimapa.
static func to_map(p: Vector3, r: Rect2) -> Vector2:
	var half := ArenaLayout.HALF_SIZE + ArenaLayout.WALL_THICKNESS
	var k := r.size.x / (half * 2.0)
	return r.get_center() + Vector2(p.x, p.z) * k

static func draw(hud: Hud) -> void:
	var main: Node = hud.main
	if main == null or hud.player == null:
		return
	var vs := hud.get_viewport_rect().size
	var s := HudStyle.scale_for(vs)
	var r := rect(vs, s)
	var half := ArenaLayout.HALF_SIZE + ArenaLayout.WALL_THICKNESS
	var k := r.size.x / (half * 2.0)

	_cache()
	hud.draw_rect(r, BACK)
	hud.draw_rect(r, BORDER, false, 1.0 * s)
	_draw_blocks(hud, r, k)
	_draw_walls(hud, r, s)
	_draw_gates(hud, r, k, s)
	_draw_items(hud, r, s)
	_draw_zombies(hud, r, s)
	_draw_player(hud, r, s)
	var lb := HudStyle.label()
	var nome := ArenaLayout.map_short()
	HudStyle.text(hud, lb, Vector2(r.position.x, r.end.y + 13.0 * s), nome, roundi(10.0 * s), Color(HudStyle.CREAM.r, HudStyle.CREAM.g, HudStyle.CREAM.b, 0.55))

## Muro: os quatro lados, pulando as brechas (os mesmos trechos que a arena monta).
static func _draw_walls(hud: Hud, r: Rect2, s: float) -> void:
	var w := WALL_WIDTH * s
	for trecho in _cache_walls:
		hud.draw_line(to_map(trecho[0], r), to_map(trecho[1], r), WALL, w)

## Brechas: um traço vermelho piscando em cada uma (é por ali que a horda entra).
static func _draw_gates(hud: Hud, r: Rect2, k: float, s: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var half := ArenaLayout.HALF_SIZE
	var i := 0
	for g in ArenaLayout.gates():
		var onde: float = g["onde"]
		var meia: float = float(g["largura"]) * 0.5
		var p1: Vector3
		var p2: Vector3
		match g["lado"]:
			"norte":
				p1 = Vector3(onde - meia, 0, -half)
				p2 = Vector3(onde + meia, 0, -half)
			"sul":
				p1 = Vector3(onde - meia, 0, half)
				p2 = Vector3(onde + meia, 0, half)
			"oeste":
				p1 = Vector3(-half, 0, onde - meia)
				p2 = Vector3(-half, 0, onde + meia)
			_:
				p1 = Vector3(half, 0, onde - meia)
				p2 = Vector3(half, 0, onde + meia)
		var a := 0.55 + 0.45 * sin(now * 2.2 + i * 1.7)
		hud.draw_line(to_map(p1, r), to_map(p2, r), Color(GATE.r, GATE.g, GATE.b, a), GATE_WIDTH * s)
		i += 1

## Obstáculos e colisão do cenário: manchas cinzas, só para dar forma ao pátio.
static func _draw_blocks(hud: Hud, r: Rect2, k: float) -> void:
	for o in ArenaLayout.obstacles():
		var c: Vector3 = o["pos"]
		var t: Vector3 = o.get("tamanho", Vector3.ZERO)
		var p := to_map(c, r)
		if o.get("forma", "box") == "cilindro":
			hud.draw_circle(p, maxf(1.0, t.x * 0.5 * k), BLOCK)
		else:
			var sz := Vector2(t.x, t.z) * k
			hud.draw_rect(Rect2(p - sz * 0.5, sz), BLOCK)
	for cr in _cache_blocks:
		var cc: Vector2 = cr["pos"]
		var ss: Vector2 = cr["tamanho"]
		var pp := to_map(Vector3(cc.x, 0, cc.y), r)
		hud.draw_rect(Rect2(pp - ss * k * 0.5, ss * k), BLOCK)

static func _draw_items(hud: Hud, r: Rect2, s: float) -> void:
	var main: Node = hud.main
	for node in main.world.get_children():
		var item := node as Pickup
		if item == null:
			continue
		hud.draw_circle(to_map(item.global_position, r), ITEM_SIZE * s, ITEM_COLOR)

## Um ponto por infectado vivo, mais os rastejantes (que já saíram do grupo "zombies").
static func _draw_zombies(hud: Hud, r: Rect2, s: float) -> void:
	for node in hud.get_tree().get_nodes_in_group("crawlers"):
		var c := node as Zombie
		if c != null:
			hud.draw_circle(to_map(c.global_position, r), 2.0 * s, CRAWLER_COLOR)
	for node in hud.get_tree().get_nodes_in_group("zombies"):
		var z := node as Zombie
		if z == null:
			continue
		var dot: Dictionary = DOTS.get(z.kind, DOTS[Zombie.Kind.ROMERO])
		hud.draw_circle(to_map(z.global_position, r), float(dot["r"]) * s, dot["cor"])

## O soldado: um triângulo apontando para onde ele mira.
static func _draw_player(hud: Hud, r: Rect2, s: float) -> void:
	var player: Player = hud.player
	var p := to_map(player.global_position, r)
	var aim := player.aim_point - player.global_position
	var dir := Vector2(aim.x, aim.z)
	dir = Vector2.UP if dir.length() < 0.01 else dir.normalized()
	var side := Vector2(-dir.y, dir.x)
	var tip := p + dir * PLAYER_SIZE * 1.6 * s
	hud.draw_line(p, p + dir * AIM_LENGTH * s, Color(PLAYER_COLOR.r, PLAYER_COLOR.g, PLAYER_COLOR.b, 0.35), 1.0 * s)
	hud.draw_colored_polygon(PackedVector2Array([
		tip,
		p + (side - dir * 0.5) * PLAYER_SIZE * s,
		p - (side + dir * 0.5) * PLAYER_SIZE * s,
	]), PLAYER_COLOR)
