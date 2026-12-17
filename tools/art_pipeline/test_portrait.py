# Tests for portrait.py: the three images a portrait at the door needs (card #44)
# and where its eyes are.
import os
import tempfile
import unittest

import numpy as np

import molds
import portrait

CONFIG = """
[kinds.portrait]
key = true
fit = "height"
height = 40
waist = 0.5
"""

SKIN = (150, 110, 90)
FLAT = (128, 128, 255)


def load():
    with tempfile.NamedTemporaryFile("w", suffix=".toml", delete=False, encoding="utf-8") as fh:
        fh.write(CONFIG)
    try:
        return molds.load_molds(fh.name)
    finally:
        os.remove(fh.name)


def figure(width=60, height=160, top=20, left=30, canvas=(220, 120)):
    """A keyed image: a flat figure on a transparent canvas."""
    img = np.zeros(canvas + (4,), dtype=np.uint8)
    img[top:top + height, left:left + width, :3] = SKIN
    img[top:top + height, left:left + width, 3] = 255
    return img


class VariantsTest(unittest.TestCase):
    def test_variant_is_cut_with_the_frame_of_the_base(self):
        # The variant's figure came out 4 px shorter (an edit can do that): cut
        # with its own frame it would be scaled differently and the eyes would
        # not line up with the base's.
        base = figure()
        closed = figure(height=156)
        out_base, out_closed = portrait.variants(load(), base, closed, "anyone")
        self.assertEqual(out_base.shape, out_closed.shape)
        np.testing.assert_array_equal(out_base, out_closed)

    def test_where_only_the_base_has_the_figure_the_variant_takes_the_base(self):
        # The key cuts the two outlines a pixel apart; a black rim on the variant
        # would show around the eye box at every blink.
        base = figure()
        # 4 px narrower on each side of the original: 2 whole pixels of the output.
        closed = figure(width=52, left=34)
        out_base, out_closed = portrait.variants(load(), base, closed, "anyone")
        np.testing.assert_array_equal(out_base, out_closed)

    def test_variant_of_another_size_is_an_error(self):
        with self.assertRaises(ValueError):
            portrait.variants(load(), figure(), figure(canvas=(200, 120)), "anyone")


class NormalMapTest(unittest.TestCase):
    def test_flat_figure_and_background_face_the_viewer(self):
        out = portrait.normal_map(figure())
        self.assertEqual(out.shape[2], 3)
        self.assertTrue((np.abs(out.astype(int) - FLAT) <= 1).all())

    def test_brighter_to_the_right_faces_left(self):
        img = figure()
        ramp = np.linspace(40, 220, 30).astype(np.uint8)[None, :, None]
        img[20:180, 45:75, :3] = ramp
        out = portrait.normal_map(img)
        middle = out[100, 60].astype(int)
        self.assertLess(middle[0], 120, "red is the x of the normal: it should point left")
        self.assertTrue(abs(middle[1] - 128) <= 1, "nothing changes up and down")

    def test_brighter_downward_faces_up(self):
        # Godot reads normal maps with green up (OpenGL), and an image counts
        # its rows downward.
        img = figure()
        ramp = np.linspace(40, 220, 40).astype(np.uint8)[:, None, None]
        img[60:100, 30:90, :3] = ramp
        out = portrait.normal_map(img)
        self.assertGreater(int(out[80, 60, 1]), 136)

    def test_the_outline_does_not_tilt_into_the_background(self):
        # Without the alpha guard the edge of every figure would light like a
        # bevel, a bright rim the lantern draws around the whole body.
        out = portrait.normal_map(figure())
        edge = out[100, 30].astype(int)
        self.assertTrue((np.abs(edge - FLAT) <= 1).all(), edge)


