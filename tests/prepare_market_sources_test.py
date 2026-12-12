"""Comprueba la preparación local con archivos sintéticos y directorios temporales."""

from pathlib import Path
import stat
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import prepare_market_sources as sources  # noqa: E402


class MarketSourcesTest(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.parent = Path(temp.name)
        self.root = self.parent / "evidencia_local"
        self.folder = self.parent / "scans"
        self.folder.mkdir()
        self.sheets = {}
        for name in ("actual/mercado.1.png", "e32/mercado8.png", "mercado.3.png"):
            path = Path("src_005") / name
            original = self.folder / path.name
            original.write_bytes(name.encode())
            self.sheets[path] = sources.digest(original)

    def test_requirements(self):
        paths = {str(p.as_posix()) for p in sources.requirements()}
        self.assertEqual(paths, {"src_005/actual/mercado.1.png", "src_005/actual/mercado.2.png",
                                 "src_005/mercado.3.png", "src_005/e32/mercado.5.png",
                                 "src_005/actual/mercado.6.png", "src_005/e32/mercado8.png"})

    def test_preview_copy_reuse(self):
        wrong = self.parent / "variants"
        wrong.mkdir()
        (wrong / "mercado.1.png").write_bytes(b"variant")
        folders = [wrong, self.folder]
        self.assertEqual(sources.prepare(self.root, folders, self.sheets, False), (3, True))
        self.assertFalse(self.root.exists())
        self.assertEqual(sources.prepare(self.root, folders, self.sheets, True), (3, True))
        self.assertTrue((self.root / ".gdignore").is_file())
        for path, digest in self.sheets.items():
            dest = self.root / path
            self.assertEqual(sources.digest(dest), digest)
            self.assertFalse(dest.samefile(self.folder / path.name))
        self.assertEqual(sources.prepare(self.root, [], self.sheets, True), (0, False))

    def test_missing_copy_prevents_writes(self):
        (self.folder / "mercado.3.png").write_bytes(b"variant")
        with self.assertRaisesRegex(ValueError, "mercado.3.png"):
            sources.prepare(self.root, [self.folder], self.sheets, True)
        self.assertFalse(self.root.exists())

    def test_conflict_prevents_writes(self):
        dest = self.root / "src_005/mercado.3.png"
        dest.parent.mkdir(parents=True)
        dest.write_bytes(b"keep")
        with self.assertRaisesRegex(ValueError, "Destino distinto"):
            sources.prepare(self.root, [self.folder], self.sheets, True)
        self.assertEqual(dest.read_bytes(), b"keep")
        self.assertFalse((self.root / ".gdignore").exists())
        self.assertEqual(list(dest.parent.iterdir()), [dest])

    def test_escape_rejected(self):
        for path in (Path("../outside.png"), self.parent / "outside.png"):
            with self.assertRaises(ValueError):
                sources.prepare(self.root, [self.folder], {path: "0" * 64}, True)
        self.assertFalse(self.root.exists())

    def test_bad_paths(self):
        marker = self.root / ".gdignore"
        marker.mkdir(parents=True)
        with self.assertRaises(ValueError):
            sources.prepare(self.root, [self.folder], self.sheets, True)
        with self.assertRaises(ValueError):
            sources.check_folder(self.folder / "..")
        with patch.object(Path, "lstat") as info:
            info.return_value.st_mode = stat.S_IFDIR
            info.return_value.st_file_attributes = stat.FILE_ATTRIBUTE_REPARSE_POINT
            with self.assertRaises(ValueError):
                sources.check_folder(self.folder)

    def test_changed_source_and_late_conflict(self):
        src = self.folder / "mercado.1.png"
        dest = self.root / src.name
        with self.assertRaises(ValueError):
            sources.install(src, dest, "0" * 64)
        self.assertEqual(list(self.root.iterdir()), [])
        dest.write_bytes(b"late")
        with self.assertRaises(FileExistsError):
            sources.install(src, dest, sources.digest(src))
        self.assertEqual(dest.read_bytes(), b"late")
        self.assertEqual(list(self.root.iterdir()), [dest])


if __name__ == "__main__":
    unittest.main()
