"""Tests unitaires de clips.py : python3 tools/test_clips.py"""
import os
import re
import tempfile
import unittest
from unittest import mock

from clips import CLIPS, RACINE, commande, importer, tableau, tourner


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

    def test_import_plante_une_fois_est_relance(self):
        with tempfile.TemporaryDirectory() as d:
            faux = os.path.join(d, 'godot')
            with open(faux, 'w', encoding='utf-8') as f:
                f.write(f'#!/bin/sh\n[ -e "{d}/deja" ] && exit 0\ntouch "{d}/deja"\nkill -ABRT $$\n')
            os.chmod(faux, 0o755)
            with mock.patch.dict(os.environ, {'PATH': d + os.pathsep + os.environ['PATH']}):
                importer('.')

    def test_tournage_avec_erreur_est_rate(self):
        for erreur in ('SCRIPT ERROR: x', "SHADER ERROR: Unknown identifier in expression: 'x'."):
            with tempfile.TemporaryDirectory() as d:
                film = os.path.join(d, 'x.avi')
                with open(film, 'w', encoding='utf-8'):   # Godot livre un film et sort avec 0 malgré l'erreur
                    pass
                faux = os.path.join(d, 'xvfb-run')
                with open(faux, 'w', encoding='utf-8') as f:
                    f.write(f'#!/bin/sh\ncat <<FIN\n{erreur}\nFIN\n')
                os.chmod(faux, 0o755)
                with mock.patch.dict(os.environ, {'PATH': d + os.pathsep + os.environ['PATH']}):
                    with self.assertRaises(RuntimeError, msg=erreur) as e:
                        tourner('.', 'depart', film)
                self.assertIn(erreur, str(e.exception))

    def test_la_ci_tourne_les_clips_si_le_rendu_change(self):
        m = re.search(r'paths: \[(.*?)\]', lire('.github/workflows/clips.yml'))
        for dossier in ('scripts', 'shaders', 'materials', 'assets'):
            self.assertIn(dossier + '/**', m[1])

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
