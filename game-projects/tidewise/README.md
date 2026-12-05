# Tidewise — Evan’s Universe

Editable source lives here, independently of the original chat and Site.
Recovered from Site source commit `08b6d8c8502fb73d9313cd809816048e14730b18`.

- Game: `godot/scripts/game.gd`
- Questions: `godot/data/questions.json` (first answer is correct; display choices shuffle)
- Materials and water: `godot/scripts/*.gdshader`
- Godot project: `godot/project.godot`
- Included single-thread web template: `templates/web_nothreads_release.zip`
- Public game: https://toucan-learn.github.io/evansworld/games/tidewise/index.html

## Editing and rebuilding

Use Godot **4.7.2**. Open `godot/project.godot` to edit and play.
From the repository root run:

```sh
python3 game-projects/tidewise/rebuild.py
pnpm test
pnpm build:pages
```

If Godot is elsewhere, set `GODOT` to its executable path. The rebuild script
uses a temporary copy, runs the game smoke checks, exports the browser build,
compresses the WebAssembly engine and adds the return-to-Games link.
It updates `public/games/tidewise`; the Pages build copies that into `docs`.
Commit source, public files and generated docs together, then push main.
No original chat directory, Site account or server is needed to play/rebuild.

## Play

WASD/arrows move; Space jumps; right-drag looks; wheel zooms; B builds;
L opens learning; Esc pauses. See `godot/PLAY.txt` for the complete guide.
This is a desktop keyboard-and-mouse game; touch controls are not implemented.
Progress saves locally in the current browser. Progress on the original Site
belongs to that origin and does not automatically transfer to GitHub Pages.
