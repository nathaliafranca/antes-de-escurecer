"""Testes do gerador de TileSet. Rodar: python -m unittest discover -s tools -v"""
import re
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import build_tileset as b  # noqa: E402


class BuildTilesetTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.text = b.build()

    def test_tem_as_128_pecas_da_rua_e_2_provisorias(self):
        self.assertEqual(len(re.findall(r"^\d+:\d+/0 = 0$", self.text, re.M)), 128 + 2)

    def test_cada_peca_da_rua_tem_nome(self):
        self.assertEqual(len(re.findall(r'^\d+:\d+/0/custom_data_0 = "', self.text, re.M)), 128 + 2)

    def test_mascara_vira_peering_bits(self):
        # grama_calcada_005 = N (1) + E (4)  -> top_side e right_side, nada mais
        block = self._block("grama_calcada_005")
        bits = re.findall(r"terrains_peering_bit/(\w+) = 0", block)
        self.assertEqual(sorted(bits), ["right_side", "top_side"])

    def test_miolo_da_grama_tem_os_8_bits(self):
        block = self._block("grama_0")
        self.assertEqual(len(re.findall(r"terrains_peering_bit/", block)), 8)

    def test_so_a_mata_tem_colisao(self):
        solid = re.findall(r"^(\d+:\d+)/0/physics_layer_0", self.text, re.M)
        self.assertEqual(len(solid), 4 + 2)   # 4 matas + 2 provisórias (prédio, árvore)

    def test_modo_match_corners_and_sides(self):
        self.assertIn("terrain_set_0/mode = 0", self.text)
        self.assertIn("terrain_set_1/mode = 0", self.text)

    def test_arquivo_do_repositorio_esta_em_dia(self):
        self.assertEqual(b.main(["--check"]), 0)

    def _block(self, tile_name: str) -> str:
        lines = self.text.splitlines()
        idx = next(i for i, l in enumerate(lines) if l.endswith(f'custom_data_0 = "{tile_name}"'))
        prefix = lines[idx].split("/custom_data_0")[0]
        return "\n".join(l for l in lines if l.startswith(prefix + "/"))


if __name__ == "__main__":
    unittest.main()
