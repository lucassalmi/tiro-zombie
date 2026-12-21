extends "res://tools/tests/test_base.gd"
## O jogo abre sem nenhum erro. Na abertura de verdade a raiz da árvore está ocupada montando os filhos,
## e quem tenta pendurar um nó nela falha: o teste monta a cena principal nessa mesma condição.
## Rodar com: --fixed-fps 60

const FIRST_FRAMES := 30

## Guarda os erros que o Godot escreve enquanto está ligado (avisos não contam).
class ErrorCounter extends Logger:
	var errors: Array[String] = []
	var _lock := Mutex.new()

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == Logger.ERROR_TYPE_WARNING:
			return
		_lock.lock()
		errors.append("%s:%d %s" % [file.get_file(), line, rationale if rationale != "" else code])
		_lock.unlock()

## A raiz chama `open_game` em todos os filhos, e fica ocupada enquanto isso.
class Opener extends Node:
	var holder: Node

	func open_game() -> void:
		holder.add_child(load("res://scenes/main.tscn").instantiate())

func _initialize() -> void:
	await process_frame
	var holder := Node.new()
	get_root().add_child(holder)
	var opener := Opener.new()
	opener.holder = holder
	get_root().add_child(opener)
	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	get_root().propagate_call("open_game")
	for i in FIRST_FRAMES:
		await process_frame
	OS.remove_logger(counter)
	check(holder.get_child_count() == 1, "a cena principal entrou na árvore")
	check(counter.errors.is_empty(), "o jogo abre sem nenhum erro:\n  " + "\n  ".join(counter.errors))
	holder.queue_free()
	opener.queue_free()
	await process_frame
	finish()
