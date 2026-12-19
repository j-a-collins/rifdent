**reco** is some software for making an audio-reactive video for a new rifdent track. *reco* as in ‘reconstitution’. nothing is keyframed by hand. the code analyses a finished track and outputs a finished film.

the film is always the same idea: a kind of impossible procedural machine gets knocked apart by the music and then slowly puts itself back together. kicks break, synths repair. by the end of the track it’s mostly whole again, but never back to exactly where it started.

it runs on my laptop, offline, with blender doing the rendering in the background. making a video for reco pushed the code a long way, so this covers the original idea and everything *reco* added to it.

![the turbine at rest, split open by a kick, and blown apart by the biggest hit](content/posts/img/reco-turbine.webp)

three moments from the same 12 second test track (a snippet of *reco*): the machine at rest, split open by a kick, and blown apart by the biggest hit, with the debris starting to find its way back to its original state.

## listening

before anything moves, the track gets analysed in 5 ms steps. it’s looking for a handful of things:

- **kicks**, the big hits
- **noise hits**, short bursts of noise that land as hard as a kick
- **re-struck sub**, when the sub gets hit again while it’s still ringing
- **‘ticks’**, the small clicky percussion
- **‘zaps’**, fast pitch sweeps up or down
- **zip runs**, quick strings of zaps
- **click trains**, runs of clicks that speed up or slow down
- **vowels**, whether a sound is more ooo, ahh or eee
- **vox exposure**, how present the vocal synth is overall
- **sub**, the low end, and how much of it is sitting there

all of that gets written into an events file. if it misses a kick or ‘hears’ one that isn’t there, i can just open the file, fix it, and run again. it also draws a diagnostic plot so i can see what it heard against the waveform. my first go at rendering *reco* missed most of its big hits, because a long sub was sitting under them. it also read every flicker in the vocal synth as a vowel change and kept cutting to the wrong part. so the listening got retuned to the track, which is where the noise hits, re-struck sub, zip runs, click trains and vox exposure came from.

## motion

there are three kinds of control, and they’re what make it feel like it’s actually playing along.

**kicks break it.** every kick makes part of the machine jump on the frame it lands. a hard cut to a new position, and then springs settle it down. the machine picks which part to move, and avoids doing the same thing over and over. a normal kick splits it or lifts a panel. a really big hit blows the whole thing apart and throws bolts, brackets and debris everywhere.

**the synths repair it.** sub puts weight on the structure. harmonic sounds grow bridges between the broken halves. the vowels shape the blades inside: *ooo* stacks them into rings, *ahh* opens them into fans, *eee* winds them into a double helix. ticks fasten locks one at a time down the spine, and zaps sweep along it. the debris comes back in batches on the ticks as well.

**time fractures.** the machine keeps about two seconds of its own history. each section of it can lag behind the others: none, 70, 180 or 420 ms. so after a big hit, one part reacts straight away and the others catch up a beat later, like a ‘visible echo’.

## getting stranger

*reco* gets more frenetic as it goes, and i wanted the film to start as a strange, impossible object and end up somewhere much more extreme. so there’s an escalation curve that builds over the track, from time and from how hard the music is going. everything below gets more intense as it rises.

**drops and peaks explode it.** a hit after 4.5 seconds or more of quiet, or one of the loudest peaks, blows the whole thing apart. more debris, and faster.

**it glitches.** stutters freeze it and repeat a few frames. snaps throw a part out and back. the light strobes, never more than three flashes a second. shapes mutate. only two of these can happen at once, so it never turns to mush.

**it morphs.** from about a third of the way in, every explosion rebuilds it as a different, weirder machine. the parts it gets wrong come back cobalt.

**click trains ratchet it.** when a run of clicks speeds up, part of the machine turns one notch per click, then slams back at the end of the run.

**it goes still.** just before some drops everything stops dead for a second or so, so the hit lands harder.

## the opening

*reco* starts quiet, which left an almost frozen picture for the first half minute. so now the film opens with the machine assembling itself out of scattered parts. risers pull it tight with tension, and the camera turns slowly and pushes in. it’s whole by about 30 seconds, just in time to get broken.

## machines, cameras and looks

there are two machines so far. the first, the slab, is a squarish split casing with silver leaves round a dark bore. the second, the turbine, is the one in the pictures. it’s a long machine made of cracked cream stone, with a ring stack at the front and a twisted blade ribbon that shows up whenever the two halves pull apart.

the camera can do three things:

- **locked**, a fixed shot but it can also drift: a slow turn that follows the tonal bed, and a push in during quiet parts, reset by every explosion. this is the one i used for *reco*
- **directed**, edited cuts that land on the kicks
- **single take**, one continuous moving shot that leans towards whatever just got hit

and there are a few looks that change the materials and lighting. for *reco* i stayed with the original palette: cracked cream stone in a pale grey void. cobalt creeps into the cracks as the film goes on, and the light gets a little harder.

then there’s one last pass that makes the whole thing look like a found vhs tape, an artifact from the future found in old media. the tape decays over the track, with more noise, more tracking wobble and the colour fading towards cyan. it steadies during the still moments. at the very end it tears, goes to snow, then black.

![three frames from reco at 0:12, 2:15 and 2:56](content/posts/img/reco-film.webp)

three moments from reco: the machine still putting itself together at 12 seconds, rebuilt wrong and half cobalt after the drop at 2:15, and nearly unrecognisable by 2:56, with the tape falling apart around it.

## engine

it’s python, blender and ffmpeg. the simulation is deterministic, so the same track and the same settings always give the same film, frame for frame. it renders in chunks, so if it crashes halfway through a long render i can run it again and it’ll pick up where it left off. at the end it puts the original mix back on the video.
