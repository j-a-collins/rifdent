lull is two voices that only play into silence. each one strikes a resonator, listens to the room, and strikes again once the room has gone quiet. nothing in the patch counts time: the rhythm is however long the sound takes to die away.

## the voice

a `click~` sends one impulse into a two-pole resonator in `gen~`.

- **pitch** sets the frequency and **ring** sets how long it takes to fall by 60 db.
- **jitter** picks a new pitch on every hit, up to that many semitones either side.
- **drive** is a `tanh` saturation, scaled so the peak level stays about the same.

## the listening

every 5 ms, `peakamp~` measures what the voice can hear. when that drops below **thresh**, the voice waits **breath** ms and strikes again. only the moment it crosses counts, so one decay gives one hit.

what a voice hears is set by **listen**. at 0 it hears only itself and keeps its own time. turned up, it hears the whole room: the other voice and the echo tails. then each voice waits for the other, and the two fall into call and response.

**patience** is the way out. if the room never gets quiet enough, the voice strikes anyway after that many ms. with long, loud echoes that turns into a steady pulse.

## the controls

| section | dials |
|---|---|
| voice a / voice b | **pitch** · **ring** · **thresh** · **breath** · **jitter** · **drive** |
| shared | **listen** · **echo** (time) · **feedback** · **mix** · **patience** · **volume** |

each voice shows a blink on every hit and the gap since the last one in ms. by default a is low and long (180 hz, 900 ms ring) and b is high and glassy (1310 hz, 1.3 s ring, a little jitter), over a 333 ms echo.

the echo is part of the clock. more **feedback** or **mix** keeps the room loud for longer, so everything slows down. less makes the voices hurry.

[download the patch (lull.maxpat)](content/posts/files/lull.maxpat). it was saved in max 9 and uses no externals. turn audio on, then flick **start**.
