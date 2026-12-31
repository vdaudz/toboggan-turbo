"""Tests unitaires de clips.py : python3 tools/test_clips.py"""
import os
import re
import tempfile
import unittest
from unittest import mock

from clips import CLIPS, RACINE, commande, comparer, importer, tableau, tourner, verdict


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

    def juger(self, *prises):
        """prises : contenu de avant 1, après 1, avant 2, après 2. Rend le résultat et les films montrés."""
        refilme = []

        def refilmer():
            refilme.append(1)
            return ['avant2', 'après2']
        contenu = dict(zip(('avant1', 'après1', 'avant2', 'après2'), prises))
        r, films = comparer(['avant1', 'après1'], refilmer, lambda a, b: 0 if contenu[a] == contenu[b] else 0.9)
        return r, films, len(refilme)

    def test_identique_n_est_pas_refilme(self):
        r, _, n = self.juger('A', 'A')
        self.assertEqual((verdict(r), n), ('✅ identique', 0))

    def test_vrai_changement_reste_signale(self):
        r, films, n = self.juger('A', 'B', 'A', 'B')
        self.assertEqual((verdict(r), films, n), ('👀 90 % des images changent', ['avant1', 'après1'], 1))

    def test_une_prise_ratee_ne_passe_pas_pour_un_changement(self):
        for prises, montre in ((('X', 'A', 'A', 'A'), ['avant2', 'après1']), (('A', 'X', 'A', 'A'), ['avant1', 'après2']),
                               (('X', 'Y', 'A', 'A'), ['avant2', 'après2'])):
            r, films, _ = self.juger(*prises)
            self.assertEqual((verdict(r), films), ('✅ identique, après une prise instable', montre), prises)

    def test_changement_et_prise_instable_reste_a_juger(self):
        for prises in (('X', 'B', 'A', 'B'), ('A', 'X', 'A', 'B'), ('W', 'X', 'Y', 'Z')):
            r, _, _ = self.juger(*prises)
            self.assertIn('⚠️ prises instables : 90 %', verdict(r), prises)
            self.assertNotIn('✅', verdict(r))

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
