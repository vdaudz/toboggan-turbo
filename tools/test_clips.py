"""Tests unitaires de clips.py : python3 tools/test_clips.py"""
import os
import re
import tempfile
import unittest
from unittest import mock

from clips import CLIPS, RACINE, commande, importer, tableau


def lire(p):
    with open(os.path.join(RACINE, p), encoding='utf-8') as f:
        return f.read()


class Clips(unittest.TestCase):
    def test_la_ci_tourne_tous_les_clips(self):
        m = re.search(r'clip: \[(.*?)\]', lire('.github/workflows/clips.yml'))
        self.assertEqual([x.strip() for x in m[1].split(',')], list(CLIPS))

    def test_chaque_piste_a_un_clip(self):
        ids = re.findall(r'"(\w+)"', re.search(r'const IDS := \[(.*?)\]', lire('scripts/courses.gd'))[1])
        self.assertEqual(set(ids), {c[0] for c in CLIPS.values()})

    def test_commande_reproductible(self):
        for c in CLIPS:
            self.assertIn('--seed=5', commande('.', c, 'x.avi'))
        self.assertFalse([x for x in commande('.', 'depart', 'x.avi') if x.startswith('--from')])

    def test_import_rate_dit_pourquoi(self):
        with tempfile.TemporaryDirectory() as d:
            faux = os.path.join(d, 'godot')
            with open(faux, 'w', encoding='utf-8') as f:
                f.write('#!/bin/sh\necho etape\necho raison >&2\nkill -ABRT $$\n')
            os.chmod(faux, 0o755)
            with mock.patch.dict(os.environ, {'PATH': d + os.pathsep + os.environ['PATH']}):
                with self.assertRaises(RuntimeError) as e:
                    importer('.')
        for mot in ('-6', 'etape', 'raison'):
            self.assertIn(mot, str(e.exception))

    def test_tableau(self):
        t = tableau({'depart': {'images': 0.0}, 'terrasse': {'images': 0.5}, 'champlain': {'images': None}},
                    {'depart.mp4': 'http://v'})
        ligne = {l.split('|')[1].strip(): l for l in t.splitlines() if l.startswith('| ')}
        self.assertIn('identique', ligne['depart'])
        self.assertIn('[vidéo](http://v)', ligne['depart'])
        self.assertIn('50 %', ligne['terrasse'])
        self.assertIn('pas de version avant', ligne['champlain'])
        self.assertIn('raté', ligne['arrivee'])


if __name__ == '__main__':
    unittest.main()
