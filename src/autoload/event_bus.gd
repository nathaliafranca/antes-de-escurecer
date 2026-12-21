extends Node
## Barramento de eventos globais. Quem causa um fato emite; quem se importa escuta.
## Mantenha aqui só o que realmente cruza sistemas (UI, jogador, mundo).

## Uma conversa começou. `lines` são as falas, em ordem: PackedStringArray / Array de String
## (narração, sem retrato) e/ou de DialogLine (fala de um personagem, com retrato).
signal dialog_requested(lines: Variant)
## A conversa terminou (jogador passou da última fala).
signal dialog_finished
## O objeto interagível mais próximo do jogador mudou (null = nenhum).
signal interaction_target_changed(target: Interactable)

## O relógio do jogo mudou de minuto. `minutes` = minutos desde 00:00.
signal time_changed(minutes: int)
## O dia acabou. `reason`: &"sunset" (escureceu) ou &"patience" (a mãe perdeu a paciência).
signal day_ended(reason: StringName)

## O jogador andou (a cada quadro de física). Usado para contar o desgaste do chinelo.
signal player_walked(seconds: float)
## O jogador interagiu com um objeto. `id` é o id do InteractableData.
signal interaction_performed(id: StringName)

## Um novo dia começou (também no primeiro). `day` conta a partir de 1.
signal day_started(day: int)
## O dia salvo foi carregado (continuar o jogo): hora, chuva e chamados já estão restaurados.
signal day_loaded(day: int)
## A escolha de personagem mudou (menu, guarda-roupa, carregar o save): quem desenha o jogador atualiza.
signal look_changed
## A mãe chamou (aviso, sem pausar). `reason`: &"time" (está escurecendo) ou &"patience".
signal mother_called(reason: StringName)

## A mãe começou a chamar no portão. `window` = segundos reais para atender.
signal summons_started(window: float)
## O chamado terminou. `obeyed` = o jogador atendeu a tempo.
signal summons_ended(obeyed: bool)

## A área mudou (rua ou interior). Emitido quando a cena já foi trocada, ainda sob o fade.
signal area_changed(area_id: StringName)
## O jogador entrou numa área e a transição terminou (a tela já clareou).
signal area_entered(area_id: StringName)

## Uma missão pede a tela de recompensa. `reward` é um RewardData. Se houver diálogo aberto,
## a tela espera ele fechar; várias recompensas entram numa fila.
signal reward_requested(reward: RewardData)
## Pedido de efeito sonoro (ainda sem áudio: quem implementar o som escuta este sinal).
## Ids usados: &"sfx_saco_plastico" (saco farfalhando), &"sfx_lixeira_impacto" (saco batendo na lixeira).
signal sfx_requested(sfx_id: StringName)

## Uma tela própria (ex.: o balcão da venda) abriu/fechou: o jogador fica parado enquanto isso.
signal modal_opened(modal_id: StringName)
signal modal_closed(modal_id: StringName)

## A mãe chamou e disse o motivo (id do motivo, texto).
signal mother_call_reason(reason_id: StringName, text: String)

## A criança tentou sair de casa antes de terminar a primeira manhã.
signal exit_blocked

## O jogador confirmou e a tela de recompensa fechou. `reward_id` é o id do RewardData.
signal reward_closed(reward_id: StringName)
