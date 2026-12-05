"""Unit tests for packaging/check_line_lengths.py."""
import contextlib, importlib.util, io, json, tempfile, unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location('aion_line_lengths', ROOT / 'packaging/check_line_lengths.py')
checker = importlib.util.module_from_spec(spec)
spec.loader.exec_module(checker)

LONG = '\tvar x := "' + 'a' * 300 + '"'
SHORT = '\tvar y := 1'


class LineLengthRatchet(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name)
        (self.root / 'scripts' / 'sub').mkdir(parents=True)
        self.baseline = self.root / 'baseline.json'

    def tearDown(self):
        self.temp.cleanup()

    def script(self, name, *lines):
        path = self.root / 'scripts' / name
        path.write_text('\n'.join(lines) + '\n', encoding='utf-8')
        return path

    def run_main(self, *argv):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            code = checker.main(list(argv), root=self.root, baseline_path=self.baseline)
        return code, out.getvalue()

    def test_counts_characters_not_bytes(self):
        exact = '\t' + 'ö' * (checker.LIMIT - 1)
        path = self.script('a.gd', exact, exact + 'x', SHORT)
        self.assertEqual(checker.long_lines(path), [2])

    def test_scan_is_recursive_and_ignores_other_files(self):
        self.script('a.gd', LONG, LONG)
        self.script('sub/b.gd', LONG)
        self.script('clean.gd', SHORT)
        (self.root / 'scripts' / 'notes.txt').write_text(LONG)
        self.assertEqual(checker.scan(self.root), {'scripts/a.gd': 2, 'scripts/sub/b.gd': 1})

    def test_passes_at_or_below_baseline(self):
        self.script('a.gd', LONG, SHORT)
        checker.write_baseline(self.baseline, {'scripts/a.gd': 2})
        code, out = self.run_main()
        self.assertEqual(code, 0)
        self.assertIn('Below baseline', out)

    def test_fails_when_a_baselined_script_grows(self):
        self.script('a.gd', LONG, LONG)
        checker.write_baseline(self.baseline, {'scripts/a.gd': 1})
        code, out = self.run_main()
        self.assertEqual(code, 1)
        self.assertIn('scripts/a.gd: 2 lines over', out)

    def test_new_script_may_not_have_any_long_line(self):
        self.script('a.gd', LONG)
        checker.write_baseline(self.baseline, {'scripts/a.gd': 1})
        self.script('fresh.gd', SHORT, LONG)
        code, out = self.run_main()
        self.assertEqual(code, 1)
        self.assertIn('scripts/fresh.gd: new script has 1', out)

    def test_update_lowers_but_never_raises(self):
        self.script('a.gd', LONG)
        checker.write_baseline(self.baseline, {'scripts/a.gd': 3, 'scripts/gone.gd': 2})
        code, _ = self.run_main('--update')
        self.assertEqual(code, 0)
        self.assertEqual(json.loads(self.baseline.read_text())['files'], {'scripts/a.gd': 1})
        self.script('a.gd', LONG, LONG)
        code, out = self.run_main('--update')
        self.assertEqual(code, 1)
        self.assertEqual(json.loads(self.baseline.read_text())['files'], {'scripts/a.gd': 1})
        self.assertIn('Refusing to raise', out)

    def test_repository_is_within_its_baseline(self):
        current = checker.scan(ROOT)
        failures, _ = checker.compare(current, checker.load_baseline(checker.BASELINE))
        self.assertEqual(failures, [])


if __name__ == '__main__':
    unittest.main()
