extends State
## Jogador parado durante uma cena (ex.: sentar na cadeira e consertar o chinelo).
## Quem entra e sai deste estado é a cena, por Player.begin_cutscene() / end_cutscene().

func enter() -> void:
	owner.stop()
