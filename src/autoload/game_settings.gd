extends Node
## Preferências do jogador (por enquanto só as de apresentação; vão para o menu e o save depois).

## Velocidade da digitação nos diálogos, em caracteres por segundo. 0 = o texto aparece inteiro.
var dialog_chars_per_second := 40.0

## Velocidade das cenas (sentar, consertar, comemorar). 1 = tempos do Codex; os testes aceleram.
var cutscene_time_scale := 1.0

## Grava e recarrega o progresso (cartões do orelhão e eventos do caderno) em user://save.json.
## Os testes desligam, para não misturar progresso entre eles.
var persist_progress := true

## O jogo começa pela primeira manhã (quarto e café). Os testes desligam, a não ser nos da manhã.
var run_intro := true

## Abre o jogo pela tela de título (menu e introdução). Os testes desligam.
var title_enabled := true
## O Novo jogo abre a escolha de personagem antes da introdução (os testes desligam).
var choose_character := true
## Mastigar chiclete abre o pacote de figurinha na hora, no álbum (os testes desligam).
var album_auto_open := true
## Comer, beber e achar moeda tocam o gesto da criança (os testes desligam e testam à parte).
var snack_animations := true
## Cada novo dia começa em casa (no quarto) e a primeira conversa com a mãe e a vó é um cumprimento.
var start_day_at_home := true
var daily_greetings := true
## Som ligado e velocidade do texto (índice em SettingsStore.TEXT_SPEEDS). Vêm das Configurações.
var sound_enabled := true
var text_speed_index := 0
