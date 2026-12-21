class_name BossLights
extends Node
## As luzes dos postes começam a piscar quando um chefão (Parasite ou Pumpkinhulk)
## chega perto: quanto mais perto, mais nervosa fica a luz. Longe de chefão a luz
## volta ao normal sozinha.
##
## Quem monta as luzes (arena_lighting.gd e highway_weather.gd) cria um BossLights,
## chama watch() para cada luz e deixa este nó dentro da cena: ele cuida do resto.

## Tipos de infectado que fazem a luz falhar.
const BOSSES := [Zombie.Kind.PARASITE, Zombie.Kind.PUMPKINHULK]
## Distância em que a luz pisca forte e distância em que ela já está normal (metros).
const NEAR := 12.0
const FAR := 30.0
## Na falha a energia cai até esta fração da normal.
const LOW := 0.1
## De quanto em quanto tempo procura os chefões (não precisa ser todo quadro).
const SCAN := 0.2

var _lights: Array[OmniLight3D] = []
var _base: PackedFloat32Array = PackedFloat32Array()
var _bosses: PackedVector3Array = PackedVector3Array()
var _clock := 0.0
var _scan_t := 0.0

## Põe uma luz sob o efeito. A energia que ela tem agora vira a energia "normal" dela.
func watch(light: OmniLight3D) -> void:
	_lights.append(light)
	_base.append(light.light_energy)

## 0 = nenhum chefão por perto, 1 = chefão colado nesta posição.
func nervousness(pos: Vector3) -> float:
	var best := INF
	for b in _bosses:
		best = minf(best, pos.distance_to(b))
	if best == INF:
		return 0.0
	return clampf((FAR - best) / (FAR - NEAR), 0.0, 1.0)

## Fração da energia normal que a luz número "i" tem neste instante.
func factor(i: int, k: float) -> float:
	if k <= 0.0:
		return 1.0
	# duas ondas de períodos diferentes: a luz falha em momentos irregulares, cada poste no seu tempo
	var n := sin(_clock * (23.0 + i * 1.7)) * sin(_clock * (7.3 + i * 0.9) + i)
	var dip := smoothstep(0.5, 0.92, absf(n))
	var buzz := 1.0 + sin(_clock * 37.0 + i) * 0.05 * k
	return (1.0 - k * dip * (1.0 - LOW)) * buzz

func _process(delta: float) -> void:
	if _lights.is_empty():
		return
	_clock += delta
	_scan_t -= delta
	if _scan_t <= 0.0:
		_scan_t = SCAN
		_find_bosses()
	for i in _lights.size():
		var light := _lights[i]
		light.light_energy = _base[i] * factor(i, nervousness(light.global_position))

func _find_bosses() -> void:
	_bosses.clear()
	for node in get_tree().get_nodes_in_group("zombies"):
		var z := node as Zombie
		if z != null and z.kind in BOSSES:
			_bosses.append(z.global_position)
