class_name HudArrow
extends RefCounted
## A seta amarela do resgate: em cima da porta do helicóptero quando ele está na tela; na beira da tela, apontando para ele,
## quando está fora. Só depois do pouso. A direção vem do chão, então com o helicóptero atrás da câmera a seta não inverte.

const SIZE := 26.0
const MARGIN := 0.06 # da beira da tela
const BOB := 8.0 # px que a seta balança em cima da porta
const BOB_SPEED := 3.0
const ABOVE := 46.0 # px acima do ponto, na tela
const CORNERS_HEIGHT := 70.0 # o que os cantos de baixo do HUD ocupam acima de 94% da altura

## Onde a seta pode ficar: a tela menos MARGIN de cada lado, menos a fita e a faixa em cima e os cantos de baixo.
static func safe_rect(vs: Vector2) -> Rect2:
	var s := HudStyle.scale_for(vs)
	var half := SIZE * s
	var left := vs.x * MARGIN + half
	var right := vs.x * (1.0 - MARGIN) - half
	var top := HudTape.tape_rect(vs).end.y + 62.0 * s + 20.0 * s + half
	var bottom := vs.y * 0.94 - CORNERS_HEIGHT * s - half
	return Rect2(left, top, right - left, bottom - top)

## {"pos": Vector2, "angle": float (rad, 0 = para a direita, PI/2 = para baixo), "on_screen": bool}
static func place(vs: Vector2, cam: Camera3D, target: Vector3, time: float) -> Dictionary:
	var s := HudStyle.scale_for(vs)
	var rect := safe_rect(vs)
	if BossScreen.on_screen(cam, target):
		var at := cam.unproject_position(target)
		var bob := sin(time * BOB_SPEED) * BOB * s
		var pos := Vector2(at.x, at.y - ABOVE * s + bob)
		pos = Vector2(clampf(pos.x, rect.position.x, rect.end.x), clampf(pos.y, rect.position.y, rect.end.y))
		var angle := PI * 0.5
		if pos.y > at.y: # a porta está no alto, sob a fita: a seta ficou presa embaixo dela e aponta para cima, para a porta
			var to_door := at - pos
			angle = to_door.angle() if to_door.length() > 1.0 else -PI * 0.5
		return {"pos": pos, "angle": angle, "on_screen": true}
	var dir := _ground_direction(cam, target)
	return {"pos": _edge_point(rect, dir), "angle": dir.angle(), "on_screen": false}

## Da tela para o alvo, calculado no chão: o ponto do chão no meio da tela até o alvo, levado para a tela pelo `x` da câmera
## e pelo "para a frente no chão" dela (para a frente = para cima na tela).
static func _ground_direction(cam: Camera3D, target: Vector3) -> Vector2:
	var forward3 := -cam.global_basis.z
	var origin := cam.global_position
	var center := origin + Vector3(forward3.x, 0.0, forward3.z) * 8.0 # câmera olhando para a frente, sem descer
	if forward3.y < -0.01:
		center = origin + forward3 * (-origin.y / forward3.y) # onde o meio da tela toca o chão
	var fwd := Vector3(forward3.x, 0.0, forward3.z)
	fwd = fwd.normalized() if fwd.length() > 0.001 else Vector3(0, 0, -1)
	var right := Vector3(cam.global_basis.x.x, 0.0, cam.global_basis.x.z).normalized()
	var to := target - center
	to.y = 0.0
	var v := Vector2(to.dot(right), -to.dot(fwd))
	if v.length() < 0.001:
		return Vector2.DOWN
	return v.normalized()

## Onde, a partir do meio do retângulo, a direção `dir` toca a beira dele.
static func _edge_point(rect: Rect2, dir: Vector2) -> Vector2:
	var c := rect.get_center()
	var half := rect.size * 0.5
	var tx := INF if absf(dir.x) < 0.0001 else half.x / absf(dir.x)
	var ty := INF if absf(dir.y) < 0.0001 else half.y / absf(dir.y)
	return c + dir * minf(tx, ty)

## O triângulo amarelo com borda escura, só no resgate depois do pouso.
static func draw(hud: Hud) -> void:
	var main: Node = hud.main
	var camp: Campaign = main.campaign
	if camp.state != "rescue" or not camp.landed or main.rescue == null or main.rescue.heli == null or hud.player.dead:
		return
	var vs := hud.get_viewport_rect().size
	var s := HudStyle.scale_for(vs)
	var target: Vector3 = main.rescue.heli.door_point()
	var info := place(vs, main.cam, target, Time.get_ticks_msec() / 1000.0)
	var pos: Vector2 = info["pos"]
	var dir := Vector2.from_angle(info["angle"])
	var side := dir.orthogonal()
	var h := SIZE * s
	var pts := PackedVector2Array([pos + dir * h * 0.8, pos - dir * h * 0.6 + side * h * 0.7, pos - dir * h * 0.6 - side * h * 0.7])
	hud.draw_colored_polygon(pts, HudStyle.YELLOW)
	hud.draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[0]]), HudStyle.INK, 3.0 * s)
