"""Testes do gerador de interiores. Rodar: python -m unittest discover -s tools -v"""
import json
import re
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import build_interiors as b  # noqa: E402


class BuildInteriorsTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.files = b.outputs()

    def test_gera_tileset_e_sala_da_casa_e_da_mercearia(self):
        names = {p.name for p in self.files}
        for room in ("casa", "mercearia"):
            self.assertIn(f"interior_{room}.tres", names)
            self.assertIn(f"{room}.json", names)

    def test_tileset_tem_os_100_tiles_com_nome(self):
        text = next(t for p, t in self.files.items() if p.name == "interior_casa.tres")
        self.assertEqual(len(re.findall(r"^\d+:\d+/0/custom_data_0 = \"\d+\"$", text, re.M)), 100)

    def test_sala_da_casa(self):
        room = json.loads(next(t for p, t in self.files.items() if p.name == "casa.json"))
        self.assertEqual(room["size"], [352, 192])
        self.assertEqual(room["spawn"], [176, 167])
        self.assertEqual(len(room["grid"]), 12)
        self.assertEqual(len(room["props"]), 12)
        self.assertEqual(sorted(p["id"] for p in room["props"] if p["kind"] == "npc"), ["avo", "mae"])

    def test_sala_da_mercearia(self):
        room = json.loads(next(t for p, t in self.files.items() if p.name == "mercearia.json"))
        self.assertEqual(len(room["props"]), 10)
        self.assertEqual([p["id"] for p in room["props"] if p["kind"] == "npc"], ["vendeiro"])
        self.assertEqual(room["spawn"], [176, 167])

    def test_propostas_de_interacao_respeitam_a_regra_do_contrato(self):
        for name in ("casa.json", "mercearia.json"):
            self._check_interactions(json.loads(next(t for p, t in self.files.items() if p.name == name)))

    def _check_interactions(self, room):
        for p in room["props"]:
            if p["interaction"] is None or p["kind"] == "npc":
                continue
            ix, iy, iw, ih = p["interaction"]["rect"]
            w, h = p["canvas"]
            x = ix - (p["base"][0] - w / 2)
            y = iy - (p["base"][1] - h)
            self.assertTrue(0 <= y <= h and y + ih <= h + 16 and -8 <= x and x + iw <= w + 8, p["id"])

    def test_arquivos_do_repositorio_estao_em_dia(self):
        self.assertEqual(b.main(["--check"]), 0)


if __name__ == "__main__":
    unittest.main()
