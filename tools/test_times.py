"""Tests unitaires de times.py : python3 tools/test_times.py"""
import unittest

from times import juger


def courses(n=2, *temps):
    temps = temps or (41.0, 42.0, 43.0, 44.0)
    return ['course %d : ' % q + ' '.join('[TUBE %de %.2f {air:3}]' % (i + 1, x) for i, x in enumerate(temps)) + ' bousculades 3\n' for q in range(n)]


class Times(unittest.TestCase):
    def test_normal(self):
        texte, bon = juger(courses(), 2)
        self.assertTrue(bon, texte)
        self.assertIn('41.0 à 44.0 s', texte)

    def test_avalanche(self):   # un éliminé est compté, sans fausser les temps
        texte, bon = juger(courses(2, 41.0, 42.0, 43.0, -1.0), 2)
        self.assertTrue(bon, texte)
        self.assertIn('éliminés 2/8', texte)

    def test_course_manquante(self):
        self.assertFalse(juger(courses(1), 2)[1])
        self.assertFalse(juger([], 2)[1])

    def test_non_arrive(self):
        self.assertFalse(juger(courses(2, 41.0, 42.0, 43.0, 0.0), 2)[1])

    def test_temps_hors_limites(self):
        self.assertFalse(juger(courses(2, 30.0, 42.0, 43.0, 44.0), 2)[1])
        self.assertFalse(juger(courses(2, 41.0, 42.0, 43.0, 57.0), 2)[1])


if __name__ == '__main__':
    unittest.main()
