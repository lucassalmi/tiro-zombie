extends "res://tools/tests/test_base.gd"
## Testa o visual dos 4 zumbis: sorteio, altura, materiais, animações, pés no chão e nada torto.

const ANIM_NAMES := ["Walk", "Run", "Idle", "Punch", "HitReact", "Death", "Crawl", "CrawlHalf"]
const MAX_SPREAD_DEG := 20.0 # quanto braço e perna podem diferir entre um modelo e outro
const MIN_UPRIGHT := 0.4 # a cabeça fica acima do quadril pelo menos essa fração do tronco (o zumbi anda curvado)
const MAX_HIPS_OFF := 0.38 # o raio da área que o tiro acerta: o quadril nunca sai dela (o andar balança uns 30 cm)
const MAX_HIPS_MEAN := 0.18 # e, na média da animação, o corpo fica centrado nela

var _models := {} # nome -> Node3D montado, na raiz

func _skel(n: Node3D) -> Skeleton3D:
	return n.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D

func _player(n: Node3D) -> AnimationPlayer:
	return n.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer

## Só o corpo (malhas presas aos ossos): o feixe dos olhos é conferido no test_zombie_eye_beam.gd.
func _meshes(n: Node3D) -> Array:
	return n.find_children("*", "MeshInstance3D", true, false).filter(func(m): return (m as MeshInstance3D).skin != null)

## Posição global de um osso na pose de agora.
func _bone(n: Node3D, bone: String) -> Vector3:
	var sk := _skel(n)
	return (sk.global_transform * sk.get_bone_global_pose(sk.find_bone(bone))).origin

## Caixa do corpo que se vê: cada vértice preso aos ossos na pose de agora.
func _body_box(n: Node3D) -> AABB:
	var sk := _skel(n)
	var box := AABB()
	var first := true
	for node in _meshes(n):
		var mi := node as MeshInstance3D
		var binds: Array[Transform3D] = []
		for j in mi.skin.get_bind_count():
			var bone_name := mi.skin.get_bind_name(j)
			var bone := sk.find_bone(bone_name) if bone_name != &"" else mi.skin.get_bind_bone(j)
			binds.append(sk.global_transform * sk.get_bone_global_pose(bone) * mi.skin.get_bind_pose(j))
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			var per := bones.size() / verts.size()
			for i in verts.size():
				var p := Vector3.ZERO
				for k in per:
					if weights[i * per + k] > 0.0:
						p += (binds[bones[i * per + k]] * verts[i]) * weights[i * per + k]
				box = AABB(p, Vector3.ZERO) if first else box.expand(p)
				first = false
	return box

## Toca a animação no instante "t" (fração do comprimento) e aplica a pose na hora.
func _pose(n: Node3D, anim: String, fraction: float) -> void:
	var ap := _player(n)
	var full := ZombieLook.anim_name(anim)
	ap.play(full)
	ap.seek(ap.get_animation(full).length * fraction, true)

func _check_pick() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var runners := {}
	for i in 200:
		runners[ZombieLook.pick_model(true, rng)] = true
	check(runners.keys() == ["magro"], "o corredor é sempre o magro (%s)" % str(runners.keys()))
	var walkers := {}
	for i in 600:
		var n := ZombieLook.pick_model(false, rng)
		walkers[n] = walkers.get(n, 0) + 1
	check(walkers.size() == 3, "quem anda sorteia entre 3 (%s)" % str(walkers))
	for n in ZombieLook.WALKER_MODELS:
		check(walkers.get(n, 0) >= 150 and walkers.get(n, 0) <= 250, "%s sai por igual (%d de 600)" % [n, walkers.get(n, 0)])
	check(ZombieLook.MODELS.size() == 5, "5 modelos na tabela")
	for n in [ZombieLook.RUNNER_MODEL] + ZombieLook.WALKER_MODELS:
		check(ZombieLook.MODELS.has(n), "%s está na tabela" % n)

