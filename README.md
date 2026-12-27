# Splintered Carbon

Vehicular combat for up to eight players, in the browser. An original game with ten armed vehicles, one arena, bots at four difficulty levels, free for all and team matches. Three.js, cel shaded, no server of its own.

![A car going up in flames](docs/explosion.jpg)

![Title screen](docs/title.jpg)

![The ten vehicles](docs/vehicles.jpg)

- **Play from one file:** open `dist/Splintered-Carbon.html`.
- **Play from source:** `npm start`, then http://localhost:8080. The folder also works on GitHub Pages as it is.
- **Test:** `npm i`, then `npm test`. The other tests are in `tests/`; `drive.mjs` and `ramps.mjs` need `node --import ./tests/three-hook.mjs`.
- **Check the vehicles:** `npm run audit`. Required for every new vehicle, see [docs/ONBOARDING.md](docs/ONBOARDING.md).
- **Rebuild the single file:** `npm run build`.

## Controls

| Action | Keyboard | Controller |
|---|---|---|
| Drive | W A S D | RT, LT, left stick |
| Machine guns | Left mouse or J | A |
| Fire weapon | Right mouse or K | B |
| Boost | Shift | X |
| Switch weapon | Q, E | Y |
| Handbrake | Space | RB |
| Special attack | F | LB |
| Camera, look behind | C, V | View, R3 |
| Pause | Esc | Menu |

## Vehicles

| Vehicle | Kind | Health | Special attack |
|---|---|---|---|
| Ironwake | Muscle | 320 | Rocket ram: two seconds of thrust |
| Tensile | Tuner | 270 | Rocket swarm: eight small rockets that split up |
| Sharkbite | Supercar | 255 | Bite: a burst of speed. Hits hurt them and patch you up |
| Last Fare | Taxi | 330 | Oil slick: whoever follows you spins |
| Scorpion | Recon | 370 | Artillery: six shells on whoever is in front |
| Warhorse | Pickup | 390 | Overdrive: six seconds of blast rounds, no overheating |
| Frostbite Express | Delivery | 420 | Cold front: everyone close to you crawls |
| Crusher 88 | Wrecker | 440 | Tow hook: yanks the car in front of you |
| Deadweight | Semi | 500 | Air horn: a shockwave |
| Marrow | Motorcycle | 210 | Vanish: six seconds, and your first hits do double damage |

## Weapons

Guns never run dry, but they overheat. Everything else comes from pickups, and each pickup turns into something different when it comes back.

| Weapon | What it does |
|---|---|
| Heat seekers | Chase a target. A hard slide shakes them |
| Flamethrower | Short range, high damage |
| Blast rounds | Explosive bullets for eight seconds |
| Rail gun | Charges, then goes through everyone in line |
| Mines | Dropped behind you |
| EMP | Weapons and special down for eight seconds, armor halved |
| Acid spray | Light damage that sticks for a few seconds |
| Javelin | Goes up, then you fly it down with either stick |
| Battering ram | Seven seconds. Boost into someone to launch them |

## Multiplayer

Browsers connect directly with [PeerJS](https://peerjs.com), so players can see each other's IP addresses. Everyone needs the same version. PeerJS's free public service introduces players; to use your own, set `BROKER` in `js/p2p.js`. Inside a Claude page the game uses Claude's live rooms instead.

## Where things are

| File | What it does |
|---|---|
| `models/` | The Blender scripts that model each vehicle and the rider. `sh models/build.sh` rebuilds them all |
| `js/cars.js` | The ten vehicles: numbers, paint, turrets, the rider's arms |
| `js/cardata.js` | The packed models. Made by `models/pack.py` |
| `js/arena.js`, `js/arenaart.js` | The Kiln: what is solid, and how it looks |
| `js/physics.js` | Infini-Rally's physics. `EASY` at the top sets grip, lean and how firmly slides are caught |
| `js/drive.js`, `js/world.js`, `js/deck.js` | Fit that physics to this arena |
| `js/game.js` | Weapons, damage, bots, matches |
| `js/fx.js`, `js/toon.js` | Smoke, fire, sparks, beams; cel shading, ink lines, glow |
| `js/sound.js`, `js/enginedsp.js`, `js/tyredsp.js` | Sound. Engines and tyres are Infini-Rally's |
| `js/tutorial.js` | The firing range lessons |
| `js/pad.js` | Controllers |
| `js/net.js`, `js/p2p.js` | Lobbies and messages |

Physics and engine sound come from Infini-Rally. Three.js and PeerJS are MIT licensed (see `vendor/`).
