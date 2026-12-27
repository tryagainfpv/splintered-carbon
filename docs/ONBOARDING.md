# Adding a vehicle

1. **Model it.** Write `models/<name>.py` with the tools in `models/kit.py`. Use `c.mg` or `c.gatling` for guns, `c.pipe` for exhausts, `c.lamp` for lights and `c.pod` for rocket launchers. Each of them builds the part and writes down where it is. Never type a gun or exhaust position into the game.
2. **Pack it.** Add the name to `ORDER` in `models/pack.py`, then `NPZ=<folder> sh models/build.sh <name>`. Needs `pip install bpy`.
3. **Describe it.** Add an entry to `CARS` in `js/cars.js`: name, driver, health, weight, gears, engine voice, paint and special attack.
4. **Look at it.** `node tests/sheet.mjs <name>` takes pictures from six sides.
5. **Audit it.** `npm run audit`. **A vehicle that fails does not go in the game.** `node tests/vehicles.mjs <name> pics` lists every check and takes pictures with guns and boost on.
6. **Drive it.** `node --import ./tests/three-hook.mjs tests/drive.mjs` and `ramps.mjs`.

## What the audit checks

It plays the real game, holds the triggers down, and catches every bullet, rocket and flame as it appears. Then it compares where each one started with the actual shape of the vehicle.

| Part | Rule |
|---|---|
| Machine guns | Every bullet starts within 2 cm of the end of a barrel. Every gun takes its turn. Nothing on the vehicle is in the line of fire |
| Launchers | Rockets start at the mouth of a tube and clear the vehicle |
| Flames, acid, EMP | Come out of the guns |
| Boost | Comes out of every exhaust and from nowhere else, at the open end of a hollow pipe, the way the pipe points, without touching the vehicle |
| Head lamps | White, at the front, facing forward |
| Tail lamps | Red, at the back, facing back. They brighten under braking |
| Turn lamps | Amber, front and back |
| All lamps | Not buried or covered, in matching pairs, and nothing else glows |
