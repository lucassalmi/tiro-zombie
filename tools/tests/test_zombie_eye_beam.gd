extends "res://tools/tests/test_base.gd"
## O feixe curtinho dos olhos do magro: montagem, lugar nos olhos, a cabeça erguida (para a câmera de
## cima ver os olhos) e quando liga e desliga no jogo.
## Rodar com: --fixed-fps 60

var main: Node

## A câmera do jogo só vê o rosto se ele estiver inclinado para baixo menos que isto.
const CAMERA_SEES := 29.0

## Quantos graus o rosto está virado para o chão (negativo = para cima), lido no osso em que o feixe está preso.
func _face_down(model: Node3D) -> float:
	var skel := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var rest := skel.get_bone_global_rest(skel.find_bone(ZombieLook.HEAD)).basis.orthonormalized()
	var face := _beam(model).global_basis.orthonormalized() * (rest.inverse() * Vector3(0, 0, 1))
	return rad_to_deg(asin(clampf(-face.y, -1.0, 1.0)))

## Menor e maior inclinação do rosto ao longo de uns quadros, com a animação correndo.
func _watch(model: Node3D, frames: int) -> Vector2:
	var seen := Vector2(999.0, -999.0)
	for i in frames:
		await process_frame
		var down := _face_down(model)
		seen = Vector2(minf(seen.x, down), maxf(seen.y, down))
	return seen

func _check_head() -> void:
	var model := ZombieLook.build("magro")
	get_root().add_child(model)
	var ap := model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	ap.play(ZombieLook.anim_name("Run"))
	var seen: Vector2 = await _watch(model, 60)
	check(seen.x > CAMERA_SEES, "apagado, o magro corre de cabeça baixa, como na animação (%.0f a %.0f)" % [seen.x, seen.y])
	ZombieEyeBeam.set_on(model, true)
	await _watch(model, 30)
	var lift := model.find_child(ZombieHeadRaise.NODE_NAME, true, false) as ZombieHeadRaise
	var skel := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	check(lift.head_bone == skel.find_bone(ZombieLook.HEAD) and lift.neck_bone == skel.find_bone(ZombieLook.NECK), "os ossos da cabeça e do pescoço são procurados uma vez só")
	seen = await _watch(model, 90)
	check(seen.x > -10.0 and seen.y < 8.0, "aceso, ele corre olhando para a frente (%.0f a %.0f)" % [seen.x, seen.y])
	ap.play(ZombieLook.anim_name("Punch"))
	await _watch(model, 20)
	seen = await _watch(model, 90)
	check(seen.x > -20.0 and seen.y < CAMERA_SEES, "no soco o rosto continua à vista, sem virar para o céu (%.0f a %.0f)" % [seen.x, seen.y])
	ap.play(ZombieLook.anim_name("Run"))
	ZombieEyeBeam.set_on(model, false)
	await _watch(model, 30)
	seen = await _watch(model, 60)
	check(seen.x > CAMERA_SEES, "apagou, a cabeça volta à animação (%.0f a %.0f)" % [seen.x, seen.y])
	model.free()

func _beam(n: Node3D) -> Node3D:
	return n.find_child(ZombieEyeBeam.NODE_NAME, true, false) as Node3D

func _cones(n: Node3D) -> Array:
	var beam := _beam(n)
	return beam.find_children("*", "MeshInstance3D", true, false) if beam != null else []

