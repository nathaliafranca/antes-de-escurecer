"""Testes do validador de assets. Rodar: python -m unittest discover -s tools -v"""
import json
import sys
import tempfile
import unittest
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).parent))
import validate_assets as v  # noqa: E402


def png(path: Path, size, color=(10, 20, 30, 255), mode="RGBA"):
    path.parent.mkdir(parents=True, exist_ok=True)
    Image.new(mode, size, color if mode == "RGBA" else color[:3]).save(path)


class ValidatorTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.assets = Path(self.tmp.name) / "assets"
        self.old_assets, self.old_root = v.ASSETS, v.ROOT
        v.ASSETS, v.ROOT = self.assets, Path(self.tmp.name)
        v.PALETTE_DIR = Path(self.tmp.name) / "art_source" / "palette"

    def tearDown(self):
        v.ASSETS, v.ROOT = self.old_assets, self.old_root
        self.tmp.cleanup()

    def run_v(self, *files):
        return v.validate([self.assets])

    def test_camada_do_jogador_correta_passa(self):
        png(self.assets / "sprites/characters/player/body/char_player_body_base_walk.png", (96, 128))
        png(self.assets / "sprites/characters/player/body/char_player_body_base_idle.png", (24, 128))
        self.assertEqual(self.run_v().errors, [])

    def test_tamanho_errado_do_walk(self):
        png(self.assets / "sprites/characters/player/body/char_player_body_base_walk.png", (64, 96))
        self.assertTrue(any("largura" in e or "altura" in e for e in self.run_v().errors))

    def test_nome_invalido(self):
        png(self.assets / "sprites/props/Prop Orelhão.png", (16, 32))
        self.assertTrue(any("nome inválido" in e for e in self.run_v().errors))

    def test_prefixo_desconhecido(self):
        png(self.assets / "sprites/props/coisa_orelhao.png", (16, 32))
        self.assertTrue(any("prefixo" in e for e in self.run_v().errors))

    def test_alpha_semitransparente_e_erro(self):
        png(self.assets / "items/item_prego.png", (16, 16), (1, 2, 3, 128))
        self.assertTrue(any("semitransparente" in e for e in self.run_v().errors))

    def test_png_sem_alpha_e_erro(self):
        png(self.assets / "items/item_prego.png", (16, 16), (1, 2, 3, 255), mode="RGB")
        self.assertTrue(any("RGBA" in e for e in self.run_v().errors))

    def test_item_deve_ser_16x16(self):
        png(self.assets / "items/item_prego.png", (20, 16))
        self.assertTrue(any("16×16" in e for e in self.run_v().errors))

    def test_prop_largura_impar(self):
        png(self.assets / "sprites/props/prop_orelhao.png", (15, 32))
        self.assertTrue(any("par" in e for e in self.run_v().errors))

    def test_construcao_exige_json(self):
        png(self.assets / "sprites/buildings/bld_casa.png", (160, 96))
        self.assertTrue(any("falta o arquivo .json" in e for e in self.run_v().errors))

    def test_construcao_completa_passa(self):
        base = self.assets / "sprites/buildings"
        png(base / "bld_casa.png", (160, 96))
        png(base / "bld_casa_overhead.png", (160, 96), (0, 0, 0, 0))
        (base / "bld_casa.json").write_text(json.dumps({
            "canvas": [160, 96], "origin": "bottom_left",
            "footprint": {"x": 0, "y": 64, "w": 160, "h": 32},
            "interaction": [{"id": "porta", "x": 72, "y": 80, "w": 16, "h": 16}],
            "overhead": "bld_casa_overhead.png"}))
        self.assertEqual(self.run_v().errors, [])

    def _bld(self, interaction):
        base = self.assets / "sprites/buildings"
        png(base / "bld_casa.png", (160, 96))
        (base / "bld_casa.json").write_text(json.dumps({
            "canvas": [160, 96], "origin": "bottom_left",
            "footprint": {"x": 0, "y": 64, "w": 160, "h": 32}, "interaction": interaction}))
        return self.run_v().errors

    def test_interacao_abaixo_da_base_e_valida(self):
        # exemplo do contrato: ponto no chão logo abaixo da linha de base
        self.assertEqual(self._bld([{"id": "porta", "x": 72, "y": 96, "w": 16, "h": 16}]), [])

    def test_interacao_pode_comecar_acima_da_base_e_invadir_o_chao(self):
        self.assertEqual(self._bld([{"id": "porta", "x": 72, "y": 80, "w": 16, "h": 32}]), [])

    def test_interacao_nao_pode_passar_de_16px_abaixo_da_base(self):
        errs = self._bld([{"id": "porta", "x": 72, "y": 96, "w": 16, "h": 17}])
        self.assertTrue(any("o máximo é 16" in e for e in errs), errs)

    def test_interacao_nao_pode_comecar_abaixo_da_base(self):
        errs = self._bld([{"id": "porta", "x": 72, "y": 97, "w": 16, "h": 8}])
        self.assertTrue(any("começa em y=97" in e for e in errs), errs)

    def test_interacao_acima_do_topo_e_erro(self):
        errs = self._bld([{"id": "porta", "x": 72, "y": -1, "w": 16, "h": 16}])
        self.assertTrue(any("começa em y=-1" in e for e in errs), errs)

    def test_interacao_pode_passar_8px_dos_lados_mas_nao_mais(self):
        self.assertEqual(self._bld([{"id": "a", "x": -8, "y": 96, "w": 16, "h": 16}]), [])
        errs = self._bld([{"id": "a", "x": -9, "y": 96, "w": 16, "h": 16}])
        self.assertTrue(any("dos lados" in e for e in errs), errs)

    def test_interacao_com_tamanho_zero_e_erro(self):
        errs = self._bld([{"id": "a", "x": 10, "y": 96, "w": 0, "h": 16}])
        self.assertTrue(any("positivas" in e for e in errs), errs)

    def test_footprint_continua_exigindo_ficar_dentro_do_canvas(self):
        base = self.assets / "sprites/props"
        png(base / "prop_tv.png", (46, 48))
        (base / "prop_tv.json").write_text(json.dumps({
            "canvas": [46, 48], "origin": "bottom_center",
            "footprint": {"x": 1, "y": 36, "w": 44, "h": 13}}))
        self.assertTrue(any("'footprint' sai do canvas" in e for e in self.run_v().errors))

    def test_footprint_fora_do_canvas(self):
        base = self.assets / "sprites/buildings"
        png(base / "bld_casa.png", (160, 96))
        (base / "bld_casa.json").write_text(json.dumps({
            "canvas": [160, 96], "origin": "bottom_left",
            "footprint": {"x": 0, "y": 80, "w": 160, "h": 32}}))
        self.assertTrue(any("sai do canvas" in e for e in self.run_v().errors))

    def test_canvas_do_json_diferente_da_imagem(self):
        base = self.assets / "sprites/buildings"
        png(base / "bld_casa.png", (160, 96))
        (base / "bld_casa.json").write_text(json.dumps({"canvas": [128, 96], "origin": "bottom_left"}))
        self.assertTrue(any("'canvas'" in e for e in self.run_v().errors))

    def test_cor_fora_da_paleta(self):
        v.PALETTE_DIR.mkdir(parents=True)
        (v.PALETTE_DIR / "entardecer.gpl").write_text("GIMP Palette\n10 20 30 a\n")
        png(self.assets / "items/item_prego.png", (16, 16), (200, 0, 0, 255))
        self.assertTrue(any("paleta mestra" in e for e in self.run_v().errors))

    def test_cor_da_paleta_passa(self):
        v.PALETTE_DIR.mkdir(parents=True)
        (v.PALETTE_DIR / "entardecer.gpl").write_text("GIMP Palette\n10 20 30 a\n")
        png(self.assets / "items/item_prego.png", (16, 16), (10, 20, 30, 255))
        self.assertEqual(self.run_v().errors, [])

    def test_placeholder_e_ignorado(self):
        png(self.assets / "placeholder/Qualquer Coisa.png", (7, 7), (1, 2, 3, 100))
        self.assertEqual(self.run_v().errors, [])


if __name__ == "__main__":
    unittest.main()
