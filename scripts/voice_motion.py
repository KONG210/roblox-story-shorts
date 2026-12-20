"""Print a Luau mouth track for one recorded line. No network access."""
import argparse
import subprocess
from pathlib import Path

import imageio_ffmpeg
import numpy as np


def levels(samples):
    if not len(samples):
        raise ValueError("No audio samples")
    frames = np.pad(samples, (0, -len(samples) % 640)).reshape(-1, 640)
    rms = np.sqrt(np.mean(frames ** 2, axis=1))
    return np.clip((rms - 0.008) / max(0.04, float(np.percentile(rms, 95))), 0, 1)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("voice", type=Path)
    args = parser.parse_args()
    data = subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), "-v", "error", "-i",
                           str(args.voice), "-ac", "1", "-ar", "16000", "-f", "f32le", "-"],
                          check=True, capture_output=True).stdout
    values = levels(np.frombuffer(data, dtype="<f4"))
    print("mouth = {" + ", ".join(f"{v:.3f}" for v in values) + "},")