func _check_materials(n: String) -> void:
	var row: Dictionary = ZombieLook.MODELS[n]
	var missing := 0
	var layer := 0
	var glow := 0
	for node in _meshes(_models[n]):
		var mi := node as MeshInstance3D
		if mi.layers != ZombieLook.RENDER_LAYER:
			layer += 1
		for s in mi.mesh.get_surface_count():
			var part: String = row["parts"].get(mi.mesh.surface_get_material(s).resource_name, "")
			if row.get("swells", false):
				var swelling := mi.get_surface_override_material(s) as ShaderMaterial
				if part == "" or swelling == null or swelling.shader != ZombieLook.SWELL_SHADER:
					missing += 1
					continue
				for tex in ["albedo_tex", "normal_tex", "rough_tex", "mask_tex"]:
					check(swelling.get_shader_parameter(tex) is Texture2D, "%s: %s posta" % [n, tex])
				continue
			var mat := mi.get_surface_override_material(s) as StandardMaterial3D
			if mat == null or part == "":
				missing += 1
				continue
			check(mat.metallic == 0.0, "%s %s: sem metal" % [n, part])
			if row["cut"].has(part):
				var cut: bool = mat.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR and is_equal_approx(mat.alpha_scissor_threshold, row["cut"][part]) and mat.cull_mode == BaseMaterial3D.CULL_DISABLED
				check(cut, "%s %s: corte de transparência, dos dois lados" % [n, part])
				var source := Image.load_from_file(ProjectSettings.globalize_path(ZombieLook.MODEL_DIR + "%s/%s_cor.png" % [n, part]))
				check(source.detect_alpha() != Image.ALPHA_NONE, "%s %s: a textura tem transparência" % [n, part])
			else:
				check(mat.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED, "%s %s: opaco" % [n, part])
			if mat.emission_enabled:
				glow += 1
				check(row.get("eyes", "") == part and mat.emission_texture != null and is_equal_approx(mat.emission_energy_multiplier, ZombieLook.EYE_GLOW), "%s %s: só os olhos brilham" % [n, part])
	check(missing == 0, "%s: toda superfície com material da tabela (%d sem)" % [n, missing])
	check(layer == 0, "%s: tudo na camada %d (%d fora)" % [n, ZombieLook.RENDER_LAYER, layer])
	check(glow == (1 if row.has("eyes") else 0), "%s: partes que brilham: %d" % [n, glow])

func _check_shared_materials() -> void:
	var a := ZombieLook.build("homem")
	var b := ZombieLook.build("homem")
	var ma: Material = (_meshes(a)[0] as MeshInstance3D).get_surface_override_material(0)
	var mb: Material = (_meshes(b)[0] as MeshInstance3D).get_surface_override_material(0)
	check(ma != null and ma == mb, "dois zumbis do mesmo modelo dividem o material")
	var skins := {}
	for n in ["homem", "mulher"]:
		for node in _meshes(_models[n]):
			var mi := node as MeshInstance3D
			for s in mi.mesh.get_surface_count():
				if mi.mesh.surface_get_material(s).resource_name == "Body":
					skins[n] = mi.get_surface_override_material(s)
	check(skins.size() == 2 and skins["homem"] != skins["mulher"], "a pele do homem e a da mulher são materiais diferentes")
	a.free()
	b.free()

func _check_library(n: String) -> void:
	var ap := _player(_models[n])
	for anim in ANIM_NAMES:
		check(ap.has_animation(ZombieLook.anim_name(anim)), "%s: tem a animação %s" % [n, anim])
	for anim in ZombieLook.LOOPED:
		var a := ap.get_animation(ZombieLook.anim_name(anim))
		check(a != null and a.loop_mode == Animation.LOOP_LINEAR, "%s: %s em loop" % [n, anim])
	var outside := 0
	for anim in ANIM_NAMES:
		var a := ap.get_animation(ZombieLook.anim_name(anim))
		for t in a.get_track_count():
			if not String(a.track_get_path(t)).begins_with(ZombieLook.SKELETON_PATH + ":"):
				outside += 1
	check(outside == 0, "%s: nenhuma faixa fora do esqueleto (%d)" % [n, outside])

