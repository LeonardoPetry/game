"""The art registry (arte/registro.csv) reads whole.

REGRESSÃO: 12 rows had a comma outside quotes in the last column, so a reader
saw 9 or 11 columns and the end of `situacao` (who approved the image) fell out.
"""

import csv
import unittest
from pathlib import Path

REGISTRY = Path(__file__).resolve().parents[2] / "arte" / "registro.csv"


class RegistryTest(unittest.TestCase):
    def test_every_row_has_the_columns_of_the_header(self):
        with REGISTRY.open(encoding="utf-8", newline="") as file:
            rows = csv.reader(file)
            header = next(rows)
            broken = [(rows.line_num, row[0]) for row in rows if len(row) != len(header)]
        self.assertEqual(broken, [])


if __name__ == "__main__":
    unittest.main()
