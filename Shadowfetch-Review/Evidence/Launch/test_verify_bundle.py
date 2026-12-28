"""Metadata fixtures only. No user profiles or app launches."""
import contextlib
import io
import os
from pathlib import Path
import plistlib
import tempfile
import unittest
from unittest.mock import patch

from verify_bundle import verify_bundle


class BundleTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory(dir=Path(__file__).resolve().parents[5] / 'scratch')
        self.addCleanup(tmp.cleanup)
        self.app = Path(tmp.name) / 'ShadowTracker.app'
        self.path = self.app / 'Contents/Info.plist'
        self.path.parent.mkdir(parents=True)
        self.info = dict(CFBundleIdentifier='com.shadowfetch.shadowtracker',
                         CFBundleShortVersionString='1.4.0', CFBundleVersion='7')
        env = patch.dict(os.environ)
        env.start()
        self.addCleanup(env.stop)
        os.environ.pop('SHADOWTRACKER_EXPECTED_BUILD', None)

    def check(self, previous=False):
        with contextlib.redirect_stdout(io.StringIO()):
            return verify_bundle(self.app, previous=previous)

    def test_current_formats(self):
        for fmt in (plistlib.FMT_BINARY, plistlib.FMT_XML):
            self.path.write_bytes(plistlib.dumps(self.info, fmt=fmt))
            self.assertEqual(self.check(), '7')
            with self.assertRaises(SystemExit):
                self.check(previous=True)

    def test_build_six_requires_explicit_selection(self):
        self.path.write_bytes(plistlib.dumps(dict(self.info, CFBundleVersion='6')))
        with self.assertRaises(SystemExit):
            self.check()
        os.environ['SHADOWTRACKER_EXPECTED_BUILD'] = '6'
        self.assertEqual(self.check(), '6')
        self.path.write_bytes(plistlib.dumps(self.info))
        with self.assertRaises(SystemExit):
            self.check()

    def test_published_control_never_selectable_as_candidate(self):
        self.path.write_bytes(plistlib.dumps(dict(self.info, CFBundleVersion='4',
                                                 CFBundleShortVersionString='1.3.0')))
        for override in ('6', '7', '4', '', '07'):
            os.environ['SHADOWTRACKER_EXPECTED_BUILD'] = override
            self.assertEqual(self.check(previous=True), '4')
            with self.assertRaises(SystemExit):
                self.check()

    def test_missing_or_wrong_fields(self):
        for key in self.info:
            for wrong in (None, 7, 'wrong'):
                with self.subTest(key=key, wrong=wrong):
                    info = self.info.copy()
                    if wrong is None:
                        del info[key]
                    else:
                        info[key] = wrong
                    self.path.write_bytes(plistlib.dumps(info))
                    with self.assertRaisesRegex(SystemExit, key):
                        self.check()

    def test_missing_invalid_or_non_dictionary(self):
        with self.assertRaises(SystemExit):
            self.check()
        for raw in (b'not a plist', b'<plist>', plistlib.dumps([])):
            self.path.write_bytes(raw)
            with self.assertRaises(SystemExit):
                self.check()


if __name__ == '__main__':
    unittest.main()
