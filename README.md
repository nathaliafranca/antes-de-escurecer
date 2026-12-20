# Antes de Escurecer

Cozy RPG top-down em pixel art: a vida de uma criança num bairro do interior do Brasil, nas férias de 2005.
Dois reais no bolso, uma tarde livre e a mãe prestes a chamar.

**Status:** planejamento / M0 (fundação). Ainda não jogável.

- Engine: Godot 4.x (GDScript)
- Alvo: navegador (web) e Windows
- Planejamento: [docs/PLANEJAMENTO.md](docs/PLANEJAMENTO.md)
- Decisões técnicas: [docs/DECISOES.md](docs/DECISOES.md)
- Elementos brasileiros (lista de acompanhamento): [docs/ELEMENTOS_BRASILEIROS.md](docs/ELEMENTOS_BRASILEIROS.md)

## Rodar os testes

```
godot --headless --path . -s addons/gut/gut_cmdln.gd -gexit
```
(no Windows via winget, use o executável `Godot_..._console.exe` se o alias `godot` não existir)
