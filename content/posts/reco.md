'reco' is some software for making an audio-reactive video for rifdent. nothing is keyframed by hand. the code analyses a finished track and outputs a finished film.

the film is always the same idea: a kind of impossible procedural machine gets knocked apart by the music and then slowly puts itself back together. kicks break, synths repair. by the end of the track it's mostly whole again, but never back to exactly where it started.

it runs on my laptop, offline, with blender doing the rendering in the background.

![the turbine at rest, split open by a kick, and blown apart by the biggest hit](content/posts/img/reco-turbine.webp)

three moments from the same 12 second test track: the machine at rest, split open by a kick, and blown apart by the biggest hit, with the debris starting to find its way back to its original state.

## listening

before anything moves, the track gets analysed in 5 ms steps. it's looking for a handful of things:

- **kicks**, the big hits
- **'ticks'**, the small clicky percussion
- **'zaps'**, fast pitch sweeps up or down
- **vowels**, whether a sound is more ooo, ahh or eee
- **sub**, the low end, and how much of it is sitting there

all of that gets written into an events file. if it misses a kick or hears one that isn't there, i can just open the file, fix it, and run again. it also draws a diagnostic plot so i can see what it heard against the waveform.

## motion

there are three kinds of control, and they're what make it feel like it's actually playing along.

**kicks break it.** every kick makes part of the machine jump on the frame it lands. a hard cut to a new position, and then springs settle it down. the machine picks which part to move, and avoids doing the same thing over and over. a normal kick splits it or lifts a panel. a really big hit blows the whole thing apart and throws bolts, brackets and debris everywhere.

**the synths repair it.** sub puts weight on the structure. harmonic sounds grow bridges between the broken halves. the vowels shape the blades inside: ooo stacks them into rings, ahh opens them into fans, eee winds them into a double helix. ticks fasten locks one at a time down the spine, and zaps sweep along it. the debris comes back in batches on the ticks as well.

**time fractures.** the machine keeps about two seconds of its own history. each section of it can lag behind the others: none, 70, 180 or 420 ms. so after a big hit, one part reacts straight away and the others catch up a beat later, like a 'visible echo'.

## machines, cameras and looks

there are two machines so far. the first, the slab, is a squarish split casing with silver leaves round a dark bore. the second, the turbine, is the one in the pictures. it's a long machine made of cracked cream stone, with a ring stack at the front and a twisted blade ribbon that shows up whenever the two halves pull apart.

the camera can do three things:

- **locked**, a fixed shot, like a specimen on a table
- **directed**, edited cuts that land on the kicks
- **single take**, one continuous moving shot that leans towards whatever just got hit

and there are a few looks that change the materials and lighting.

## engine

it's python, blender and ffmpeg. the simulation is deterministic, so the same track and the same settings always give the same film, frame for frame. it renders in chunks, so if it crashes halfway through a long render i can run it again and it'll pick up where it left off. at the end it puts the original mix back on the video.
