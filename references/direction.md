# Performance and camera

Choose a side of the action axis and keep the two eyelines opposed. Show a neutral wide or a continuous move before crossing the axis. Use an over-the-shoulder shot for a challenge, an insert for evidence, a listener close-up for the realization and a two-shot to resolve the relationship. Push in only while understanding changes. For a chase, track alongside the actor and preview the full path for walls, foreground objects and sudden cuts.

## Optional shot fields in cutscene_director_template.luau

Run `python scripts/voice_motion.py voices/line01.mp3` and paste the printed mouth field into the speaker track. Samples are normalized loudness every 40 ms. These approximate jaw opening and do not encode phonemes. Match voiceAt to audio_offset_s. Omit the field on listeners.

```lua
-- Add to a shot in the director and replace names and coordinates with your set.
{
    duration = 2.4,
    fov = 45,
    acting = {
        May = {pose = "shy", voiceAt = 0.2, mouth = {0, 0.3, 0.8, 0.2, 0}},
        Win = {pose = "listen", yaw = -15, cues = {
            {at = 0.85, pose = "startled", face = "Shocked_Oo"},
            {at = 1.35, pose = "sad", face = "Neutral"},
        }},
    },
    run = function(a, t)
        return camWorld(Vector3.new(2,5,-9), Vector3.new(0,4,0),
            Vector3.new(1,5,-7), Vector3.new(0,4,0), a)
    end,
},
```

Use exact rig names and ascending shot-local cue times. Track offset is relative to the rig base. Keep tracked poses out of run to avoid overwrites. Give every visible actor a track in subsequent shots to reset expression and position. Allow a listener to react just after a key word. Preview the new poses on the actual rig, including a paused frame and a replay.
