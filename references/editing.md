# Edit a vertical episode

Run from the repository root. Copy examples/render_plan.json into the project. Replace the example paths, durations and timestamps with measured values. Paths resolve from the working directory. Supply one MP3 per stem and a local font with Thai shaping support.

```sh
python scripts/validate_project.py examples/render_plan.json voices
python scripts/render_9x16_subtitles.py --plan examples/render_plan.json --voices-dir voices --font Kanit-Bold.ttf --out out/edit.mp4 --manifest-out out/timeline.json
```

- Supply a JSON array of decoded frames in presentation order, one per frame. Use pts_time in seconds or integer pts. For integer pts the script uses the segment time_base (e.g. "1/90000" only if confirmed) or runs ffprobe on PATH. The bundled FFmpeg executable does not include ffprobe. The timestamp file must describe the same video starting at its first frame.
- Put one continuous take between black slates per segment. The last usable run is selected. Review duration warnings, especially for night scenes. Match shot_durations to director seconds in order.
- Set rotate90 only for rotated capture. Choose motion "sample" with fps matching the source to avoid blending. Retiming can still repeat or drop frames. Default "auto" retains the interpolation workflow.
- Set caption_y in output pixels from the top. Test the 210 px band against faces and platform controls. Each chunk contains text/color pairs. W is white and G is gold. Keep Thai combining marks with their base letter.
- For exact timing supply chunk_times_s as non-overlapping [start,end] pairs relative to the voice file. Gaps stay blank. Alternatively remove chunk_times_s and set alignment_json to a local file like `{"characters":[{"text":"A","start":0.1,"end":0.3}]}`. Character text must match the captions including punctuation, ignoring spaces. Export or convert your alignment to this format. No service is called by the renderer. With neither field, timing is estimated by text length. Set audio_offset_s separately.
- Review the first, middle and last lines against the waveform. Inspect a fast pan frame by frame for double edges. Re-run with motion "sample" if needed.
