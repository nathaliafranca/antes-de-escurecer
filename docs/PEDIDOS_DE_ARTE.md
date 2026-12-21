# Pedidos de arte (engenharia → Codex)

Lista do que o jogo já usa com arte **provisória** (em `assets/placeholder/`) e o que o Codex precisa entregar. A troca é só de arquivo: o código e os `.tres` já apontam para os nomes abaixo; ao entregar a arte definitiva, mantenha o contrato de `docs/ART_GUIDELINES.md` (pixel art, sem filtro, fundo transparente) e avise a engenharia para trocar o caminho no `.tres`.

## Saco de lixo
| O quê | Arquivo atual (provisório) | Pedido |
|---|---|---|
| Ícone do inventário | `assets/placeholder/item_saco_lixo.png` | 16×16, saco de lixo fechado |
| Saco na mão | `assets/placeholder/carry_saco_lixo.png` | ~10×12, ancorado no **topo-centro** (a alça, onde a mão segura). Uma imagem só serve para as 4 direções. Se quiserem versões por direção (baixo/esquerda/direita/cima), entregar 4 PNGs de mesmo tamanho: a engenharia ajusta `CarryItem` |
| Posições da mão | `data/character/carry_saco_lixo.tres` (`hands`) | Se a arte definitiva pedir outra posição, informar (x, y em px, relativo aos pés; 4 direções) |
| Arremesso (opcional) | desenhado por código (arco de ~0,7 s) | Se quiserem quadros próprios: 3–4 quadros do saco girando, 10×12 |

## NPCs (mãe, vó, Seu Zé)
Ao refazer a arte, manter nomes e medidas, para entrar sem mudança de código:
- Sprites de adulto: quadro **24×40**, âncora centro-base, linhas baixo/esquerda/direita/cima, parado (24×160) e, se houver, andando (96×160).
- Retratos: **48×48**, um por personagem (mãe, vó, Seu Zé), mesmo enquadramento.
- Caminho: `assets/sprites/npcs/<nome>/npc_<nome>_idle.png` e `assets/ui/portraits/` conforme `docs/ASSETS.md`.

## Compras da Vó
| O quê | Hoje | Pedido |
|---|---|---|
| Ícone da nota de R$ 5 (inventário) | `assets/placeholder/item_nota_cinco.png` (provisório) | 16×16, nota de cinco reais (pode derivar de `ui_nota_cinco.png`) |
| Moedas no inventário | as duas usam `item_moeda.png` | 16×16 separados: moeda de 50 e de 10 centavos (derivar de `ui_moeda_50/10`) |
| Sacola de compras na mão | não aparece na mão (só ícone) | mesmo formato do saco de lixo: sprite ~10×12 ancorado na alça; engenharia cria o `CarryItem` |
| Seu Zé, vó e mãe | arte atual | ver seção NPCs: nenhuma mudança de código ao trocar |
