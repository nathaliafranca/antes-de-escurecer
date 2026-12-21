"""Testes do gerador do jogador. Rodar: python -m unittest discover -s tools -v"""
import json
import re
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import build_player as b  # noqa: E402


class BuildPlayerTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.files = b.outputs()
        cls.appearance = cls.files[b.OUT_APPEARANCE]
        cls.clips = cls.files[b.OUT_CLIPS]
        cls.seq = json.loads(b.SEQ.read_text(encoding="utf-8"))

    def test_seis_camadas_com_o_acessorio_por_ultimo(self):
        order = re.search(r'layers = Array\[ExtResource\("l"\)\]\(\[(.*?)\]\)', self.appearance).group(1)
        ids = re.findall(r'SubResource\("layer_(\w+)"\)', order)
        self.assertEqual(ids, ["body", "footwear", "outfit", "eyes", "hair_front", "accessory"])

    def test_calcado_tem_variantes_por_estado(self):
        for state in ("idle", "broken", "fixed"):
            self.assertIn(f'&"{state}": {{', self.appearance)

    def test_acessorio_so_tem_consertar_e_comemorar(self):
        block = re.search(r'\[sub_resource type="Resource" id="layer_accessory"\](.*?)(?=\n\[resource\])', self.appearance, re.S).group(1)
        self.assertIn('&"consertar"', block)
        self.assertIn('&"comemorar"', block)
        self.assertNotIn('&"sentar"', block)
        self.assertNotIn("idle =", block)

    def test_todas_as_texturas_referenciadas_existem(self):
        paths = re.findall(r'path="res://(assets/[^"]+\.png)"', self.appearance)
        self.assertGreaterEqual(len(paths), 30)
        for p in paths:
            self.assertTrue((b.ROOT / p).exists(), p)

    def test_ids_de_recurso_unicos(self):
        ids = re.findall(r'\[ext_resource [^\]]*id="([^"]+)"', self.appearance)
        self.assertEqual(len(ids), len(set(ids)))

    def test_clipes_trazem_ordem_tempo_e_quadros_sentados(self):
        self.assertIn('"order": [0, 1, 2, 1, 2, 3]', self.clips)
        self.assertIn('"frame_ms": 180', self.clips)
        self.assertIn('"seated": [2, 3]', self.clips)
        self.assertIn("offset_standing = Vector2(0, 6)", self.clips)
        self.assertIn("offset_seated = Vector2(0, 3)", self.clips)

    def test_nada_depende_de_art_source(self):
        self.assertNotIn("art_source", self.appearance + self.clips)

    def test_arquivos_do_repositorio_estao_em_dia(self):
        self.assertEqual(b.main(["--check"]), 0)


if __name__ == "__main__":
    unittest.main()
