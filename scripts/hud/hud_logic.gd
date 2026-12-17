class_name HudLogic
extends RefCounted
## Lógica do HUD: tempos e estados (somar +N, pulsar, recorde, mensagens, troca de arma,
## lista de teclas, fôlego). Não desenha nada; o desenho lê os valores daqui.

const POP_TIME := 0.2
const GAIN_TIME := 0.8
const GAIN_MERGE := 0.6
const PULSE_START := 30
const PULSE_MAX := 90
const MESSAGE_TIME := 1.8
const RECORD_NEAR := 10
const NEW_RECORD_TIME := 2.0
const WEAPON_FLASH_TIME := 0.6
const CONTROLS_TIME := 7.0
const STAMINA_RISE := 0.15
const STAMINA_HOLD := 1.0
const STAMINA_FADE := 0.3
const LOW_AMMO := 5
const HEALTH_SEGMENTS := 10

## Sobrevive ao reload_current_scene: a lista de teclas só aparece na primeira partida.
static var controls_seen := false

var pop_t := 0.0
var gain := 0
var gain_t := 0.0
var spore_seed := 0
var message := ""
var message_color := HudStyle.YELLOW
var message_t := 0.0
var new_record_t := 0.0
var weapon_flash_t := 0.0
var controls_t := 0.0
var stamina_alpha := 0.0
var banner_t := 0.0 # faixa grande "FASE N" na fita

var _since_kill := 99.0
var _record_done := false
var _weapon := ""
var _full_t := 0.0

func tick(delta: float) -> void:
	pop_t = maxf(0.0, pop_t - delta)
	gain_t = maxf(0.0, gain_t - delta)
	message_t = maxf(0.0, message_t - delta)
	new_record_t = maxf(0.0, new_record_t - delta)
	weapon_flash_t = maxf(0.0, weapon_flash_t - delta)
	controls_t = maxf(0.0, controls_t - delta)
	banner_t = maxf(0.0, banner_t - delta)
	_since_kill += delta

func on_kill() -> void:
	if gain_t > 0.0 and _since_kill <= GAIN_MERGE:
		gain += 2
	else:
		gain = 2
		spore_seed = randi()
	_since_kill = 0.0
	gain_t = GAIN_TIME
	pop_t = POP_TIME

## 0 até PULSE_START, 1 a partir de PULSE_MAX, linear no meio.
func pulse(infected: int) -> float:
	return clampf(float(infected - PULSE_START) / float(PULSE_MAX - PULSE_START), 0.0, 1.0)

## Uma mensagem por vez: a nova substitui a antiga.
func show_message(t: String, col: Color = HudStyle.YELLOW, duration: float = MESSAGE_TIME) -> void:
	message = t
	message_color = col
	message_t = duration

func record_hint(kills: int, best: int) -> String:
	if best <= 0:
		return ""
	var faltam := best + 1 - kills
	if faltam < 1 or faltam > RECORD_NEAR:
		return ""
	if faltam == 1:
		return "RECORDE %d · FALTA 1" % best
	return "RECORDE %d · FALTAM %d" % [best, faltam]

func strip_text(kills: int, best: int) -> String:
	if message_t > 0.0:
		return message
	return record_hint(kills, best)

func show_banner(duration: float) -> void:
	banner_t = duration

## Recorde = fase mais longe: 0 = nenhum, 1 a 7 = fase alcançada, 8 = zerou.
static func record_label(best: int) -> String:
	if best <= 0:
		return "—"
	if best > Phases.count():
		return "RESGATADO"
	return "FASE %d" % best

## Aviso de que falta pouco para passar da fase do recorde.
func phase_hint(phase: int, remaining: int, best: int) -> String:
	if best <= 0 or best > Phases.count() or phase != best or remaining < 1 or remaining > RECORD_NEAR:
		return ""
	if remaining == 1:
		return "RECORDE FASE %d · FALTA 1" % best
	return "RECORDE FASE %d · FALTAM %d" % [best, remaining]

## Faixa de mensagens: aviso, depois a contagem da pausa, depois o recorde perto.
func phase_strip(phase: int, remaining: int, goal: int, best: int, break_left: float) -> String:
	if message_t > 0.0:
		return message
	if break_left > 0.0:
		return "META %d · COMEÇA EM %d" % [goal, ceili(break_left)]
	return phase_hint(phase, remaining, best)

## Uma vez por partida, ao passar o recorde.
func update_record(kills: int, best: int) -> void:
	if not _record_done and best > 0 and kills > best:
		_record_done = true
		new_record_t = NEW_RECORD_TIME

## Pisca só quando muda de uma arma já conhecida.
func update_weapon(w: String) -> void:
	if _weapon != "" and w != _weapon:
		weapon_flash_t = WEAPON_FLASH_TIME
	_weapon = w

func start_match() -> void:
	if not controls_seen:
		controls_seen = true
		controls_t = CONTROLS_TIME

func show_controls() -> void:
	controls_seen = true
	controls_t = CONTROLS_TIME

func update_stamina(stamina: float, delta: float) -> void:
	if stamina < 100.0:
		_full_t = 0.0
		stamina_alpha = minf(1.0, stamina_alpha + delta / STAMINA_RISE)
	else:
		_full_t += delta
		if _full_t > STAMINA_HOLD:
			stamina_alpha = minf(stamina_alpha, maxf(0.0, 1.0 - (_full_t - STAMINA_HOLD) / STAMINA_FADE))

static func ammo_state(ammo: int, reloading: bool) -> String:
	if reloading:
		return "reload"
	if ammo == 0:
		return "empty"
	if ammo <= LOW_AMMO:
		return "low"
	return "ok"

## 10 valores de 0 a 1, cada gomo vale max_health / 10.
static func health_fill(health: float, max_health: float) -> Array[float]:
	var out: Array[float] = []
	var seg := max_health / HEALTH_SEGMENTS
	for i in HEALTH_SEGMENTS:
		out.append(clampf((health - i * seg) / seg, 0.0, 1.0))
	return out
