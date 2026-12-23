extends "res://tools/tests/test_base.gd"
## Testa o Sfx: carrega os arquivos da pasta de sons, escolhe variações, e não quebra com nome desconhecido.

const NAMES := [
	"pistol", "rifle", "reload", "click", "explosion", "hit", "hurt", "pickup", "whoosh",
	"groan", "zombie_rise", "zombie_attack", "zombie_hurt", "zombie_death",
	"ak", "shotgun", "shotgun_combat", "bullpup", "bullpup_big", "mag_out", "mag_in", "bolt",
	"pistol_mag_out", "pistol_mag_in", "pistol_bolt", "pump", "shell",
	"boss_roar_long", "boss_roar", "boss_hit", "boss_pain", "boss_death", "boss_crash", "ground_rumble", "ground_burst",
	"rei_scream_long", "rei_scream", "rei_pain", "rei_death", "rei_spit", "rei_splat", "spore_burst",
	"step_concrete", "step_grass",
]

func _initialize() -> void:
	await process_frame # sem isso o _ready dos nós não chega a rodar
	var sfx := Sfx.new()
	get_root().add_child(sfx)
	var events: Array = []
	sfx.played.connect(func(n: String, positional: bool) -> void: events.append([n, positional]))

	# 0. limitador no volume geral: um só, mesmo com a cena recarregando
	var again := Sfx.new()
	get_root().add_child(again)
	var bus := AudioServer.get_bus_index("Master")
	var limiters := []
	for i in AudioServer.get_bus_effect_count(bus):
		if AudioServer.get_bus_effect(bus, i) is AudioEffectHardLimiter:
			limiters.append(AudioServer.get_bus_effect(bus, i))
	check(limiters.size() == 1, "um limitador no volume geral (tem %d)" % limiters.size())
	if limiters.size() == 1:
		check(is_equal_approx(limiters[0].ceiling_db, -1.0), "teto de -1 dB")
	again.queue_free()

	# 1. todos os nomes existem
	for n in NAMES:
		check(sfx.has_sound(n), "tem o som '%s'" % n)
	check(not sfx.has_sound("nao_existe"), "has_sound é falso para nome desconhecido")

	# 2. pick nunca repete duas vezes seguidas (rifle tem 3 variações)
	var last: AudioStream = null
	var repeated := 0
	for i in 50:
		var s: AudioStream = sfx.pick("rifle")
		check(s != null, "pick('rifle') devolve um som")
		if s != null and s == last:
			repeated += 1
		last = s
	check(repeated == 0, "pick('rifle') não repete em sequência (repetiu %d vezes)" % repeated)

	# 3. nome desconhecido: não toca, não emite, não quebra (nem na segunda vez)
	sfx.play("nao_existe")
	sfx.play("nao_existe", -3.0, 0.2)
	check(events.is_empty(), "nome desconhecido não emite 'played'")

	# 4. som conhecido: emite played(nome, false) (2D)
	sfx.play("rifle")
	check(events.size() == 1 and events[0][0] == "rifle" and events[0][1] == false, "play('rifle') emite played('rifle', false)")

	# 5. o rodízio dos tiros continua com 24; além dele só os 3 tocadores do passo
	var players := sfx.get_children().filter(func(c: Node) -> bool: return c is AudioStreamPlayer)
	check(sfx._pool.size() == 24, "pool de 24 AudioStreamPlayer (tem %d)" % sfx._pool.size())
	check(sfx._step_pool.size() == 3 and players.size() == 27, "mais 3 só para o passo (%d no total)" % players.size())

	sfx.free()
	finish()
