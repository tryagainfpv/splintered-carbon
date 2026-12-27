# Splintered Carbon in Roblox: the prototype

One car (Ironwake), the Kiln, machine guns, explosions, three easy bots. Everything runs on the player's machine and nothing is uploaded.

- `src/` the game. `data/` arena rules and car numbers, exported from the browser game by `export.mjs`
- `bake.mjs` paints the arena, sky and cars with the browser game's own shaders; `pack.py` packs the result into `out/`
- `nat/` remakes the models for Roblox: drops what nobody can see, simplifies within 4 mm, splits car bodies by facing, adds far versions and the smoke (`dump.py`, `see.mjs`, `native.py`)
- `python3 build.py` (in this folder) writes `Splintered-Carbon-Prototype.rbxlx`, which Roblox Studio opens
- `test/` runs the scripts outside Roblox in a stand-in engine and draws what they put on screen. Paths there are for the machine it was made on
