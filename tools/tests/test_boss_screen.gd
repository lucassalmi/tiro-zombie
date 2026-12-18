extends "res://tools/tests/test_base.gd"
## Testa o "está na tela": com a câmera do jogo olhando o soldado, o que o boss considera visível.

var cam: Camera3D

func _initialize() -> void:
	await process_frame
	if not ResourceLoader.exists("res://scripts/boss/boss_screen.gd"):
		check(false, "existe o scripts/boss/boss_screen.gd")
		finish()
		return
	var screen: GDScript = load("res://scripts/boss/boss_screen.gd")
	var view := SubViewport.new()
	view.size = Vector2i(1600, 900)
	root.add_child(view)
	cam = Camera3D.new()
	cam.fov = 40.0
	view.add_child(cam)
	var offset: Vector3 = load("res://scripts/main.gd").CAM_OFFSET
	cam.global_position = offset
	cam.look_at(Vector3.ZERO)
	await process_frame

	for p in [Vector3.ZERO, Vector3(0, 0, -5), Vector3(8, 0, 0), Vector3(-8, 0, 0)]:
		check(screen.on_screen(cam, p), "%s está na tela" % str(p))
	for p in [Vector3(0, 0, -12), Vector3(15, 0, 0), Vector3(-15, 0, 0), offset * 2.0]:
		check(not screen.on_screen(cam, p), "%s está fora da tela" % str(p))
	var chest := Vector3(0, screen.chest_height(2.7), 0)
	var head := Vector3(0, 2.7, 0)
	check(screen.on_screen(cam, Vector3(0, 0, -5) + chest), "o peito 5 m acima está na tela")
	check(not screen.on_screen(cam, Vector3(0, 0, -6.5) + chest), "a 6,5 m acima, o peito não")
	check(screen.on_screen(cam, Vector3(0, 0, -3.5) + head), "a cabeça 3,5 m acima está na tela")
	check(not screen.on_screen(cam, Vector3(0, 0, -5) + head), "a 5 m acima, a cabeça não")
	check(screen.on_screen(cam, Vector3(7, 0, 0) + head), "7 m para o lado a cabeça cabe")
	view.free()
	finish()
