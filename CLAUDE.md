# Instruções para o Claude Code

Projeto: **Antes de Escurecer**, cozy RPG 2D em Godot 4.8 (GDScript), ambientado no interior do Brasil em 2005. Estado atual e decisões: `docs/DECISOES.md`, `docs/PLANEJAMENTO.md`.

## Seu papel
Engenharia: mecânicas, sistemas, missões, eventos, gameplay, testes, build e **integração das artes no Godot**. A arte (criação) é do Codex + PixelLab. Leia `docs/COLABORACAO.md` antes de qualquer trabalho.

## REGRA ABSOLUTA: identidade e privacidade
**Nada pode subir com e-mail corporativo ou de trabalho da autora**: nem como autor/committer de commit, nem em mensagem de commit, arquivo, descrição de PR, issue ou imagem. Use **somente o e-mail pessoal da conta do GitHub dela**.
- Antes do primeiro commit em qualquer clone ou worktree, rode `sh tools/setup-git-guard.sh <email-pessoal-do-github> "<nome>" "<termos-proibidos>"` (peça à autora o e-mail e os termos; eles ficam só na config local, **nunca** em arquivo do repositório) e confira `git config user.email`.
- Os hooks em `tools/git-hooks/` bloqueiam commit e push fora da regra. **Nunca use `--no-verify`** nem desative `core.hooksPath`.
- Se o `git config user.email` mostrar algo que não seja o pessoal, **pare e avise a autora**.
- Não escreva nomes de empresas, e-mails ou dados de trabalho dela no repositório.

## Regras
- Dono de `src/`, `data/`, `tests/`, `addons/`, `project.godot`, `export_presets.cfg`, `.github/`, `tools/`. **Não edite** `assets/` (exceto `assets/placeholder/`) nem `art_source/` sem combinar.
- Trabalhe em branch (`eng/<tema>`) e abra PR. Não faça merge na `main`; quem faz é a autora.
- **Regra de negócio** (números de paciência, tempos, velocidades, gatilhos) só muda com aprovação da autora; valores novos entram como provisórios em `data/config/balance.tres` e são registrados em `docs/DECISOES.md`.
- Medidas, âncoras, camadas e nomes de arte: `docs/ART_GUIDELINES.md` (contrato). Não altere sem aprovação da autora.
- Não use assets proprietários de outros jogos. Camisas de clube/seleção/PROERD: só versão "inspirada" (ver `docs/ELEMENTOS_BRASILEIROS.md`).
- Código em inglês, textos do jogo em pt-BR. Evite abstração prematura; lógica de regras em classes puras testáveis; comunicação por signals (`EventBus`).
- Dados em formato que não é recurso do Godot (`.txt`, `.json`) precisam entrar no `include_filter` de `export_presets.cfg`.

## Comandos
```
godot --headless --path . --import
godot --headless --path . -s addons/gut/gut_cmdln.gd -gexit      # testes (devem passar)
python tools/validate_assets.py                                  # valida os assets
```
(No Windows via winget, use `Godot_v4.8-stable_win64_console.exe` se não houver o alias `godot`.)

## Ao terminar uma tarefa
Informe arquivos criados/alterados, testes rodados e o que ficou pendente. Atualize `docs/DECISOES.md` se houve decisão relevante.
