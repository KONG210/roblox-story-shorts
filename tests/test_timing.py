import json
import tempfile
import unittest
from pathlib import Path

import numpy as np

from scripts.render_9x16_subtitles import timestamps, caption_ranges
from scripts.voice_motion import levels


class TimingTests(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.path = Path(folder.name) / "data.json"
        self.shot = {"chunks": [[["ดู", "W"]], [["ก่อน", "G"]]], "audio_offset_s": 0.2}

    def write(self, value):
        self.path.write_text(json.dumps(value), encoding="utf-8")
        return str(self.path)

    def test_time_base(self):
        rows = self.write([{"pts": 50}, {"pts": 550}])
        self.assertEqual(timestamps({"pts_json": rows, "time_base": "1/1000"}), [0, 0.5])

    def test_bad_pts(self):
        rows = self.write([{"pts_time": "1"}, {"pts_time": "1"}])
        with self.assertRaises(ValueError):
            timestamps({"pts_json": rows})

    def test_offset_and_gap(self):
        self.shot["chunk_times_s"] = [[0, 0.3], [0.5, 1]]
        self.assertEqual(caption_ranges(self.shot, 30, 1), [(6, 15), (21, 36)])

    def test_overlap(self):
        self.shot["chunk_times_s"] = [[0, 0.6], [0.5, 1]]
        with self.assertRaises(ValueError):
            caption_ranges(self.shot, 30, 1)

    def test_thai_alignment(self):
        self.shot["alignment_json"] = self.write({"characters": [
            {"text": "ดู", "start": 0, "end": 0.3},
            {"text": " ก่อน", "start": 0.5, "end": 1}]})
        self.assertEqual(caption_ranges(self.shot, 30, 1), [(6, 15), (21, 36)])
        self.shot["chunks"][0][0][0] = "ผิด"
        with self.assertRaises(ValueError):
            caption_ranges(self.shot, 30, 1)

    def test_silence(self):
        self.assertEqual(caption_ranges({"chunks": []}, 30, 1), [])
        self.assertEqual(levels(np.zeros(641)).tolist(), [0, 0])

    def test_estimated_end(self):
        self.assertEqual(caption_ranges(self.shot, 60, 1)[-1][1], 72)
