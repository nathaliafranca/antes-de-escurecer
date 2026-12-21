class_name StartFlow
extends Node
## A jornada de abertura: menu → (Novo jogo → introdução narrativa → acordar no quarto → café) ou
## (Continuar → progresso salvo, sem repetir a introdução). Pular a introdução leva direto ao quarto,
## com controle. Liga as telas TitleScreen e IntroScreen à primeira manhã (MorningController).

var title: TitleScreen
var intro: IntroScreen

var _street: Street
var _morning: MorningController

func _ready() -> void:
	_street = get_parent() as Street
	title = _street.get_node("TitleScreen") as TitleScreen
	intro = _street.get_node("IntroScreen") as IntroScreen
	_morning = _street.get_node("MorningController") as MorningController
	if GameSettings.persist_progress:
		SettingsStore.load_and_apply()
	title.finished.connect(_on_title)
	intro.finished.connect(_on_intro)
	if GameSettings.title_enabled:
		_begin.call_deferred()

func _begin() -> void:
	title.open()

func _on_title(action: StringName) -> void:
	match action:
		TitleScreen.ACTION_CONTINUE:
			_morning.begin(false)           # o progresso já foi recarregado; sem introdução
		TitleScreen.ACTION_NEW:
			if GameSettings.persist_progress:
				SaveStore.delete()
			GameState.start_new_game()
			intro.open()

func _on_intro(skipped: bool) -> void:
	_morning.begin(not skipped)
