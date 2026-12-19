extends "res://tools/tests/test_base.gd"
## Os efeitos de tiro, sangue e terra são guardados e reusados: depois do aquecimento, atirar não cria nem apaga nada.
## Rodar com: --fixed-fps 60

var fx: Fx

func _frames(n: int) -> void:
	for i in n:
		await process_frame

## 200 tiros: clarão, batida em metal e em pedra, sangue de cada tamanho e terra de zumbi nascendo.
func _volley() -> void:
	for i in 200:
		fx.muzzle_flash(Transform3D(Basis.IDENTITY, Vector3(0, 1.3, 0)), MuzzleShapes.KINDS[i % 3])
		fx.impact_sparks(Vector3(3, 1, 3), Vector3(0, 0, 1), "stone" if i % 2 == 0 else "metal")
		fx.blood_hit(Vector3(1, 1, 1), Vector3(0, 0, 1), [10, 16, 20, 14, 8][i % 5])
		if i % 4 == 0:
			fx.dirt_burst(Vector3(-2, 0, 0))
		await _frames(3)

func _kept() -> Array:
	return fx.get_children().filter(func(c: Node) -> bool: return c is CPUParticles3D or c is MeshInstance3D or c is OmniLight3D)

func _decals() -> Array:
	return fx.get_children().filter(func(c: Node) -> bool: return c is Decal)

func _initialize() -> void:
	await process_frame
	seed(3)
	fx = Fx.new()
	root.add_child(fx)
	await _frames(2)
	for i in Fx.MAX_DECALS + 10:
		fx.blood_decal(Vector3(i % 13, 0, i % 7))
	await _frames(2)
	check(_decals().size() == Fx.MAX_DECALS, "no máximo %d manchas (%d)" % [Fx.MAX_DECALS, _decals().size()])
	await _volley()
	var warm := {}
	for c in fx.get_children():
		warm[c.get_instance_id()] = true
	await _volley()
	var born := fx.get_children().filter(func(c: Node) -> bool: return not warm.has(c.get_instance_id())).size()
	check(born == 0, "depois do aquecimento, 200 tiros não criam nós novos (%d novos)" % born)
	check(fx.get_child_count() == warm.size(), "nem apagam (%d, antes %d)" % [fx.get_child_count(), warm.size()])
	check(_kept().size() < 300, "guarda pouca coisa (%d)" % _kept().size())
	await _frames(120)
	var shown := _kept().filter(func(n: Node3D) -> bool: return n.visible).size()
	check(shown == 0, "depois de apagar, tudo que é guardado fica escondido (%d à vista)" % shown)

	# o brilho do impacto apaga aos poucos, o do cano de uma vez
	fx.impact_sparks(Vector3(3, 1, 3), Vector3(0, 0, 1), "metal")
	var light := _kept().filter(func(n: Node3D) -> bool: return n is OmniLight3D and n.visible)[0] as OmniLight3D
	var energy := light.light_energy
	await _frames(2)
	check(light.light_energy < energy and light.visible, "a luz do impacto vai apagando (%.2f de %.2f)" % [light.light_energy, energy])
	await _frames(10)
	check(not light.visible, "e some")

	# terra: um material só para todos os zumbis que nascem
	var mats := {}
	for i in 6:
		fx.dirt_burst(Vector3(i, 0, 0))
	for p in fx.find_children("*", "CPUParticles3D", true, false):
		if (p as CPUParticles3D).visible and (p as CPUParticles3D).amount == 18:
			mats[(p as CPUParticles3D).material_override] = true
	check(mats.size() == 1, "a terra usa um material só (%d)" % mats.size())

	# pausa: os efeitos guardados esperam
	fx.muzzle_flash(Transform3D.IDENTITY, "rifle")
	paused = true
	await _frames(20)
	check(_kept().any(func(n: Node3D) -> bool: return n is OmniLight3D and n.visible), "com o jogo parado o clarão não apaga")
	paused = false
	await _frames(20)
	check(not _kept().any(func(n: Node3D) -> bool: return n is OmniLight3D and n.visible), "e apaga quando volta")

	fx.queue_free()
	await process_frame
	finish()
