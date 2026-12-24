# Tests for molds.py: each kind of asset gets the same frame and size in the game,
# whatever size the generator delivered.
import os
import tempfile
import unittest

import numpy as np

import molds

HERE = os.path.dirname(os.path.abspath(__file__))

CONFIG = """
[kinds.scenery]
key = true
fit = "height"
height = 270

[kinds.portrait]
key = true
fit = "height"
height = 160
waist = 0.5

[kinds.item]
key = true
fit = "box"
width = 96
height = 96

[kinds.find]
key = true
fit = "box"
width = 16
height = 16

[kinds.find.box_overrides]
big_lamp = 24

[waist_overrides]
tall_man = 0.75
leaning = 0.75

[height_overrides]
leaning = 200
lamp = 200
"""


def opaque(width, height, color=(86, 60, 49)):
    img = np.zeros((height, width, 4), dtype=np.uint8)
    img[:, :, :3] = color
    img[:, :, 3] = 255
    return img


def load(text=CONFIG):
    with tempfile.NamedTemporaryFile("w", suffix=".toml", delete=False, encoding="utf-8") as fh:
        fh.write(text)
    try:
        return molds.load_molds(fh.name)
    finally:
        os.remove(fh.name)


class LoadMoldsTest(unittest.TestCase):
    def test_repo_molds_have_the_kinds_of_the_prototype(self):
        # Creature and graft card are left out on purpose
        # (tools/art_pipeline/LEIAME.md, "Tipos e moldes"); the cabin's kinds
        # came with card #76, the door's hand and plaques with card #83.
        config = molds.load_molds(os.path.join(HERE, "moldes.toml"))
        for kind in ("scenery", "sky", "portrait", "item", "find", "icon", "map", "texture", "door", "decal", "hand", "plaque", "pointer"):
            self.assertIn(kind, config.kinds)

    def test_unknown_kind_is_an_error(self):
        with self.assertRaises(KeyError):
            load().mold("no_such_kind")

    def test_unknown_fit_is_an_error(self):
        with self.assertRaises(ValueError):
            load('[kinds.x]\nkey = true\nfit = "stretch"\nheight = 10\n')


class ApplyMoldTest(unittest.TestCase):
    def test_scenery_is_scaled_to_the_game_height(self):
        out = load().apply("scenery", opaque(2986, 1280), "ceu")
        self.assertEqual((270, 630), out.shape[:2])

    def test_portrait_is_cut_at_the_waist_before_scaling(self):
        # 300×400 cut at half the height is 300×200, then 160 tall: 240 wide.
        out = load().apply("portrait", opaque(300, 400), "anyone")
        self.assertEqual((160, 240), out.shape[:2])

    def test_portrait_size_does_not_depend_on_the_empty_margin(self):
        # The same figure with more green left above and beside it by the generator
        # must come out the same: the waist is measured on the figure, not the canvas.
        figure = opaque(300, 400)
        tight = load().apply("portrait", figure, "anyone")
        loose = np.zeros((600, 500, 4), dtype=np.uint8)
        loose[200:600, 100:400] = figure
        self.assertEqual(tight.shape, load().apply("portrait", loose, "anyone").shape)

    def test_waist_override_wins_for_that_image(self):
        # 300×400 cut at 0.75 is 300×300, then 160×160.
        out = load().apply("portrait", opaque(300, 400), "tall_man")
        self.assertEqual((160, 160), out.shape[:2])

    def test_height_override_keeps_a_lower_cut_from_shrinking_the_figure(self):
        # 300×400 cut at 0.75 is 300×300, then 200×200 instead of 160×160.
        self.assertEqual((200, 200), load().apply("portrait", opaque(300, 400), "leaning").shape[:2])
        self.assertEqual((160, 160), load().apply("portrait", opaque(300, 400), "tall_man").shape[:2])
        # Of the portrait alone: the same name in another kind keeps that kind's size.
        self.assertEqual(270, load().apply("scenery", opaque(300, 400), "lamp").shape[0])

    def test_box_trims_the_empty_border_and_centers_the_object(self):
        src = np.zeros((400, 400, 4), dtype=np.uint8)
        src[100:300, 150:250] = opaque(100, 200)  # 100 wide, 200 tall
        out = load().apply("item", src, "lamp")
        self.assertEqual((96, 96), out.shape[:2])
        cols = np.where(out[:, :, 3].max(axis=0) == 255)[0]
        rows = np.where(out[:, :, 3].max(axis=1) == 255)[0]
        self.assertEqual((0, 95), (rows.min(), rows.max()))  # the tall side fills the box
        self.assertEqual(48, cols.max() - cols.min() + 1)  # keeps the 1:2 aspect
        self.assertEqual(95, cols.min() + cols.max())  # centered: as much room left as right

    def test_box_override_wins_for_that_image_in_its_kind_only(self):
        self.assertEqual((24, 24), load().apply("find", opaque(200, 200), "big_lamp").shape[:2])
        self.assertEqual((16, 16), load().apply("find", opaque(200, 200), "lamp").shape[:2])
        # REGRESSÃO — review of #110: the same original is also processed as a loose item.
        self.assertEqual((96, 96), load().apply("item", opaque(200, 200), "big_lamp").shape[:2])

    def test_alpha_is_binary_and_transparent_pixels_carry_no_color(self):
        src = np.zeros((400, 400, 4), dtype=np.uint8)
        src[0:400, 0:201] = opaque(201, 400)  # an edge that falls between output pixels
        out = load().apply("scenery", src, "half")
        self.assertTrue(set(np.unique(out[:, :, 3])) <= {0, 255})
        self.assertEqual(0, int(out[out[:, :, 3] == 0][:, :3].max(initial=0)))

    def test_empty_image_in_a_box_is_an_error(self):
        with self.assertRaises(ValueError):
            load().apply("item", np.zeros((10, 10, 4), dtype=np.uint8), "nothing")



