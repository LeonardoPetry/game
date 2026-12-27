# Tests for the carousel's music (organ.py, card #182): what lets a player time the hook
# by it. How it sounds is for an ear.
import unittest

import numpy as np

import foley
import organ
from test_foley import seam


class OrganTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tune = organ.make()[:, 0]

    def test_it_is_one_turn_long_with_no_seam(self):
        self.assertEqual(12 * organ.RATE, len(self.tune))
        self.assertLess(seam(self.tune[:, None]), 1.0)

    def test_the_bars_are_full_and_the_melody_follows_the_chords_clock(self):
        self.assertEqual(organ.BEATS, len(organ.CHORDS) * 3)
        end = 0.0
        for beat, length, _note in organ.MELODY:
            self.assertGreaterEqual(beat, end)
            end = beat + length
        self.assertLessEqual(end, organ.BEATS)

    # Through the shut door (carriage.gd, OUTSIDE_SHUT_HZ), as it is heard from the cabin.
    def test_the_first_beat_of_each_bar_stands_out_behind_the_door(self):
        muffled = foley._cut(self.tune, organ.RATE, 1200, None)
        beats = muffled.reshape(organ.BEATS, -1)[:, : organ.RATE // 5]
        level = 10 * np.log10(np.mean(beats**2, axis=1)).reshape(-1, 3)
        for bar, (first, second, third) in enumerate(level):
            self.assertGreater(first, max(second, third) + 1.5, "compasso %d" % (bar + 1))

    def test_the_second_phrase_begins_with_the_loudest_beat_halfway(self):
        beats = self.tune.reshape(organ.BEATS, -1)
        self.assertEqual(organ.BEATS // 2, int(np.argmax(np.mean(beats[:, : organ.RATE // 5] ** 2, axis=1))))


if __name__ == "__main__":
    unittest.main()
