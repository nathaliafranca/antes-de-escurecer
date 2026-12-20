# Antes de Escurecer

Cozy RPG top-down em pixel art: a vida de uma criança num bairro do interior do Brasil, nas férias de 2005.
Dois reais no bolso, uma tarde livre e a mãe prestes a chamar.

**Status:** planejamento / M0 (fundação). Ainda não jogável.

- Engine: Godot 4.x (GDScript)
- Alvo: navegador (web) e Windows
- Planejamento: [docs/PLANEJAMENTO.md](docs/PLANEJAMENTO.md)
- Decisões técnicas: [docs/DECISOES.md](docs/DECISOES.md)
- Colaboração entre agentes (Claude Code e Codex): [docs/COLABORACAO.md](docs/COLABORACAO.md)
- Contrato de arte: [docs/ART_GUIDELINES.md](docs/ART_GUIDELINES.md)
- Elementos brasileiros (lista de acompanhamento): [docs/ELEMENTOS_BRASILEIROS.md](docs/ELEMENTOS_BRASILEIROS.md)

## Antes de commitar (regra absoluta)

Só com o e-mail pessoal do GitHub. Em cada clone: `sh tools/setup-git-guard.sh <email-pessoal> "<nome>" "<termos-proibidos>"`. Detalhes em [docs/COLABORACAO.md](docs/COLABORACAO.md) (seção 8).

## Rodar os testes

```
godot --headless --path . -s addons/gut/gut_cmdln.gd -gexit
```
(no Windows via winget, use o executável `Godot_..._console.exe` se o alias `godot` não existir)

## Gerar a build

1. No Godot: **Editor → Gerenciar Templates de Exportação → Baixar e Instalar** (uma vez só).
2. **Projeto → Exportar**, escolha **Web** (navegador, pasta `build/web/`) ou **Windows** (`build/windows/`).
3. Web: para testar localmente, sirva a pasta `build/web/` com um servidor (ex.: `python -m http.server`) e abra `http://localhost:8000`. No itch.io, envie a pasta zipada como "HTML".

As configurações estão em `export_presets.cfg` (a pasta `build/` não vai para o Git).