class CabinMoldsTest(unittest.TestCase):
    # The cabin's kinds as moldes.toml has them (card #76): the sizes are where
    # the behavior lives, so these read the repo's file, not the test CONFIG.
    def setUp(self):
        self.config = molds.load_molds(os.path.join(HERE, "moldes.toml"))

    def test_texture_keeps_the_whole_square_edge_to_edge(self):
        # A margin anywhere would show as a seam every time the texture repeats.
        src = opaque(256, 256)
        src[:, :128, :3] = 0
        out = self.config.apply("texture", src, "wall")
        self.assertEqual((128, 128), out.shape[:2])
        self.assertTrue((out[:, :, 3] == 255).all())
        self.assertEqual(0, int(out[:, 63, :3].max()))  # the dark half ends at the middle
        self.assertEqual((86, 60, 49), tuple(int(c) for c in out[:, 64, :3].min(axis=0)))

    def test_texture_off_square_gets_no_empty_bands(self):
        # A material ignores the alpha: an empty band would tile as a black stripe.
        out = self.config.apply("texture", opaque(2048, 1536), "wall")
        self.assertEqual(128, out.shape[0])
        self.assertTrue((out[:, :, 3] == 255).all())

    def test_door_is_one_piece_192_tall_keeping_its_aspect(self):
        out = self.config.apply("door", opaque(1512, 2688), "door")
        self.assertEqual((192, 108), out.shape[:2])
        self.assertTrue((out[:, :, 3] == 255).all())

    def test_decal_trims_the_empty_border_into_its_box(self):
        src = np.zeros((400, 400, 4), dtype=np.uint8)
        src[100:300, 100:300] = opaque(200, 200)
        out = self.config.apply("decal", src, "roots")
        self.assertEqual((128, 128), out.shape[:2])
        self.assertTrue((out[:, :, 3] == 255).all())



class InterfaceMoldsTest(unittest.TestCase):
    # The door's hand and plaques (card #83), as moldes.toml has them.
    def setUp(self):
        self.config = molds.load_molds(os.path.join(HERE, "moldes.toml"))

    def test_plaque_drops_the_green_border_so_its_edges_reach_the_image_edges(self):
        # The game stretches the plank by its edges (9-slice): an empty column
        # left of it would stretch as a gap down the whole plaque.
        src = np.zeros((756, 1344, 4), dtype=np.uint8)
        src[180:570, 110:1240] = opaque(1130, 390)
        out = self.config.apply("plaque", src, "placa_tabua")
        self.assertEqual(24, out.shape[0])
        self.assertEqual(70, out.shape[1])
        self.assertTrue((out[:, :, 3] == 255).all())

    def test_hand_keeps_the_arm_on_the_bottom_edge(self):
        # The arm comes in from below the screen: trimmed and scaled by its
        # height, it still touches the bottom edge, never floats above it.
        src = np.zeros((1152, 864, 4), dtype=np.uint8)
        src[130:1152, 120:864] = opaque(744, 1022)
        out = self.config.apply("hand", src, "mao_porta")
        self.assertEqual(120, out.shape[0])
        self.assertTrue((out[-1, :, 3] == 255).all())
        self.assertTrue((out[0, :, 3] == 255).all())

    def test_pointer_fits_beside_a_line_of_text(self):
        src = np.zeros((1024, 1024, 4), dtype=np.uint8)
        src[300:720, 50:980] = opaque(930, 420)
        out = self.config.apply("pointer", src, "mao_indicadora")
        self.assertEqual((12, 20), out.shape[:2])

    def test_height_mold_keeps_its_empty_border_unless_it_asks_to_trim(self):
        # The scenery keeps the sky above the roofs: trimming it would move the
        # horizon. Only the molds that ask for it lose the border.
        config = load(CONFIG + '\n[kinds.cut]\nkey = true\nfit = "height"\nheight = 10\ntrim = true\n')
        src = np.zeros((40, 40, 4), dtype=np.uint8)
        src[20:40, 0:20] = opaque(20, 20)
        self.assertEqual((270, 270), config.apply("scenery", src, "x").shape[:2])
        self.assertEqual((10, 10), config.apply("cut", src, "x").shape[:2])
        self.assertTrue((config.apply("cut", src, "x")[:, :, 3] == 255).all())

if __name__ == "__main__":
    unittest.main()
