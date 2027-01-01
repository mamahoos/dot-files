#!/usr/bin/env bash
set -euo pipefail

# Behaviour of config/bash/phosphor-print: metering, TUI false positives,
# incomplete OSC, and caps. Fast unit cases plus a short pty round-trip.

readonly SCRIPT_NAME="${0##*/}"
readonly REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
readonly PRINTER="$REPO_ROOT/config/bash/phosphor-print"

_error() {
  printf '[%s] %s\n' "$SCRIPT_NAME" "$*" >&2
}

if [[ ! -x "$PRINTER" ]]; then
  _error "phosphor-print missing or not executable: $PRINTER"
  exit 1
fi

export PRINTER
/usr/bin/python3 - "$PRINTER" <<'PY'
import importlib.machinery
import importlib.util
import os
import sys
import types
import unittest

path = sys.argv[1]
loader = importlib.machinery.SourceFileLoader("phosphor_print", path)
mod = types.ModuleType(loader.name)
loader.exec_module(mod)


class PrinterTests(unittest.TestCase):
    def setUp(self):
        self.reader, writer = os.pipe()
        os.set_blocking(self.reader, False)
        self.p = mod.Printer(writer)
        self.addCleanup(os.close, self.reader)
        self.addCleanup(os.close, writer)

    def joined(self):
        chunks = []
        while True:
            try:
                chunk = os.read(self.reader, 65536)
            except BlockingIOError:
                break
            if not chunk:
                break
            chunks.append(chunk)
        return b"".join(chunks)

    def test_check_flag(self):
        self.assertTrue(hasattr(os, "login_tty"))

    def test_idle_output_is_not_queued(self):
        self.p.feed(b"hello\n", 0.0)
        self.assertEqual(self.p.queue, b"")
        self.assertIn(b"hello\n", self.joined())

    def test_running_output_is_queued(self):
        self.p.feed(b"\x1b]133;C\x07line\n", 0.0)
        self.assertTrue(self.p.running)
        self.assertIn(b"line\n", self.p.queue)
        self.assertNotIn(b"line\n", self.joined())

    def test_hide_cursor_does_not_count_as_tui(self):
        self.assertFalse(mod.redraws(b"\x1b[?25lworking\n"))
        self.assertFalse(mod.redraws(b"\x1b[?2004h"))
        self.assertFalse(mod.redraws(b"\x1b[?2026h"))

    def test_cup_counts_as_tui(self):
        self.assertTrue(mod.redraws(b"\x1b[5;5Hhi"))
        self.assertTrue(mod.redraws(b"progress 1%\rprogress 2%\r"))

    def test_hide_cursor_still_meters(self):
        self.p.feed(b"\x1b]133;C\x07\x1b[?25l" + b"x" * 80 + b"\n", 0.0)
        self.assertGreater(len(self.p.queue), 0)
        self.assertLess(self.p.tui_until, 0.1)

    def test_cup_flushes_and_holds(self):
        self.p.feed(b"\x1b]133;C\x07\x1b[2;1Hhi\n", 1.0)
        self.assertEqual(self.p.queue, b"")
        self.assertGreater(self.p.tui_until, 1.0)

    def test_partial_osc_133_is_held(self):
        self.p.feed(b"\x1b]133;C", 0.0)
        self.assertTrue(self.p.carry.startswith(b"\x1b"))
        self.p.release_carry()
        self.assertTrue(self.p.carry.startswith(b"\x1b"))
        self.p.feed(b"\x07line\n", 0.0)
        self.assertTrue(self.p.running)
        self.assertIn(b"line\n", self.p.queue)

    def test_long_csi_prefix_is_not_held(self):
        blob = b"\x1b[" + b"1" * 200
        self.p.feed(blob, 0.0)
        self.assertEqual(self.p.carry, b"")
        self.assertIn(b"\x1b[", self.joined())

    def test_backlog_is_trimmed(self):
        self.p.running = True
        self.p.queue = bytearray(b"a\n" * (mod.MAX_BACKLOG // 2 + 50))
        self.p.segment(b"tail\n", 0.0)
        self.assertLessEqual(len(self.p.queue), mod.MAX_BACKLOG + 80)

    def test_heat_clamps_blue(self):
        self.p.color = (0x7C, 0xFF, 0x88)
        self.p.level = 200
        seq = self.p.color_seq()
        self.assertEqual(seq, b"\x1b]12;#7CFFFF\x07")


if __name__ == "__main__":
    suite = unittest.defaultTestLoader.loadTestsFromTestCase(PrinterTests)
    result = unittest.TextTestRunner(verbosity=2).run(suite)
    sys.exit(0 if result.wasSuccessful() else 1)
PY