class EyeRectTest(unittest.TestCase):
    def test_finds_the_box_where_the_eyes_close(self):
        base = figure()
        closed = base.copy()
        closed[40:44, 45:52, :3] = (60, 40, 30)
        closed[40:44, 60:67, :3] = (60, 40, 30)
        self.assertEqual((45, 40, 22, 4), portrait.eye_rect(base, closed))

    def test_ignores_the_small_drift_of_the_edit_elsewhere(self):
        # An edit by the generator changes the whole image a little (PSNR 35 to
        # 38 dB in the #36 batch); only the eyes change a lot.
        rng = np.random.default_rng(1)
        base = figure()
        closed = base.copy()
        noise = rng.integers(-6, 7, size=closed[..., :3].shape)
        closed[..., :3] = np.clip(closed[..., :3].astype(int) + noise, 0, 255).astype(np.uint8)
        closed[base[..., 3] == 0, :3] = 0
        closed[40:44, 45:52, :3] = (60, 40, 30)
        self.assertEqual((45, 40, 7, 4), portrait.eye_rect(base, closed))

    def test_a_lone_changed_pixel_is_not_an_eye(self):
        # The generator's edit leaves single pixels that change a lot (a strand of
        # hair, a speck on the hat); eyes close over a patch.
        base = figure()
        closed = base.copy()
        closed[22, 80, :3] = (0, 0, 0)
        closed[40:44, 45:52, :3] = (60, 40, 30)
        self.assertEqual((45, 40, 7, 4), portrait.eye_rect(base, closed))

    def test_a_box_one_pixel_wide_has_no_two_eyes(self):
        # Only one eye changed, or the edit closed a single column: there is no
        # left and right to tell apart, and a mean of nothing would be NaN.
        base = figure()
        closed = base.copy()
        closed[40:47, 45:46, :3] = (60, 40, 30)
        self.assertIsNotNone(portrait.eye_rect(base, closed))
        self.assertIsNone(portrait.eye_points(base, closed))

    def test_a_single_eye_is_not_split_into_two(self):
        # Only one eye closed (hair or a hood over the other): halves of the
        # same eye 3 px apart would put both shines on it.
        base = figure()
        closed = base.copy()
        closed[40:44, 45:52, :3] = (60, 40, 30)
        self.assertIsNone(portrait.eye_points(base, closed))

    def test_a_change_that_thins_away_is_no_eye(self):
        # Three pixels in a row survive the first cleaning but not the second:
        # an empty mask, not a crash on its bounds.
        base = figure()
        closed = base.copy()
        closed[40:43, 45:46, :3] = (60, 40, 30)
        self.assertIsNone(portrait.eye_rect(base, closed))
        self.assertIsNone(portrait.eye_points(base, closed))

    def test_a_small_eye_beside_a_bright_one_is_still_an_eye(self):
        # REGRESSÃO #81, the lamplighter: the iris shine of one eye changes far more
        # than the other, small eye, whose core above half of that peak is two
        # pixels. Cleaned again on its own, the core vanished, and with it the
        # second eye. The eye comes back whole, not as those two pixels: the
        # box is what closes at a blink.
        base = figure()
        closed = base.copy()
        closed[40:44, 45:52, :3] = (0, 0, 0)  # changes 150
        closed[40:42, 60:63, :3] = (110, 70, 50)  # changes 40
        closed[40, 60:62, :3] = (70, 30, 10)  # changes 80, above 150 // 2
        self.assertEqual((45, 40, 18, 4), portrait.eye_rect(base, closed))
        self.assertEqual([(48.0, 41.5), (61.0, 40.5)], portrait.eye_points(base, closed))

    def test_a_strand_of_hair_above_the_eyes_is_not_brought_back(self):
        # A strand one pixel wide with one dark pixel on it, above the eyes: its
        # core also vanishes in the second cleaning, but it is not on the rows
        # of the eyes, so it stays out.
        base = figure()
        closed = base.copy()
        closed[40:44, 45:52, :3] = (0, 0, 0)
        closed[40:44, 60:67, :3] = (0, 0, 0)
        closed[30:36, 80, :3] = (110, 70, 50)
        closed[32, 80, :3] = (0, 0, 0)
        self.assertEqual((45, 40, 22, 4), portrait.eye_rect(base, closed))
        self.assertEqual([(48.0, 41.5), (63.0, 41.5)], portrait.eye_points(base, closed))

    def test_a_streak_left_with_two_pixels_is_no_eye(self):
        # A streak one pixel wide, on the rows of the eyes (a strand over the
        # temple), keeps only its middle after the first cleaning: two pixels,
        # under MIN_EYE_PIXELS. Brought back, it would widen the box past it.
        base = figure()
        closed = base.copy()
        closed[40:44, 45:52, :3] = (0, 0, 0)
        closed[40:44, 60:67, :3] = (0, 0, 0)
        closed[40:44, 80, :3] = (60, 40, 30)
        self.assertEqual((45, 40, 22, 4), portrait.eye_rect(base, closed))

    def test_identical_images_have_no_eyes(self):
        self.assertIsNone(portrait.eye_rect(figure(), figure()))
        self.assertIsNone(portrait.eye_points(figure(), figure()))

    def test_eye_points_are_the_middle_of_each_eye(self):
        # Where the shine goes when an eye catches the lantern.
        base = figure()
        closed = base.copy()
        closed[40:44, 45:52, :3] = (60, 40, 30)
        closed[40:44, 60:67, :3] = (60, 40, 30)
        self.assertEqual([(48.0, 41.5), (63.0, 41.5)], portrait.eye_points(base, closed))

    def test_eyes_of_different_widths_are_split_at_the_gap_between_them(self):
        # A hood or hair over part of one eye: the middle of the box falls inside
        # the wider eye, and cut there the narrow eye's shine lands between them.
        base = figure()
        closed = base.copy()
        closed[40:44, 45:55, :3] = (60, 40, 30)
        closed[40:44, 58:61, :3] = (60, 40, 30)
        self.assertEqual([(49.5, 41.5), (59.0, 41.5)], portrait.eye_points(base, closed))

    def test_one_eye_with_a_thin_gap_is_not_two_eyes(self):
        # The second cleaning can leave a column empty inside one eye; two eyes
        # are farther apart (11 and 12 px in the test portraits).
        base = figure()
        closed = base.copy()
        closed[40:44, 45:49, :3] = (60, 40, 30)
        closed[40:44, 50:54, :3] = (60, 40, 30)
        self.assertIsNone(portrait.eye_points(base, closed))


if __name__ == "__main__":
    unittest.main()
