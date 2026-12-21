class_name SettingsStore
extends RefCounted
## Configurações do jogador (separadas do progresso): som e velocidade do texto, em user://settings.json.
## Aplica na hora em GameSettings e no som do jogo (barra Master).

const DEFAULT_PATH := "user://settings.json"
## Velocidades do texto dos diálogos (caracteres por segundo; 0 = instantâneo).
const TEXT_SPEEDS: Array[float] = [40.0, 80.0, 0.0]
const TEXT_SPEED_NAMES: Array[String] = ["Normal", "Rápido", "Instantâneo"]

static var path := DEFAULT_PATH

static func apply(sound_on: bool, speed_index: int) -> void:
	GameSettings.sound_enabled = sound_on
	GameSettings.text_speed_index = clampi(speed_index, 0, TEXT_SPEEDS.size() - 1)
	GameSettings.dialog_chars_per_second = TEXT_SPEEDS[GameSettings.text_speed_index]
	var bus := AudioServer.get_bus_index("Master")
	if bus >= 0:
		AudioServer.set_bus_mute(bus, not sound_on)

static func save() -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"sound": GameSettings.sound_enabled, "text_speed": GameSettings.text_speed_index}))

## Carrega e aplica (se houver arquivo). Sem arquivo, mantém os padrões.
static func load_and_apply() -> bool:
	if not FileAccess.file_exists(path):
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return false
	apply(bool(json.data.get("sound", true)), int(json.data.get("text_speed", 0)))
	return true
