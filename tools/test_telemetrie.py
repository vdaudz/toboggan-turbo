"""Tests unitaires de telemetrie.py : python3 tools/test_telemetrie.py"""
import unittest

from telemetrie import comparer, lire


def courses(n=4, trois=45.0, tube=45.0, chutes=2, bousc=10):
    return lire([f'course {q} : [TROIS 1e {trois:.2f} {{air:3,wipeout:{chutes}}}] [TUBE 2e {tube:.2f} {{air:3}}] bousculades {bousc}\n' for q in range(n)])


class Telemetrie(unittest.TestCase):
    def verdict(self, apres, bloque, titre, voulu=False):
        texte, b = comparer(courses(), apres, 4, voulu)
        self.assertEqual(b, bloque, texte)
        self.assertIn(titre, texte.splitlines()[0])

    def test_identique(self):
        self.verdict(courses(), False, 'identiques')

    def test_petit_ecart(self):
        self.verdict(courses(trois=45.4, tube=45.4), False, 'tolérances')

    def test_temps_moyen(self):
        self.verdict(courses(trois=45.6, tube=45.6), True, 'dérivé')
        self.verdict(courses(trois=44.4, tube=44.4), True, 'dérivé')

    def test_un_bolide(self):   # les deux écarts s'annulent dans la moyenne
        self.verdict(courses(trois=46.6, tube=43.4), True, 'dérivé')

    def test_voulu(self):
        self.verdict(courses(trois=48.0), False, 'assumé', voulu=True)

    def test_non_arrive_bloque_meme_voulu(self):
        self.verdict(courses(tube=0.0), True, 'ne se terminent pas', voulu=True)

    def test_course_manquante_bloque_meme_voulu(self):
        self.verdict(courses(n=3), True, 'manquent', voulu=True)
        self.verdict({}, True, 'manquent', voulu=True)

    def test_chutes_et_bousculades_avertissent(self):
        self.verdict(courses(chutes=4), False, 'à regarder')
        self.verdict(courses(bousc=20), False, 'à regarder')


if __name__ == '__main__':
    unittest.main()
