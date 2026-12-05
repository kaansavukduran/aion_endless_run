"""The Android smoke wrapper retries once, and only after an emulator system death."""
from pathlib import Path
import sys, tempfile, unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'packaging'))
import android_smoke_retry as retry

DEATH = 'java.lang.RuntimeException: android.os.DeadSystemException\n'
GAME_FAILURE = 'AssertionError: Native landscape preserves the paused hero, position and score\n'


class SmokeRetry(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.output = Path(self.temp.name)

    def tearDown(self):
        self.temp.cleanup()

    def run_with(self, attempts, framework=''):
        calls = []
        recovered = []

        def smoke(output):
            calls.append(output)
            return attempts[len(calls) - 1]

        code = retry.main(['--output', str(self.output)], smoke=smoke, logs=lambda: framework,
                          recover=lambda: recovered.append(True))
        return code, len(calls), bool(recovered)

    def test_pass_runs_once(self):
        self.assertEqual(self.run_with([(0, 'PASS all')]), (0, 1, False))

    def test_game_failure_is_not_retried(self):
        self.assertEqual(self.run_with([(1, GAME_FAILURE), (0, '')]), (1, 1, False))

    def test_system_death_retries_once_and_second_result_is_final(self):
        self.assertEqual(self.run_with([(1, DEATH), (0, 'PASS')]), (0, 2, True))
        self.assertIn('DeadSystemException', (self.output / 'android-smoke-attempt1.txt').read_text())
        self.assertEqual(self.run_with([(1, DEATH), (1, GAME_FAILURE), (0, '')]), (1, 2, True))
        self.assertEqual(self.run_with([(1, DEATH), (1, DEATH), (0, '')]), (1, 2, True))

    def test_system_process_crash_in_framework_log_counts(self):
        framework = 'E AndroidRuntime: *** FATAL EXCEPTION IN SYSTEM PROCESS: android.ui\n'
        self.assertEqual(self.run_with([(1, 'Timed out waiting'), (0, '')], framework), (0, 2, True))

    def test_app_crash_is_not_a_system_death(self):
        framework = 'E AndroidRuntime: FATAL EXCEPTION: main\nProcess: com.kaansavukduran.aionendlessrun\n'
        self.assertFalse(retry.system_died('Timed out waiting', framework))
        self.assertEqual(self.run_with([(1, 'Timed out waiting'), (0, '')], framework), (1, 1, False))


if __name__ == '__main__':
    unittest.main()
