# Pedidos de arte (engenharia → Codex)

Lista do que o jogo já usa com arte **provisória** (em `assets/placeholder/`) e o que o Codex precisa entregar. A troca é só de arquivo: o código e os `.tres` já apontam para os nomes abaixo; ao entregar a arte definitiva, mantenha o contrato de `docs/ART_GUIDELINES.md` (pixel art, sem filtro, fundo transparente) e avise a engenharia para trocar o caminho no `.tres`.

## Saco de lixo — entregue (PR #25) e integrado
Ícone, saco na mão (camada de sobreposição 96×128), braço do descarte, saco girando e lixeira vazia/cheia vieram do Codex e já estão no jogo. Para um item novo carregável (ex.: sacola de compras) o formato é o mesmo: camada 96×128 de sobreposição (4 quadros × 4 direções, item já na mão), ícone 16×16 e, se houver arremesso, o braço e o item girando.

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
| Sacola de compras na mão | não aparece na mão (só ícone) | camada de sobreposição 96×128 como `char_player_saco_walk`; engenharia cria o `CarryItem` |
| Seu Zé, vó e mãe | arte atual | ver seção NPCs: nenhuma mudança de código ao trocar |

## Casa interativa
- **Foto da estante** (inspeção ampliada): hoje `assets/placeholder/ui_foto_estante.png` (recorte de 18×16 da prévia). Pedido: foto de aniversário (a criança dormindo antes do parabéns), ~48×40.
- **Canal "chiado" da TV** (imagem com interferência): um quadro extra em `fx_tv_casa` (22×12).
- **Sofá com a criança sentada**: hoje usa o clipe `sentar` da cadeira; se quiser pose própria de sofá, 4 quadros 24×32.

## Bairro ao entardecer
- **Luzes** (`fx_bairro_luzes`, 4 quadros): hoje só cobrem x 0 a 480; a rua tem 768 px. Faltam as janelas e os postes da parte direita (vizinho, postes em x 512 e 720).
- **Retrato da vizinha** (48×48 + expressões) e **sprite dos amigos** (hoje montados por código a partir da criança).
- **Pose da mãe no portão** (ver PR do chamado da mãe).

## Chamado da mãe no portão
- **Pose da mãe chamando** (mão em concha na boca ou na cintura), 4 quadros 24×40 voltada para a rua; hoje ela usa o quadro parado olhando para baixo.