func _check_motion(n: String) -> void:
	var model: Node3D = _models[n]
	var sk := _skel(model)
	var thigh := sk.find_bone("LeftUpperLeg")
	_pose(model, "Walk", 0.3)
	var rest := sk.get_bone_rest(thigh).basis.get_rotation_quaternion()
	check(rest.angle_to(sk.get_bone_pose_rotation(thigh)) > 0.02, "%s: Walk mexe a coxa" % n)
	_pose(model, "CrawlHalf", 0.2)
	check(sk.get_bone_global_pose(thigh).basis.get_scale().x < 0.05, "%s: CrawlHalf some com a perna" % n)
	var ap := _player(model)
	var full := ZombieLook.anim_name("Crawl")
	ap.play(full)
	ap.seek(0.1, true)
	var z0 := sk.get_bone_pose_position(sk.find_bone("Hips")).z
	ap.seek(minf(2.1, ap.get_animation(full).length - 0.05), true)
	check(absf(sk.get_bone_pose_position(sk.find_bone("Hips")).z - z0) < 0.01, "%s: Crawl não anda sozinho" % n)

func _check_feet(n: String) -> void:
	var model: Node3D = _models[n]
	for anim in ["Idle", "Walk", "Run"]:
		var lows: Array[float] = []
		for i in 8:
			_pose(model, anim, i / 8.0)
			lows.append(minf(_bone(model, "LeftToes").y, _bone(model, "RightToes").y))
		var lowest: float = lows.min()
		var highest: float = lows.max()
		if anim == "Run":
			check(lows.any(func(y: float) -> bool: return y >= -0.06 and y <= 0.12) and highest < 0.5, "%s %s: pé no chão (%.2f a %.2f)" % [n, anim, lowest, highest])
		else:
			check(lowest >= -0.06 and highest <= 0.15, "%s %s: pé no chão (%.2f a %.2f)" % [n, anim, lowest, highest])

func _check_not_twisted(n: String) -> void:
	var model: Node3D = _models[n]
	var sk := _skel(model)
	var torso := (sk.global_transform * sk.get_bone_global_rest(sk.find_bone("Head"))).origin.y - (sk.global_transform * sk.get_bone_global_rest(sk.find_bone("Hips"))).origin.y
	var bad: Array[String] = []
	for anim in ["Idle", "Walk", "Run", "Punch"]:
		for i in 6:
			_pose(model, anim, i / 6.0)
			var hips := _bone(model, "Hips")
			if _bone(model, "Head").y - hips.y <= torso * MIN_UPRIGHT:
				bad.append("%s %d: cabeça baixa" % [anim, i])
			for hand in ["LeftHand", "RightHand"]:
				if _bone(model, hand).distance_to(hips) >= 1.2:
					bad.append("%s %d: mão longe" % [anim, i])
			for toe in ["LeftToes", "RightToes"]:
				if _bone(model, toe).y >= hips.y:
					bad.append("%s %d: pé acima do quadril" % [anim, i])
	check(bad.is_empty(), "%s: nada torto (%s)" % [n, ", ".join(bad.slice(0, 4))])

## Os dedos da horda ficam parados (pesam no processador e não se veem de cima). Os chefes não mudam.
func _check_no_fingers(n: String) -> void:
	var ap := _player(_models[n])
	var moving := 0
	for anim in ANIM_NAMES:
		var a := ap.get_animation(ZombieLook.anim_name(anim))
		for t in a.get_track_count():
			if ZombieLook.is_finger_bone(String(a.track_get_path(t)).get_slice(":", 1)):
				moving += 1
	check(moving == 0, "%s: nenhuma faixa nos dedos (%d)" % [n, moving])

func _check_finger_names() -> void:
	for bone in ["LeftThumbMetacarpal", "RightIndexProximal", "LeftMiddleDistal", "RightRingIntermediate", "LeftLittleProximal"]:
		check(ZombieLook.is_finger_bone(bone), "%s é dedo" % bone)
	for bone in ["LeftHand", "RightLowerArm", "Head", "Hips", "Spine", "LeftToes"]:
		check(not ZombieLook.is_finger_bone(bone), "%s não é dedo" % bone)
	var boss := AbominacaoLook.build()
	var ap := _player(boss)
	var fingers := 0
	for anim in ap.get_animation_list():
		var a := ap.get_animation(anim)
		for t in a.get_track_count():
			if ZombieLook.is_finger_bone(String(a.track_get_path(t)).get_slice(":", 1)):
				fingers += 1
	check(fingers > 0, "os dedos do Abominação continuam se mexendo (%d faixas)" % fingers)
	boss.free()

