extends "res://tools/tests/test_base.gd"
## A hora do dia dentro do jogo: começa de tarde, muda quando a loja fecha, congela no Esc.
## Rodar com: --fixed-fps 60

var main: Node
var p: Player
var light: ArenaLighting

func _frames(n: int) -> void:
	for i in n:
		p.health = p.max_health
		await process_frame

func _until_open() -> void:
	for i in 600:
		if main.shop_open:
			return
		await _frames(1)

## Fecha a fase n matando o último do total e tira os vivos do caminho.
func _close_phase(n: int) -> void:
	main.start_phase(n)
	for i in 600:
		if main.alive_count() > 0:
			break
		await _frames(1)
	var z: Zombie = get_nodes_in_group("zombies")[0]
	main.campaign.phase_kills = Phases.get_phase(n)["goal"] - 1
	main._on_zombie_killed(z)
	for other in get_nodes_in_group("zombies"):
		other.remove_from_group("zombies")
		other.queue_free()
	await _until_open()

func _is_hour(phase: int) -> bool:
	return not light.is_changing() and light.current == DayCycle.hour(phase)

func _initialize() -> void:
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	await process_frame
	p = main.player
	light = main.arena.lighting

	# é assim também depois de morrer: morrer recarrega a cena
	check(_is_hour(1), "o jogo começa no fim de tarde (fase 1)")
	check(light.center_lights.all(func(l: OmniLight3D) -> bool: return not l.visible), "e com as luzes apagadas")
	var fireflies := light.find_children("Fireflies*", "CPUParticles3D", true, false)
	check(fireflies.size() == 5 and fireflies.all(func(f: CPUParticles3D) -> bool: return not f.visible), "nem vaga-lumes na tela")

	await _close_phase(1)
	check(main.shop_open and _is_hour(1), "na espera e na loja a hora não muda")

	main.close_shop()
	check(light.is_changing(), "fechar a loja começa a troca de hora")
	await _frames(372)
	check(_is_hour(2), "6 s depois: o pôr do sol da fase 2")

	await _close_phase(2)
	main.close_shop()
	await _frames(120)
	paused = true
	var frozen := light.lamps
	await _frames(180)
	check(is_equal_approx(light.lamps, frozen) and light.is_changing(), "Esc congela a troca (%.2f e %.2f)" % [frozen, light.lamps])
	paused = false
	await _frames(270)
	check(_is_hour(3) and is_equal_approx(light.lamps, 1.0), "depois do Esc a troca termina: anoitecendo, luzes acesas (%.2f)" % light.lamps)

	main.start_phase(6)
	check(_is_hour(6), "fase direta: a hora dela no mesmo quadro")

	main.start_at_shop(4)
	check(_is_hour(3), "Jogar fase 4: a loja abre com a hora da fase que acabou")
	await _until_open()
	main.close_shop()
	await _frames(372)
	check(_is_hour(4), "e ao fechar vira a noite da fase 4")

	main.queue_free()
	await process_frame
	finish()
