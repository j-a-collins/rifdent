for a lot of my tracks, i would start by building a voice. not a sampled one - there are no recordings anywhere. instead, the synthesis begins where a real voice does, at the vocal folds. a small model of glottal airflow opens and snaps shut a few hundred times a second, and how it closes decides whether the voice sounds breathy, soft or pressed. that pulse goes through a model of the throat and mouth, a handful of resonances that shape it into vowels. move between them and you slide from 'ooo' to 'ahh' to 'eee'. rather than start over each time, i've finally put everything together as a single patch and MAX instrument

![rifdent vox as a max for live device](content/posts/img/rifdent-vox-device.webp)

the same voice can be rendered three ways: as a filtered physical signal, as hundreds of individual harmonics, or as wavetables built from that same model. they blend into each other without changing the voice underneath, just its texture.

most synth choirs sound dead to me because nothing moves. so i tried to make it so that this one drifts. pitch wanders slowly, vibrato arrives late and never quite settles, breath comes and goes, and when one thing changes the others follow the way they would in a real person. push the effort and the voice gets brighter and more open on its own. high voices are often the hard part. sopranos move their own resonances to follow the note as they climb, so i've tried to make the model do that too. without that, everything above a certain pitch turns thin and whistly.

the part i care about most however: exponential time. any voice can be set to repeat at intervals that shrink or stretch, so a few syllables accelerate until they blur into a buzz/drill, or a fast stutter slows into discrete separate breaths. every event lands where the underlying mathematics says it should, and a gesture can be told to end exactly on the bar. one note can be one singer or eight, each slightly different, breathing together, drifting apart into microtonal harmony and coming back to unison. it's all built in max and gen~, and runs inside ableton as a max for live device too.

![the full editor](content/posts/img/rifdent-vox-editor.webp)

i've aimed to make it something between an instrument and an organism. precise underneath but really fragile on the surface
