class_name RewardData
extends Resource
## Uma recompensa de missão, só a apresentação: ícone, título e mensagem da tela de recompensa.
## Reutilizável: qualquer missão cria um .tres e emite EventBus.reward_requested(reward).
## (Efeitos como itens ou paciência continuam nas regras de cada missão.)

@export var id: StringName = &""
## Linha pequena acima do título (opcional), ex.: "TEC, TEC, TEC!".
@export var kicker: String = ""
@export var title: String = ""
@export var message: String = ""
## Ilustração de 48×48.
@export var icon: Texture2D
## Várias ilustrações em fila (cada uma 16×16 ampliada 3×). Se houver, substitui `icon`.
@export var icons: Array[Texture2D] = []
@export var confirm_text: String = "[E] Continuar"
## Cartão de missão concluída (ui_conclusao): título na faixa, `message` no corpo e só os ganhos reais.
@export var card := false
