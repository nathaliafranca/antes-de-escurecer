# Colaboração entre agentes (Claude Code e Codex)

Duas IAs trabalham neste repositório, coordenadas pela **autora do projeto** (única pessoa que decide). Nenhuma das IAs enxerga as conversas da outra: **o repositório é o ponto de encontro**. O que não está nele não foi combinado.

## 1. Papéis

| Quem | Responsável por |
|---|---|
| **Autora** | Visão, regras de negócio, aprovação de decisões, revisão e merge de PRs |
| **Codex + PixelLab** | Direção e produção de arte: personagens, animações, cenários, construções, tilesets, vegetação, itens, props, UI visual, validação dos assets |
| **Claude Code** | Engenharia: mecânicas, sistemas, missões, eventos, gameplay, testes, build, integração das artes no Godot |

**Compartilhado:** integração das artes no Godot, compatibilidade entre sistemas, prevenção de conflitos de arquivo. Na prática: a arte **entrega**, a engenharia **integra** (seção 4).

## 2. Donos das pastas

| Pasta / arquivo | Dono | Quem mais pode editar |
|---|---|---|
| `assets/` (exceto `placeholder/`), `art_source/` | Codex | — |
| `assets/placeholder/` | Claude | — (some quando a arte final entrar) |
| `src/`, `data/`, `tests/`, `addons/` | Claude | — |
| `project.godot`, `export_presets.cfg`, `.github/`, `tools/` | Claude | Codex só mediante combinado |
| `docs/ART_GUIDELINES.md` | **Os dois (contrato)** | Mudança só com aprovação da autora e aviso aos dois |
| `docs/ASSETS.md`, `docs/ELEMENTOS_BRASILEIROS.md` | Codex (status e registro de licenças) | Claude pode editar o que for técnico |
| `docs/DECISOES.md` | Claude | Codex pode propor decisões de arte |
| `docs/COLABORACAO.md`, `CLAUDE.md`, `AGENTS.md` | Autora | Só alteram com pedido dela |

**Regra de ouro:** não edite arquivo de outro dono sem combinar. Se precisar, abra uma **solicitação** (seção 5).

## 3. Fluxo de trabalho

1. **Uma tarefa por vez, com critérios de aceitação** (a autora define ou aprova).
2. **Um branch por tarefa**, nunca direto na `main`:
   - arte: `arte/<tema>` (ex.: `arte/tileset-rua`)
   - engenharia: `eng/<tema>` (ex.: `eng/integra-jogador`)
3. **Pull request** para a `main`, com descrição: o que mudou, como validar, o que ficou pendente.
4. O **CI** roda sozinho (testes do jogo e validador de assets). PR com CI vermelho não é mesclado.
5. A **autora revisa e faz o merge**. Os agentes não fazem merge na `main`.
6. Pedidos entre agentes e decisões ficam **escritos** (descrição do PR, `docs/`), não só em conversa.

Trabalhando em paralelo na mesma máquina: use pastas separadas com `git worktree` (ex.: `git worktree add ../antes-arte arte/tileset-rua`), para um não sobrescrever o outro.

## 4. Entrega de arte e integração

**Pacote de entrega (por asset):**
- [ ] PNG no formato e tamanho do contrato (`ART_GUIDELINES.md`)
- [ ] `.json` ao lado (obrigatório em construções; props, vegetação e tilesets com colisão/interação/índice)
- [ ] Arquivo editável em `art_source/`
- [ ] Linha no registro de licenças do `ASSETS.md`, **com a origem** (feito à mão, gerado com PixelLab/IA, pack CC0 com URL)
- [ ] Item marcado no `ELEMENTOS_BRASILEIROS.md`, se for o caso
- [ ] Commits com o e-mail pessoal (ver seção 8)
- [ ] `python tools/validate_assets.py` sem erros

**Integração (Claude):** ao receber um pacote que passa no validador, o Claude liga a arte no Godot (cenas, colisão, y-sort, importação), roda os testes e abre o PR de integração. O que o código precisa mudar está na seção 12 do `ART_GUIDELINES.md`.

**Pedido de integração (Codex → Claude):** na descrição do PR de arte, escreva "Pedido de integração:" com o que deve ser ligado e onde.

## 5. Solicitações entre agentes

Formato curto, na descrição do PR ou em issue do GitHub:

```
De: <Codex|Claude>   Para: <Claude|Codex>
Preciso de: <o quê>
Por quê: <qual tarefa depende disso>
Formato/critério: <tamanho, nome do arquivo, comportamento esperado>
Prazo/prioridade: <P0..P3>
```

## 6. Definição de "pronto"

**Arte:** passa no validador, tem `.json` e arquivo editável, está registrada (licença e origem), foi vista sobre o fundo do jogo em 4× (1920×1080).
**Engenharia:** testes passam, o jogo abre sem erros, mudança de regra de negócio foi aprovada e registrada em `DECISOES.md`, build exporta.

## 7. Comandos úteis

```
# testes do jogo (Godot 4.8)
godot --headless --path . --import
godot --headless --path . -s addons/gut/gut_cmdln.gd -gexit

# validar assets (precisa de Pillow: pip install pillow)
python tools/validate_assets.py
python tools/validate_assets.py assets/sprites/buildings    # só uma pasta

# testar o validador
python -m unittest discover -s tools -v
```

## 8. Regra absoluta: identidade e privacidade

**Nada pode subir com e-mail corporativo ou de trabalho da autora**, em nenhum lugar (autor/committer, mensagem de commit, arquivos, descrição de PR, issues, imagens). Só o e-mail pessoal da conta do GitHub dela.

Como é garantido:
1. **Por clone/worktree:** `sh tools/setup-git-guard.sh <email-pessoal> "<nome>" "<termos-proibidos>"` fixa a identidade, guarda a lista de e-mails e termos proibidos **só na config local** (`.git/config`, nada vai para o repositório) e ativa `core.hooksPath=tools/git-hooks`.
2. **`pre-commit`**: bloqueia se autor/committer não forem e-mails pessoais permitidos ou se as linhas adicionadas tiverem termo proibido.
3. **`commit-msg`**: bloqueia termo proibido na mensagem.
4. **`pre-push`**: confere todos os commits que seriam enviados (autor, committer, mensagem e conteúdo). É a última barreira (cobre rebase e cherry-pick).
5. **Nunca** `--no-verify`; nunca desativar os hooks. Se a identidade estiver errada, pare e avise a autora.
6. A configuração do Git global desta máquina pode ter o e-mail de trabalho: **não confie nela**; confira `git config user.email` em cada clone.

Os hooks valem só nos clones onde o setup foi rodado. Em um clone novo (por exemplo o do Codex), rodar o setup é o **primeiro passo**.

## 9. O que exige aprovação da autora

- Qualquer número de regra de negócio (paciência, tempos, velocidades, etc.).
- Mudança no contrato de arte (`ART_GUIDELINES.md`): tamanho de tile/frame, âncoras, ordem de camadas, paleta.
- Assets de terceiros ou de IA sem origem registrada; uso de marcas reais (clubes, CBF, PROERD, produtos).
- Trocar ferramenta, versão do Godot ou plugin.
