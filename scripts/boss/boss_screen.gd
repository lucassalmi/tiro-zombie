class_name BossScreen
extends RefCounted
## "Está na tela?": o boss só ruge, investe e nasce onde quem joga consegue ver.

const SCREEN_MARGIN := 0.08 # fração da imagem que não conta, em cada borda
const CHEST_HEIGHT := 1.6 # o ponto do boss que precisa estar visível

static func on_screen(cam: Camera3D, pos: Vector3, margin := SCREEN_MARGIN) -> bool:
	if cam.is_position_behind(pos):
		return false
	var size := cam.get_viewport().get_visible_rect().size
	var p := cam.unproject_position(pos)
	return p.x >= size.x * margin and p.x <= size.x * (1.0 - margin) and p.y >= size.y * margin and p.y <= size.y * (1.0 - margin)
