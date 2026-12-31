"""Tests unitaires de importer.sh : python3 tools/test_importer.py"""
import os
import subprocess
import tempfile
import unittest

ICI = os.path.dirname(os.path.abspath(__file__))


class Importer(unittest.TestCase):
    def essai(self, *suites):
        """Lance importer.sh avec un faux Godot qui finit tour à tour de ces façons. Rend (code, nombre de lancements, sortie)."""
        with tempfile.TemporaryDirectory() as d:
            for i, s in enumerate(suites, 1):
                with open(os.path.join(d, f'fin{i}'), 'w', encoding='utf-8') as f:
                    f.write(s + '\n')
            faux = os.path.join(d, 'godot')
            with open(faux, 'w', encoding='utf-8') as f:
                f.write(f'#!/bin/sh\necho x >> "{d}/appels"\nn=$(wc -l < "{d}/appels"); . "{d}/fin$((n))"\n')
            os.chmod(faux, 0o755)
            env = dict(os.environ, PATH=d + os.pathsep + os.environ['PATH'])
            r = subprocess.run(['sh', os.path.join(ICI, 'importer.sh'), '.'], env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
            with open(os.path.join(d, 'appels'), encoding='utf-8') as f:
                return r.returncode, len(f.readlines()), r.stdout

    def test_reussite_du_premier_coup(self):
        self.assertEqual(self.essai('exit 0')[:2], (0, 1))

    def test_plantage_relance_une_fois_et_le_dit(self):
        code, appels, sortie = self.essai('kill -ABRT $$', 'exit 0')
        self.assertEqual((code, appels), (0, 2))
        self.assertIn('IMPORT RELANCÉ', sortie)

    def test_deux_plantages_echouent(self):
        code, appels, _ = self.essai('kill -ABRT $$', 'kill -SEGV $$')
        self.assertEqual((code, appels), (139, 2))

    def test_une_vraie_erreur_n_est_pas_relancee(self):
        self.assertEqual(self.essai('exit 1')[:2], (1, 1))


if __name__ == '__main__':
    unittest.main()
