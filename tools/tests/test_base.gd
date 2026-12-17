extends SceneTree
## Base dos testes automáticos (rodam sem janela).
## Uso: godot --headless --path . -s res://tools/tests/<teste>.gd
## Código de saída 0 = passou, 1 = alguma verificação falhou.

var _failures: Array[String] = []
var _checks := 0

func check(cond: bool, msg: String) -> void:
	_checks += 1
	if not cond:
		_failures.append(msg)
		printerr("FALHOU: " + msg)

func finish() -> void:
	if _failures.is_empty():
		print("OK: %d verificações" % _checks)
		quit_after_audio(0)
	else:
		print("FALHAS: %d de %d verificações" % [_failures.size(), _checks])
		quit_after_audio(1)

## O áudio roda em tempo real mesmo com --fixed-fps. O primeiro ciclo do
## mixer encerra os sons e o seguinte libera os recursos de reprodução.
func quit_after_audio(code: int) -> void:
	var interval := AudioServer.get_time_since_last_mix() + AudioServer.get_time_to_next_mix()
	for i in 2:
		await process_frame
		OS.delay_msec(clampi(ceili(interval * 1000.0), 0, 150))
	await process_frame
	quit(code)
