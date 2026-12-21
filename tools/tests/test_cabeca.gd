extends "res://tools/tests/test_base.gd"
## Testa o tiro de calibre 12 na cabeça: a cabeça é recortada do próprio modelo,
## sai voando como pedaço solto, o corpo fica sem cabeça e morre na hora.
## Rodar com: --fixed-fps 60

var main: Node

func _make(pos: Vector3, kind := Zombie.Kind.ROMERO) -> Zombie:
	var z := Zombie.new()
	z.setup(main, main.player, 0.0, kind)
	z.position = pos
	main.zombies_node.add_child(z)
	return z

func _tick(n: int) -> void:
	for i in n:
		main.player.health = main.player.max_health
		await physics_frame

func _heads() -> Array:
	return main.world.find_children("Cabeca", "HeadChunk", true, false)

func _initialize() -> void:
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	await process_frame
	await process_frame
	main.waves.break_left = 999.0 # sem ondas: o teste controla os infectados
	main.player.global_position = Vector3.ZERO

	# a arma de calibre 12 é a única marcada para arrancar cabeça
	var with_12 := []
	for w in Player.WEAPONS:
		if Player.WEAPONS[w].get("gauge12", false):
			with_12.append(w)
	check(with_12 == ["shotgun"], "só o calibre 12 arranca cabeça (está: %s)" % str(with_12))

	# ponto alto = cabeça; ponto no peito = não
	var z := _make(Vector3(0, 0, -8))
	await _tick(80)
	var height: float = Zombie.PROFILES[z.kind]["height"]
	check(z.is_head_hit(z.global_position + Vector3.UP * (height * 0.95)), "tiro no alto conta como cabeça")
	check(not z.is_head_hit(z.global_position + Vector3.UP * (height * 0.5)), "tiro no peito não conta como cabeça")

	# tiro de calibre 12 no peito: dano normal, cabeça no lugar
	var hp_before := z.hp
	z.take_damage(20.0, Vector3(0, 0, 1), z.global_position + Vector3.UP * (height * 0.5), true)
	check(z.hp < hp_before and not z.beheaded, "calibre 12 no peito: só tira vida")
	check(_heads().is_empty(), "calibre 12 no peito: nenhuma cabeça solta")

	# tiro de calibre 12 na cabeça: arranca
	z.take_damage(20.0, Vector3(0, 0, 1), z.global_position + Vector3.UP * (height * 0.95), true)
	check(z.beheaded, "calibre 12 na cabeça: marca o infectado como sem cabeça")
	check(z.state == "dead", "sem cabeça: morre na hora (estado %s)" % z.state)
	check(not z.is_in_group("crawlers"), "sem cabeça: não vira rastejante")
	var heads := _heads()
	check(heads.size() == 1, "nasce uma cabeça solta (nasceram %d)" % heads.size())
	if heads.size() == 1:
		var head: HeadChunk = heads[0]
		var view := head.find_children("*", "MeshInstance3D", true, false)
		check(view.size() == 1, "a cabeça solta tem malha")
		if view.size() == 1:
			var mesh: Mesh = (view[0] as MeshInstance3D).mesh
			check(mesh != null and mesh.get_surface_count() > 0, "a malha da cabeça saiu do modelo do infectado")
			var box: AABB = mesh.get_aabb()
			check(box.size.length() > 0.05 and box.size.length() < 2.0,
				"a cabeça tem tamanho de cabeça (caixa %v)" % box.size)
		check(head.global_position.distance_to(z.global_position) < 3.0, "a cabeça nasce em cima do corpo")
	# o osso da cabeça some do corpo
	var skel := z.model.find_children("*", "Skeleton3D", true, false)
	var cut := (skel[0] as Skeleton3D).find_children("*", "BoneShrink", true, false)
	check(cut.size() == 1, "o osso da cabeça foi encolhido no corpo")
	await _tick(20)
	var bone := (skel[0] as Skeleton3D).find_bone(ZombieLook.HEAD_BONE)
	# o Godot devolve a pose da animação quando perguntamos de fora (o resultado dos modificadores
	# vale só dentro do passo deles), então aqui o modificador é chamado na mão para conferir o efeito
	if cut.size() == 1:
		var shrink: BoneShrink = cut[0]
		check(shrink.active and shrink.bones == PackedStringArray([ZombieLook.HEAD_BONE]), "o modificador está ligado no osso da cabeça")
		shrink._process_modification_with_delta(1.0 / 60.0)
		check((skel[0] as Skeleton3D).get_bone_pose_scale(bone).x <= BoneShrink.GONE + 0.0001, "a cabeça não aparece mais no corpo")

	# o cachorro não tem osso de cabeça do mesmo esqueleto: o tiro vale como tiro normal
	var dog := _make(Vector3(3, 0, -8), Zombie.Kind.DOG)
	await _tick(80)
	var dog_hp := dog.hp
	var dog_height: float = Zombie.PROFILES[dog.kind]["height"]
	dog.take_damage(20.0, Vector3(0, 0, 1), dog.global_position + Vector3.UP * (dog_height * 0.95), true)
	check(not dog.beheaded, "cachorro não perde a cabeça")
	check(dog.hp < dog_hp or dog.state == "dead", "cachorro: o tiro de calibre 12 ainda machuca")

	main.queue_free()
	await process_frame
	finish()
