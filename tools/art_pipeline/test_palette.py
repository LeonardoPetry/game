# Tests for palette.py: the palette is read from the art guide (the single source
# of truth for the style) and every processed image is measured against it.
import os
import unittest

import numpy as np

import palette

REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
GUIDE = os.path.join(REPO, "docs", "guia-prompts-arte.md")

SAMPLE = """# Guia

Texto com um tom solto #123456 fora da tabela.

## Paleta medida nas pranchas

| Faixa | Tons (hex) | Proporção nas pranchas |
| --- | --- | --- |
| Pretos quentes | #070302, #0D0705 | ~35% |
| Claros / pergaminho | #A98269 | ~6% |
| Vermelho de destaque | #913326 (médio), #BC4F3D (vivo) | **menos de 1%** |
| Vermelho de sombra | #361510 | ~2% |

O vermelho é raro de propósito, como #FFFFFF nesta frase.

## Estilo-base
"""


def rgba(pixels):
    """A 1-row RGBA image from a list of (r, g, b, a)."""
    return np.array([pixels], dtype=np.uint8)


class LoadPaletteTest(unittest.TestCase):
    def test_reads_only_the_palette_table(self):
        tones, red, shadow = palette.parse_palette(SAMPLE)
        self.assertEqual(
            [(7, 3, 2), (13, 7, 5), (169, 130, 105), (145, 51, 38), (188, 79, 61), (54, 21, 16)],
            tones,
        )
        self.assertEqual({3, 4}, red)
        self.assertEqual({5}, shadow)

    def test_guide_has_two_lit_reds_and_two_shadow_reds(self):
        # Card #40: the boards' reds are mostly in shadow, and with only the lit
        # ones the shader turned them brown. The shadow reds sit in their own row
        # so the measure of red (the lit accent, "menos de 1%") stays comparable.
        tones, red, shadow = palette.load_palette(GUIDE)
        self.assertEqual(17, len(tones))
        self.assertEqual({(145, 51, 38), (188, 79, 61)}, {tones[i] for i in red})
        self.assertEqual({(54, 21, 16), (93, 33, 26)}, {tones[i] for i in shadow})

    def test_guide_without_the_table_is_an_error(self):
        with self.assertRaises(ValueError):
            palette.parse_palette("# Guia\n\nSem tabela.\n")


class MeasureTest(unittest.TestCase):
    TONES = [(0, 0, 0), (100, 100, 100), (200, 0, 0)]
    RED = {2}

    def measure(self, pixels):
        return palette.measure(rgba(pixels), self.TONES, self.RED)

    def test_pixels_on_the_palette_have_zero_distance(self):
        m = self.measure([(0, 0, 0, 255), (100, 100, 100, 255)])
        self.assertEqual(0.0, m.mean_distance)
        self.assertEqual(0.0, m.far_fraction)

    def test_distance_is_to_the_nearest_tone(self):
        # (0, 0, 30) is 30 from black and far from the others.
        m = self.measure([(0, 0, 30, 255)])
        self.assertAlmostEqual(30.0, m.mean_distance)

    def test_far_means_more_than_32_from_every_tone(self):
        m = self.measure([(0, 0, 32, 255), (0, 0, 33, 255)])
        self.assertAlmostEqual(0.5, m.far_fraction)

    def test_red_counts_pixels_whose_nearest_tone_is_red(self):
        m = self.measure([(190, 10, 10, 255), (0, 0, 0, 255), (0, 0, 0, 255), (90, 90, 90, 255)])
        self.assertAlmostEqual(0.25, m.red_fraction)

    def test_transparent_pixels_are_not_measured(self):
        m = self.measure([(0, 0, 0, 255), (0, 255, 0, 0)])
        self.assertEqual(0.0, m.mean_distance)
        self.assertEqual(1, m.pixels)
        self.assertAlmostEqual(0.5, m.figure_fraction)

    def test_fully_transparent_image_is_an_error(self):
        with self.assertRaises(ValueError):
            self.measure([(0, 255, 0, 0)])


if __name__ == "__main__":
    unittest.main()