## Braço e perna fazem o mesmo movimento nos 4 (pega braço mais baixo num só modelo).
func _check_same_motion() -> void:
	var limbs := [["LeftUpperArm", "LeftHand"], ["LeftUpperLeg", "LeftFoot"]]
	for anim in ["Walk", "Punch"]:
		for i in 4:
			for limb in limbs:
				var dirs: Array[Vector3] = []
				for n in _models:
					var model: Node3D = _models[n]
					_pose(model, anim, i / 4.0)
					dirs.append(model.global_transform.basis.inverse() * (_bone(model, limb[1]) - _bone(model, limb[0])))
				var spread := 0.0
				for a in dirs:
					for b in dirs:
						spread = maxf(spread, rad_to_deg(a.angle_to(b)))
				check(spread <= MAX_SPREAD_DEG, "%s %d/4, %s: os 4 iguais (diferença %.0f°)" % [anim, i, limb[0], spread])

func _check_front(n: String) -> void:
	var holder := Node3D.new()
	get_root().add_child(holder)
	var model := ZombieLook.build(n)
	holder.add_child(model)
	model.rotation_degrees.y = 180.0
	var ap := _player(model)
	ap.play(ZombieLook.anim_name("Idle"))
	ap.seek(0.5, true)
	var left := _bone(model, "LeftUpperArm").x
	var right := _bone(model, "RightUpperArm").x
	check(left < 0.0 and right > 0.0, "%s: olha para a frente (braço esquerdo %.2f, direito %.2f)" % [n, left, right])
	holder.free()

## O corpo que se vê fica em cima do ponto do zumbi, que é onde o tiro acerta, o soco conta e o sangue sai.
## A morte anda para trás de propósito: dela só o começo é conferido.
func _check_over_hitbox(n: String) -> void:
	var model: Node3D = _models[n]
	var bad := {}
	for anim in ["Idle", "Walk", "Run", "Punch", "HitReact", "CrawlHalf", "Death"]:
		var samples := 1 if anim == "Death" else 16
		var worst := 0.0
		var mean := Vector2.ZERO
		for i in samples:
			_pose(model, anim, float(i) / samples)
			var off := _bone(model, "Hips") - model.global_position
			worst = maxf(worst, Vector2(off.x, off.z).length())
			mean += Vector2(off.x, off.z) / samples
		if worst > MAX_HIPS_OFF or mean.length() > MAX_HIPS_MEAN:
			bad[anim] = "pior %.2f, média %.2f" % [worst, mean.length()]
	check(bad.is_empty(), "%s: corpo em cima de onde o tiro acerta (fora: %s)" % [n, str(bad)])

func _initialize() -> void:
	await process_frame
	_check_pick()
	_check_finger_names()
	for n in ZombieLook.MODELS:
		var model := ZombieLook.build(n)
		get_root().add_child(model)
		_models[n] = model
	await process_frame
	for n in _models:
		var box := _body_box(_models[n])
		check(box.size.y >= 1.83 and box.size.y <= 1.87, "%s: 1,85 m de altura (%.3f)" % [n, box.size.y])
		check(box.position.y >= -0.03 and box.position.y <= 0.03, "%s: a sola no chão (%.3f)" % [n, box.position.y])
		var stride := ZombieLook.stride(n)
		check(stride >= 0.8 and stride <= 1.45, "%s: passada %.2f" % [n, stride])
		_check_materials(n)
		_check_library(n)
		_check_no_fingers(n)
	_check_shared_materials()
	for n in _models:
		_check_motion(n)
		_check_feet(n)
		_check_not_twisted(n)
		_check_over_hitbox(n)
	_check_same_motion()
	for n in _models:
		_check_front(n)
	for n in _models:
		_models[n].free()
	await process_frame
	finish()
