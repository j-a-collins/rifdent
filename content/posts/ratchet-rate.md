ratchet_rate is a single gen~ engine that plays itself. a clock alternates runs of steady 8ths with ratchet rolls. each event it fires carries a grain of metallic fm, a plucked bass and a click. there are no samples and no sequencer, and every load draws a new seed, so no two runs are the same.

![ratchet_rate in presentation mode](content/posts/img/ratchet-rate-panel.webp)

## the clock

every interval is a whole number of 512-sample ticks, which is 11.6 ms at 44.1 khz. that grid is why it sounds mechanical rather than smeared. a phrase opens with a run of steady 8ths, then two to four short segments chosen from:

| segment | feel |
|---|---|
| ratchet | fast, even repeats |
| drag | slow, heavy steps |
| skip | swung, long-short pairs |
| accel / decel | glides between two rates (only when **free** is up) |

every phrase closes with a **burst**, a very fast roll that leads back into the next downbeat. the clock decides one event ahead, so each grain can be centred on the event it belongs to instead of starting at it.

## the sound

- **grains:** a hann window as long as the gap to the neighbouring events, multiplied by **overlap**. each grain holds a fresh inharmonic fm tone with up to around a hundred sidebands, high-passed at 1.2 khz, plus an fm body on the root note, low-passed at 520 hz. the left and right channels are detuned slightly.
- **pluck_bass:** a band-limited saw plus a sub, through a low-pass that closes from **cutoff**, with the pitch bending up into the note.
- **drums out:** a click on every event, a snare on each phrase downbeat, and an optional kick. everything goes through a tanh **drive** at the end.

## the controls

| section | dials |
|---|---|
| time | **rate** scales the whole clock · **warp** scales how far it speeds up and slows down · **free** loosens the tick grid and lets rates glide · **flow** sets how long the steady runs last · **drift** is a slow random wander in tempo |
| grains | **overlap** · **peak** (how sharp the window is) · **metal** · **bright** · **body** |
| pluck_bass | **note** · **pluck** (how often it plays) · **cutoff** · **decay** · **bend** |
| drums out | **kick** · **click** · **snare** · **drums** · **synth** · **drive** · **master** |

presets are **gabo**, **intro** (free, no drums, grains alternating with plucks), **basic kit**, **steady** (warp at 0, so it never ratchets) and **wild**. the **now** panel shows the current interval, the events per second and which segment is playing. **rec to file…** writes the output straight to disk.

![the patcher behind it](content/posts/img/ratchet-rate-patcher.webp)

the patcher is almost nothing: dials into `prepend`, into one `gen~`. everything above happens per sample inside it.

[download the patch (ratchet_rate.maxpat)](content/posts/files/ratchet_rate.maxpat). it was saved in max 9 and uses no externals. turn audio on at the top right.
