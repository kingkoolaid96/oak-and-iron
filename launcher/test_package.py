import hashlib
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


if __name__ == "__main__":
    unittest.main()
