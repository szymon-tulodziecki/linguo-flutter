import importlib.util
from pathlib import Path
import tempfile
import unittest

spec = importlib.util.spec_from_file_location(
    'performance', Path(__file__).parents[2] / 'scripts/test-lab-performance.py'
)
performance = importlib.util.module_from_spec(spec)
spec.loader.exec_module(performance)


class PerformanceReportTest(unittest.TestCase):
    def test_device_samples_and_skips(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            device = root / 'shiba-34'
            device.mkdir()
            (device / 'logcat').write_text(
                'unrelated log\n'
                'I/flutter: LINGUO_PERF {"schema":1,"metric":"pagination",'
                '"status":"ok","elapsed_us":123}\n'
                'I/flutter: LINGUO_PERF {"schema":1,"metric":"sync",'
                '"status":"skipped","reason":"not configured"}\n'
            )
            rows = performance.collect(root)
            self.assertEqual(len(rows), 2)
            self.assertEqual(rows[0]['device'], 'shiba-34')
            self.assertEqual(rows[0]['elapsed_us'], 123)
            self.assertEqual(rows[1]['status'], 'skipped')

    def test_summary_separates_skips_from_measurements(self):
        rows = [
            {'device': 'phone', 'metric': 'save_word', 'status': 'ok', 'elapsed_us': value}
            for value in [1000, 3000, 2000]
        ] + [{'device': 'phone', 'metric': 'sync', 'status': 'skipped', 'reason': 'not configured'}]
        report = performance.summary(rows)
        self.assertIn('| phone | save_word | 3 | 2.000 | 1.000–3.000 | ok |', report)
        self.assertIn('| phone | sync | 0 | — | — | skipped |', report)
        self.assertIn('Skipped: not configured.', report)

    def test_truncated_record_is_reported(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            device = root / 'tablet'
            device.mkdir()
            (device / 'logcat').write_text('LINGUO_PERF {"schema":')
            with self.assertRaises(ValueError):
                performance.collect(root)


if __name__ == '__main__':
    unittest.main()
