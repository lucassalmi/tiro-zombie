class_name RescuePuppet
extends RefCounted
## Transforma um SoldierRig em boneco que só segue animação (o piloto, o atirador e o soldado na cena final).
## É peça da prévia da cena final, usada pelo resgate e pela cena.

const ANIMS := "res://assets/resgate/"
const LIBRARY := "r"

## Desliga as camadas do jogo (mira, postura, mãos na arma) e esconde a arma do jogo: quem manda é a animação.
static func make(rig: SoldierRig) -> void:
	rig.set_game_layers(false)
	rig.gun_pivot.visible = false
	rig.anim.speed_scale = 1.0
	for mi in rig.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).layers = Player.PLAYER_RENDER_LAYER

## Desfaz o `make` todo: o soldado de verdade volta a jogar quando a cena acaba no meio.
static func release(rig: SoldierRig) -> void:
	rig.set_game_layers(true)
	rig.gun_pivot.visible = true
	rig.anim.speed_scale = 1.0
	if rig.anim.has_animation_library(LIBRARY):
		rig.anim.remove_animation_library(LIBRARY)

## Põe as animações `names` (arquivos de assets/resgate/) na biblioteca "r"; as de `looped` repetem.
static func add_anims(rig: SoldierRig, names: Array[String], looped: Array[String]) -> void:
	var lib: AnimationLibrary
	if rig.anim.has_animation_library(LIBRARY):
		lib = rig.anim.get_animation_library(LIBRARY)
	else:
		lib = AnimationLibrary.new()
		rig.anim.add_animation_library(LIBRARY, lib)
	for n in names:
		var a: Animation = (load(ANIMS + n + ".res") as Animation).duplicate()
		a.loop_mode = Animation.LOOP_LINEAR if n in looped else Animation.LOOP_NONE
		lib.add_animation(n, a)

## O nó raiz do boneco no espaço do pai: o rig olha para -Z e as animações para +Z, então o giro leva 180° a mais.
static func root_xf(pos: Vector3, giro: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(giro + 180.0)), pos)