func _check_built() -> void:
	var a := ZombieLook.build("magro")
	var b := ZombieLook.build("magro")
	var beam := _beam(a)
	check(beam != null and _cones(a).size() == 1, "os 2 cones do magro numa malha só")
	check(beam != null and not beam.visible, "o feixe nasce apagado")
	for n in ZombieLook.WALKER_MODELS:
		var other := ZombieLook.build(n)
		check(_beam(other) == null, "%s não tem feixe" % n)
		other.free()
	if _cones(a).size() == 1 and _cones(b).size() == 1:
		var ma := _cones(a)[0] as MeshInstance3D
		var mb := _cones(b)[0] as MeshInstance3D
		var mat := ma.mesh.surface_get_material(0) as ShaderMaterial
		check(ma.mesh == mb.mesh, "dois magros dividem a mesma malha")
		check(mat != null and mat == mb.mesh.surface_get_material(0), "dois magros dividem o mesmo material")
		var code := mat.shader.code if mat != null else ""
		check(code.contains("blend_add") and code.contains("unshaded") and code.contains("depth_draw_never"), "o feixe é luz somada, sem sombra própria")
		for cone in _cones(a):
			check((cone as MeshInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "o cone não faz sombra")
			check((cone as MeshInstance3D).layers == ZombieLook.RENDER_LAYER, "o cone na camada dos zumbis")
	a.free()
	b.free()

## Centro de cada olho de verdade: os pontos do corpo que caem nos pixels acesos da textura de brilho, em repouso.
func _glowing_eyes(model: Node3D) -> Dictionary:
	var img := Image.load_from_file(ProjectSettings.globalize_path(ZombieLook.MODEL_DIR + "magro/pele_brilho.png"))
	var skel := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var sums := {}
	var counts := {}
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.skin == null:
			continue
		var binds: Array[Transform3D] = []
		for j in mi.skin.get_bind_count():
			var bone_name := mi.skin.get_bind_name(j)
			var bone := skel.find_bone(bone_name) if bone_name != &"" else mi.skin.get_bind_bone(j)
			binds.append(skel.global_transform * skel.get_bone_global_rest(bone) * mi.skin.get_bind_pose(j))
		for s in mi.mesh.get_surface_count():
			if mi.mesh.surface_get_material(s).resource_name != "object_0":
				continue
			var a := mi.mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var uvs: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
			var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			var per := bones.size() / verts.size()
			for i in verts.size():
				var px := Vector2i(int(clampf(uvs[i].x, 0.0, 1.0) * (img.get_width() - 1)), int(clampf(uvs[i].y, 0.0, 1.0) * (img.get_height() - 1)))
				if img.get_pixelv(px).r <= 0.2:
					continue
				var p := Vector3.ZERO
				for k in per:
					if weights[i * per + k] > 0.0:
						p += (binds[bones[i * per + k]] * verts[i]) * weights[i * per + k]
				var side := signf(p.x)
				sums[side] = sums.get(side, Vector3.ZERO) + p
				counts[side] = counts.get(side, 0) + 1
	var eyes := {}
	for side in sums:
		eyes[side] = (sums[side] as Vector3) / float(counts[side])
	return eyes

func _check_place() -> void:
	var model := ZombieLook.build("magro")
	get_root().add_child(model)
	for i in 3:
		await process_frame
	var glowing := _glowing_eyes(model)
	check(glowing.size() == 2, "a textura acende os dois olhos")
	var h := ZombieLook.TARGET_HEIGHT
	for side in [-1.0, 1.0]:
		var eye := _beam_end(model, side, 0.0)
		var mouth := _beam_end(model, side, 1.0)
		var expected := Vector3(side * ZombieEyeBeam.EYE_SIDE, ZombieEyeBeam.EYE_HEIGHT, ZombieEyeBeam.EYE_FORWARD) * h
		check(eye.distance_to(expected) < 0.03, "o feixe sai do olho (%s, esperado %s)" % [eye, expected])
		var real: Vector3 = glowing.get(side, Vector3.ZERO)
		check(Vector2(eye.x - real.x, eye.y - real.y).length() <= 0.01 and eye.z >= real.z - 0.002 and eye.z <= real.z + 0.012, "o feixe começa na frente do olho que brilha (feixe %s, olho %s)" % [eye, real])
		var length := eye.distance_to(mouth)
		check(absf(length - ZombieEyeBeam.LENGTH) <= 0.01, "o feixe tem uns 2 cm (%.3f)" % length)
		check(mouth.z > eye.z and mouth.y < eye.y, "o feixe vai para a frente e um pouco para baixo")
	model.free()

## Meio de uma das pontas do feixe de um lado: `along` 0 é o olho, 1 é a boca do cone (guardado no UV2).
func _beam_end(model: Node3D, side: float, along: float) -> Vector3:
	var box := AABB()
	var found := 0
	for node in _cones(model):
		var mi := node as MeshInstance3D
		var arrays := mi.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var marks: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
		for i in verts.size():
			var p := mi.global_transform * verts[i]
			if signf(p.x) != side or absf(marks[i].x - along) > 0.01:
				continue
			box = AABB(p, Vector3.ZERO) if found == 0 else box.expand(p)
			found += 1
	check(found > 0, "há feixe no lado %d, ponta %d" % [int(side), int(along)])
	return box.get_center()

func _magro(pos: Vector3) -> Zombie:
	var z := Zombie.new()
	z.setup(main, main.player, 0.0)
	z.runner = true
	z.look = ZombieLook.RUNNER_MODEL
	z.position = pos
	main.zombies_node.add_child(z)
	return z

func _tick(n: int) -> void:
	for i in n:
		main.player.health = main.player.max_health
		await physics_frame

func _lit(z: Zombie) -> bool:
	var beam := _beam(z.model)
	return beam != null and beam.visible

func _check_in_game() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	await process_frame
	await process_frame
	main.pending = 0
	main.player.global_position = Vector3.ZERO

	var shot := _magro(Vector3(0, 0, -12))
	check(shot.state == "rise" and not _lit(shot), "saindo do chão: apagado")
	await _tick(10)
	check(_face_down(shot.model) > CAMERA_SEES, "saindo do chão: cabeça como na animação (%.0f)" % _face_down(shot.model))
	await _tick(50)
	check(shot.state == "chase" and _lit(shot), "perseguindo: aceso")
	await _tick(20)
	check(_face_down(shot.model) < CAMERA_SEES, "perseguindo: rosto à vista da câmera (%.0f)" % _face_down(shot.model))
	shot.take_damage(9999.0, Vector3(0, 0, 1), shot.global_position + Vector3(0, 1, 0))
	check(shot.state == "dead" and not _lit(shot), "morto a tiro: apagado")

	var blown := _magro(Vector3(4, 0, -12))
	await _tick(80)
	blown.explode_damage(9999.0, Vector3(0, 0, 1))
	check(blown.state == "crawl" and _lit(blown), "a metade rastejando continua com o feixe")
	await _tick(20)
	var worst := -999.0
	for i in 90: # uma volta inteira da animação de rastejar
		await _tick(1)
		worst = maxf(worst, _face_down(blown.model))
	check(worst < CAMERA_SEES, "rastejando: continua olhando para você (pior momento %.0f)" % worst)
	await _tick(int((Zombie.CRAWL_TIME + 0.2) * 60.0) - 110)
	check(is_instance_valid(blown) and not _lit(blown), "quando a metade começa a afundar, apaga")

func _initialize() -> void:
	await process_frame
	_check_built()
	await _check_place()
	await _check_head()
	await _check_in_game()
	main.queue_free()
	await process_frame
	finish()
