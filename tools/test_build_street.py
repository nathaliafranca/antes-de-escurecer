"""Testes do gerador do cenário. Rodar: python -m unittest discover -s tools -v"""
import json
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import build_street as b  # noqa: E402


class BuildStreetTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.data = json.loads(b.build())

    def test_85_objetos_nas_quatro_camadas_sem_o_varal_de_baixo(self):
        self.assertEqual(len(self.data["objects"]), 85)
        layers = {}
        for o in self.data["objects"]:
            layers[o["layer"]] = layers.get(o["layer"], 0) + 1
        self.assertEqual(layers, {"ground": 40, "entities": 37, "overhead": 5, "roof": 3})

    def test_ids_unicos(self):
        ids = [o["id"] for o in self.data["objects"]]
        self.assertEqual(len(ids), len(set(ids)))

    def test_predios_vem_com_a_colisao_dos_32px_de_baixo(self):
        for o in self.data["objects"]:
            if o["origin"] == "bottom_left":
                self.assertEqual(o["footprint"]["h"], 32)
                self.assertEqual(o["footprint"]["y"], o["canvas"][1] - 32)

    def test_arvores_trazem_a_copa(self):
        trees = [o for o in self.data["objects"] if o["asset"] in ("veg_arvore_grande", "veg_goiabeira")]
        self.assertEqual(len(trees), 11)
        for t in trees:
            self.assertTrue(t["overhead"].endswith("_overhead.png"))

    def test_nada_depende_de_art_source(self):
        self.assertNotIn("art_source", json.dumps(self.data))

    def test_arquivo_do_repositorio_esta_em_dia(self):
        self.assertEqual(b.main(["--check"]), 0)


if __name__ == "__main__":
    unittest.main()
