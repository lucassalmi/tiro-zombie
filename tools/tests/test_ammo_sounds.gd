extends "res://tools/tests/test_base.gd"
## Sons de munição: clique sem bala (principal e pistola) e pegar a caixa do chão.
## Rodar com: --fixed-fps 60

var main: Node
var p: Player
var sounds: Array[String] = []

func _frames(n: int) -> void:
	for i in n:
		p.health = p.max_health
		await physics_frame
		await process_frame

## Aperta o gatilho por `held` quadros e solta por 2.
func _trigger(held: int) -> void:
	Input.action_press("shoot")
	await _frames(held)
	Input.action_release("shoot")
	await _frames(2)

func _count(n: String) -> int:
	return sounds.count(n)

## Põe a arma na mão com o pente e a reserva pedidos.
func _empty(id: String, reserve: int) -> void:
	if id == "pistol":
		p._switch("pistol")
	else:
		p.give_primary(id)
	p.cancel_reload()
	p.ammo[id] = 0
	p.reserve[id] = reserve
	await _frames(30)
	sounds.clear()

func _initialize() -> void:
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	await process_frame
	main.pending = 0
	p = main.player
	main.sfx.played.connect(func(n: String, _positional: bool) -> void: sounds.append(n))
	await _frames(10)
	await _check_dry_fire()
	await _check_pickups()
	main.queue_free()
	await process_frame
	finish()

func _check_dry_fire() -> void:
	await _empty("rifle", 0)
	await _trigger(1)
	await _trigger(1)
	check(_count("dry_fire") == 2 and _count("click") == 0, "principal vazia: um clique seco por aperto %s" % [sounds])
	await _empty("rifle", 0)
	await _trigger(15)
	check(_count("dry_fire") == 1, "segurar o gatilho não repete o clique (%d)" % _count("dry_fire"))
	await _empty("shotgun", 0)
	await _trigger(1)
	check(_count("dry_fire") == 1, "a escopeta vazia também dá o clique seco %s" % [sounds])
	await _empty("pistol", 0)
	await _trigger(1)
	check(_count("click") == 1 and _count("dry_fire") == 0, "a pistola continua com o click %s" % [sounds])
	p._switch(p.primary)
	await _empty("rifle", 90)
	await _trigger(1)
	check(_count("dry_fire") == 1 and p.is_reloading(), "com bala guardada: clica e já recarrega %s" % [sounds])
	sounds.clear()
	await _trigger(1)
	check(_count("dry_fire") == 0 and _count("click") == 0, "durante a recarga o gatilho não clica %s" % [sounds])
	p.cancel_reload()

## Põe um item no chão em cima do soldado e deixa ele pegar.
func _drop(kind: String) -> void:
	sounds.clear()
	var item := Pickup.new()
	item.kind = kind
	item.main = main
	item.player = p
	main.add_child(item)
	item.global_position = p.global_position
	await _frames(2)

func _check_pickups() -> void:
	p.give_primary("rifle")
	p.reserve["rifle"] = p.max_reserve["rifle"] / 2
	await _drop("ammo")
	check(_count("ammo_pickup") == 1 and _count("pickup") == 0, "a caixa de munição tem o som dela %s" % [sounds])
	p.grenades = 1
	await _drop("grenade")
	check(_count("pickup") == 1 and _count("ammo_pickup") == 0, "a granada continua com o pickup %s" % [sounds])
