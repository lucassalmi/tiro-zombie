class_name Intro
extends Node
## Abertura da história do fungo: cuida do relógio, do pulo e (depois) da câmera,
## do texto e das faixas de cinema. O main.gd só decide quando ela toca.

signal finished

const DURATION := 20.0

var main: Node
var _t := 0.0
var _done := false

func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	if _t >= DURATION:
		_finish()

func _input(event: InputEvent) -> void:
	if _done:
		return
	var pressed := false
	if event is InputEventKey:
		pressed = event.pressed and not event.echo
	elif event is InputEventMouseButton or event is InputEventJoypadButton:
		pressed = event.pressed
	if pressed:
		get_viewport().set_input_as_handled()
		skip()

func skip() -> void:
	if _done:
		return
	_finish()

func _finish() -> void:
	_done = true
	finished.emit()
	queue_free()
