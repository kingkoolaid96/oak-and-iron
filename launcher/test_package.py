import hashlib
import json
from pathlib import Path
import tempfile
import unittest

import package


class AdditionalSourceTests(unittest.TestCase):
    def test_copies_source_archive_and_records_its_digest(self):
        with tempfile.TemporaryDirectory() as temp_dir:
            root = Path(temp_dir)
            source = root / "sdl2-compat-source.tar.gz"
            payload = b"test source archive contents"
            source.write_bytes(payload)
            target = root / "package-sources"
            target.mkdir()

            records = package.copy_additional_sources(target, [source])

            copied = target / source.name
            self.assertEqual(copied.read_bytes(), payload)
            self.assertEqual(
                records,
                [{"filename": source.name, "sha256": hashlib.sha256(payload).hexdigest()}],
            )

    def test_refuses_to_overwrite_a_source_archive(self):
        with tempfile.TemporaryDirectory() as temp_dir:
            root = Path(temp_dir)
            source = root / "sdl2-compat-source.tar.gz"
            source.write_bytes(b"new archive")
            target = root / "package-sources"
            target.mkdir()
            (target / source.name).write_bytes(b"existing archive")

            with self.assertRaises(FileExistsError):
                package.copy_additional_sources(target, [source])


class ProvenanceTests(unittest.TestCase):
    def test_requires_provenance_for_public_build(self):
        with self.assertRaisesRegex(ValueError, "provenance"):
            package.build(Path("engine"), Path("source"), Path("out"), "5.18.0", release=True)

    def test_validates_dependency_disclosure(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "provenance.json"
            data = {
                "engine_source_revision": "test revision",
                "engine_build_configuration": "test flags",
                "toolchain": "test compiler",
                "build_environment": "test OS",
                "dependencies": [{"name": "test", "version": "1", "license": "MIT",
                                  "source": "test source", "notice": "test notice"}],
            }
            path.write_text(json.dumps(data), encoding="utf-8")
            self.assertEqual(package.load_provenance(path), data)
            del data["dependencies"][0]["license"]
            path.write_text(json.dumps(data), encoding="utf-8")
            with self.assertRaisesRegex(ValueError, "license"):
                package.load_provenance(path)


if __name__ == "__main__":
    unittest.main()
