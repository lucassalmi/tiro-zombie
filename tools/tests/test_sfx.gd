extends "res://tools/tests/test_base.gd"
## Testa o Sfx: carrega os arquivos da pasta de sons, escolhe variações, e não quebra com nome desconhecido.

const NAMES := [
	"pistol", "rifle", "reload", "click", "explosion", "hit", "hurt", "pickup", "whoosh",
	"groan", "zombie_rise", "zombie_attack", "zombie_hurt", "zombie_death",
]

func _initialize() -> void:
	await process_frame # sem isso o _ready dos nós não chega a rodar
	var sfx := Sfx.new()
	get_root().add_child(sfx)
	var events: Array = []
	sfx.played.connect(func(n: String, positional: bool) -> void: events.append([n, positional]))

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

	# 5. o pool de 24 players continua o mesmo
	var players := sfx.get_children().filter(func(c: Node) -> bool: return c is AudioStreamPlayer)
	check(players.size() == 24, "pool de 24 AudioStreamPlayer (tem %d)" % players.size())

	sfx.free()
	finish()
