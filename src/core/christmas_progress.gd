class_name ChristmasProgress
extends RefCounted
## A progressão do Natal (lógica pura): quando cada parte aparece, combinando o calendário e a conclusão das
## missões principais. Nada trava para sempre uma data: os dias vêm de `balance.tres` (provisórios, a autora decide).
## Fora do escopo desta rodada: ceia, cartinha, amigo secreto, família, abertura dos presentes e Réveillon.

const BALANCE: BalanceConfig = preload("res://data/config/balance.tres")

## O bairro e a Venda Sol enfeitados (sem neve nem guirlanda).
static func street_decorated(day: int) -> bool:
	return day >= BALANCE.christmas_street_day

## A mãe pede a árvore: a partir do dia configurado e depois da primeira tarefa (o lixo) concluída.
static func tree_available(day: int, chore_done: bool) -> bool:
	return day >= BALANCE.christmas_tree_day and chore_done

## A mãe pede as compras da ceia: depois da árvore pronta e a partir do dia configurado.
static func shop_available(day: int, tree_done: bool) -> bool:
	return day >= BALANCE.christmas_shop_day and tree_done

## Quantos presentes (de 0 a 3) já apareceram perto da árvore: um a mais por dia depois que ela ficou pronta.
static func presents_visible(day: int, tree_done: bool, done_day: int) -> int:
	if not tree_done:
		return 0
	return clampi(day - done_day + 1, 1, 3)
