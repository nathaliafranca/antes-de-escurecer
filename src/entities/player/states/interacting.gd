extends State
## Jogador parado durante um diálogo. Quem sai deste estado é o Player (ao fim do diálogo).

func enter() -> void:
	owner.stop()
