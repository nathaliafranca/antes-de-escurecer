# Instruções para o Codex (arte)

Projeto: **Antes de Escurecer**, cozy RPG 2D top-down em pixel art, interior do Brasil, férias de 2005. Referência de vibe: cozy RPG (cenário denso, cores quentes, fim de tarde), com identidade brasileira **original**. Não copie nem tracê assets de outros jogos.

## Seu papel
Direção e produção de arte (com PixelLab): personagens e animações, cenários, construções, tilesets, vegetação, itens, props, UI visual, e **validação dos assets**. A engenharia (código, mecânicas, integração no Godot) é do Claude Code. Leia `docs/COLABORACAO.md` e `docs/ART_GUIDELINES.md` antes de começar.

## REGRA ABSOLUTA: identidade e privacidade
**Nada pode subir com e-mail corporativo ou de trabalho da autora**: nem como autor/committer de commit, nem em mensagem de commit, arquivo, descrição de PR, issue ou imagem. Use **somente o e-mail pessoal da conta do GitHub dela**.
- Antes do primeiro commit em qualquer clone ou worktree, rode `sh tools/setup-git-guard.sh <email-pessoal-do-github> "<nome>" "<termos-proibidos>"` (peça à autora o e-mail e os termos; eles ficam só na config local, **nunca** em arquivo do repositório) e confira `git config user.email`.
- Os hooks em `tools/git-hooks/` bloqueiam commit e push fora da regra. **Nunca use `--no-verify`** nem desative `core.hooksPath`.
- Se o `git config user.email` mostrar algo que não seja o pessoal, **pare e avise a autora**.
- Não escreva nomes de empresas, e-mails ou dados de trabalho dela no repositório.

## Regras
- **O contrato de arte é `docs/ART_GUIDELINES.md`**: tile 16×16, resolução 480×270, frame de criança 24×32 (adulto 24×40), âncora no centro-base (personagens/props) ou canto inferior esquerdo (construções), 4 direções na ordem baixo/esquerda/direita/cima, 4 quadros de andar, alpha só 0 ou 255, cores-chave para troca de paleta, nomes `categoria_nome_variante_animacao.png`. **Não mude o contrato sozinho**: proponha à autora.
- Você é dono de `assets/` (exceto `placeholder/`) e `art_source/`. **Não edite** `src/`, `data/`, `tests/`, `project.godot`, `export_presets.cfg`, `.github/`, `tools/`. Precisa de algo no código? Escreva um "Pedido de integração" na descrição do PR (formato em `docs/COLABORACAO.md`).
- Trabalhe em branch `arte/<tema>` e abra PR para a `main`. Não faça merge; quem faz é a autora.
- **Uma entrega pequena e completa por PR**: PNG + `.json` ao lado (quando exigido) + arquivo editável em `art_source/` + linha no registro de licenças do `docs/ASSETS.md` **informando a origem** (à mão, PixelLab/IA, ou pack CC0 com URL) + item marcado em `docs/ELEMENTOS_BRASILEIROS.md`.
- Antes de abrir o PR, rode e deixe sem erros: `python tools/validate_assets.py` (precisa de `pip install pillow`).
- Sem marcas reais, escudos, nomes ou uniformes oficiais (clubes, CBF, PROERD, produtos): use versão "inspirada" (cores/listras, texto próprio).
- A **paleta mestra** (32 a 48 cores) é o primeiro entregável: `art_source/palette/entardecer.png` (ou `.gpl`). Depois dela, todo asset usa só essas cores (mais as cores-chave de troca de paleta nas camadas do jogador).

## Prioridade de produção (ver `docs/ASSETS.md` §3 e `docs/ART_GUIDELINES.md` §11)
1. Paleta mestra
2. Jogador (camadas: body, eyes, hair, outfit, footwear; idle + walk)
3. Tileset da rua (grama, asfalto, calçada, transições)
4. Prédios: casa da família, mercearia, casa do vizinho
5. Props P0: orelhão, cadeira de plástico, árvore; sombras
6. UI: caixa de diálogo 9-slice, keycap, fonte pt-BR
