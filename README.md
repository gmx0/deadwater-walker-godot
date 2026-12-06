# Deadwater Walker

A small, top-down salvage roguelike. A flooded district still has three sealed records, and your walker is the only ride out. Enter any two buildings on foot, recover the amber cores, then return to the west lift aboard the walker. A third core is optional. The world advances only when you act.

## Play

Open `project.godot` in Godot 4.6.3 and press F5. For a Web export, serve the extracted export directory over local HTTP and open its `index.html` in a WebGL 2 browser. The Linux x86_64 export runs directly after extraction; make it executable if necessary.

| Key | Action |
| --- | --- |
| WASD / arrows | Move one tile. Hold to repeat. |
| F | Disembark onto dry ground, or board the walker from the same or a neighboring tile. |
| E | Recover a core while standing on it; at the west lift, extract with two cores aboard. |
| Space | Wait a turn. |
| R / N | Restart this seed / try the next seed. |

The walker can wade through blue water, but won't fit through mint doors or dense brush. The pilot can enter buildings but can't wade. Red cells pulse on the next action; get clear, or take damage to the hull or suit. The lift and rooms are safe from pulses. A core restores one suit pip. Blocked moves don't advance time. Try seeds 82 and 83 (use N from the first run).

## Source and assets

The gameplay, setting and vector art are original to this prototype, with no imported imagery or audio. Scene/export scaffolding and Godot notices were carried over from a copy of the Last Array prototype. The fallback font is supplied by Godot; see `GODOT_NOTICES.txt`. The game does not use network services or accounts.
