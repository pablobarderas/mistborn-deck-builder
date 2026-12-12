"""Regresión de vínculos de autoría. No necesita escaneos ni Godot."""

import json
import shutil
import subprocess
import sys
import unittest
from copy import deepcopy
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
SCRIPT = ROOT / "tools/market_drafts.py"
sys.path.insert(0, str(SCRIPT.parent))
import market_drafts as drafts  # noqa: E402
import market_costs as costs  # noqa: E402


class MarketDraftsTest(unittest.TestCase):
    def test_partition_and_cli(self):
        actual = drafts.report()
        self.assertEqual(actual["estado"], "inventario_no_admitido")
        linked, missing = actual["borradores"], actual["sin_vinculo"]
        self.assertEqual((linked["disenos"], linked["copias"]), (16, 20))
        self.assertEqual((missing["disenos"], missing["copias"]), (49, 62))
        self.assertEqual([r["coste_compra"] for r in linked["detalle"]],
                         [4, 5, 8, 3, 8, 5, 3, 4, 4, 3, 2, 3, 4, 3, 8, 3])
        ids = [row["id"] for row in linked["detalle"] + missing["detalle"]]
        self.assertCountEqual(ids, [row["id"] for row in drafts.inventory.audit_rows()])
        self.assertEqual([(r["id"], r["id_carta"]) for r in linked["detalle"]
                          if r["id"] != r["id_carta"]], [("mercado_03_f01_derecha", "perseguir")])
        with TemporaryDirectory() as folder:
            result = subprocess.run([sys.executable, "-B", SCRIPT], cwd=folder,
                                    capture_output=True, check=True)
        self.assertEqual(json.loads(result.stdout), actual)
        self.assertEqual(result.stderr, b"")

    def test_cli_rejects_missing_file(self):
        with TemporaryDirectory() as tmp:
            root = Path(tmp)
            for source in (SCRIPT, SCRIPT.with_name("market_inventory.py"),
                           SCRIPT.with_name("market_costs.py"), costs.READINGS,
                           drafts.inventory.AUDIT, drafts.inventory.INVENTORY):
                target = root / source.relative_to(ROOT)
                target.parent.mkdir(parents=True, exist_ok=True)
                shutil.copyfile(source, target)
            result = subprocess.run([sys.executable, "-B", root / "tools/market_drafts.py"],
                                    capture_output=True)
            self.assertNotEqual(result.returncode, 0)
            self.assertEqual(result.stdout, b"")
            self.assertIn(b"sobrevivir.json", result.stderr)
            self.assertNotIn(b"Traceback", result.stderr)

    def test_cost_order(self):
        rows = drafts.inventory.audit_rows()
        expected = costs.read_costs(rows)
        self.assertEqual(len(expected), 65)
        lines = costs.READINGS.read_text(encoding="utf-8").splitlines()
        for header in (costs.FIRST_COSTS, costs.OTHER_COSTS):
            i = lines.index(header) + 2
            lines[i], lines[i + 3] = lines[i + 3], lines[i]
        with TemporaryDirectory() as folder:
            path = Path(folder) / "readings.md"
            path.write_text("\n".join(lines), encoding="utf-8")
            self.assertEqual(costs.read_costs(rows, path), expected)

    def test_invalid_readings(self):
        rows = drafts.inventory.audit_rows()
        original = costs.READINGS.read_text(encoding="utf-8")
        lines = original.splitlines()
        first = lines[lines.index(costs.FIRST_COSTS) + 2]
        second = lines[lines.index(costs.OTHER_COSTS) + 2]
        for old, new in (
            (first, ""), (first, first + "\n" + first),
            ("| 1 izq. | 4 |", "| 1 der. | 4 |"),
            ("| 2 der. | Lanzamonedas", "| 2 izq. | Lanzamonedas"),
            ("| 1 izq. | 4 |", "| 1 izq. | 4.0 |"),
            (second, ""), (second, second + "\n" + second),
            (costs.OTHER_COSTS, costs.OTHER_COSTS + "\n" + costs.OTHER_COSTS),
            ("## Lote 2 · mercado.2.png", "## Lote 2 · mercado.3.png"),
            ("mercado_02_f01_", "mercado_03_f01_"),
            ("| Perseguir | 1 | 3 |", "| Otra | 1 | 3 |"),
            ("| Perseguir | 1 | 3 |", "| Perseguir | 2 | 3 |"),
            ("| Perseguir | 1 | 3 |", "| Perseguir | 1 | -3 |"),
        ):
            with self.subTest(old=old, new=new), TemporaryDirectory() as folder:
                self.assertIn(old, original)
                path = Path(folder) / "readings.md"
                path.write_text(original.replace(old, new, 1), encoding="utf-8")
                with self.assertRaises(ValueError):
                    costs.read_costs(rows, path)

    def test_atium_symbol(self):
        for stem in ("equilibrio", "conservar", "ruina"):
            doc = drafts.read_json(ROOT / "data" / (stem + ".json"))
            row = next(r for r in drafts.inventory.audit_rows() if r["id"] == drafts.DRAFTS[stem])
            self.assertEqual(row["clase_auditoria"], "atium")
            for invalid in ([], ["bronce"], ["atium", "acero"]):
                doc["cartas"][0]["metales"] = invalid
                with self.assertRaisesRegex(ValueError, "símbolo"):
                    drafts.check_draft(stem, doc, row, doc["fuentes"][0]["sha256"], 8)

    def test_inventory(self):
        original = drafts.read_json(drafts.inventory.INVENTORY)
        for key, value in (("id", original["disenos"][1]["id"]), ("fila", True),
                           ("copias_declaradas", 2.0), ("ejecucion", "aprobada")):
            with self.subTest(key=key), self.assertRaises(ValueError):
                data = deepcopy(original)
                data["disenos"][0][key] = value
                drafts.check_inventory(data)
        for sources in (None, [], original["fuentes"][::-1], [None] * 9):
            with self.assertRaises(ValueError):
                drafts.check_inventory(dict(original, fuentes=sources))
        with patch.dict(drafts.DRAFTS, {"otra": drafts.DRAFTS["soldado"]}):
            with self.assertRaises(ValueError):
                drafts.report()

    def test_crossed_fields(self):
        data = drafts.read_json(ROOT / "data/perseguir.json")
        row = next(r for r in drafts.inventory.audit_rows() if r["id"] == drafts.DRAFTS["perseguir"])
        digest = data["fuentes"][0]["sha256"]
        for path, invalid in (
            (["idioma"], "en"), (["id_catalogo"], "otro"), (["cartas"], data["cartas"] * 2),
            (["cartas", 0, "coste_compra"], 4), (["cartas", 0, "coste_compra"], 3.0),
            (["cartas", 0, "coste_compra"], "3"), (["cartas", 0, "coste_compra"], True),
            (["cartas", 0, "id"], row["id"]), (["cartas", 0, "nombre"], "Soldado"),
            (["cartas", 0, "tipo"], "aliado"), (["cartas", 0, "cantidad"], True),
            (["cartas", 0, "cantidad"], 1.0), (["cartas", 0, "cantidad"], 2),
            (["cartas", 0, "revision", "estado"], "verificada"),
            (["cartas", 0, "fuentes", 0, "id"], "src_005_mercado_3_local"),
            (["cartas", 0, "fuentes", 0, "localizador"], "mercado.3.png, fila 1 derechaX"),
            (["cartas", 0, "fuentes", 0, "localizador"], "mercado.3.png, fila 1 izquierda"),
            (["fuentes"], []), (["fuentes", 0, "sha256"], "a" * 64),
            (["fuentes", 0, "ruta"], "res://evidencia_local/src_005/mercado.2.png"),
            (["fuentes", 0, "tipo"], "web"), (["fuentes", 0, "url"], "externa"),
        ):
            with self.subTest(path=path, invalid=invalid), self.assertRaises(ValueError):
                changed = deepcopy(data)
                target = changed
                for field in path[:-1]:
                    target = target[field]
                target[path[-1]] = invalid
                drafts.check_draft("perseguir", changed, row, digest, 3)

    def test_missing_and_invalid_files(self):
        with TemporaryDirectory() as tmp:
            folder = Path(tmp)
            for raw in (None, b"{", b'{"a":{"x":1,"x":2}}', b'{"a":NaN}', b"\xff", b"[]"):
                path = folder / "sobrevivir.json"
                if raw is not None:
                    path.write_bytes(raw)
                    if raw != b"[]":
                        with self.assertRaises(ValueError):
                            drafts.read_json(path)
                with self.subTest(raw=raw), self.assertRaisesRegex(ValueError, "sobrevivir.json"):
                    drafts.report(folder)


if __name__ == "__main__":
    unittest.main()
