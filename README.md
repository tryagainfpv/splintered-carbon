# Splintered Carbon

Vehicular combat for up to eight players, in the browser. An original game with four armed cars, one arena, bots at four difficulty levels, free for all and team matches. Three.js, cel shaded, no server of its own.

![A car going up in flames](docs/explosion.jpg)

![Title screen](docs/title.jpg)

- **Play from one file:** open `dist/Splintered-Carbon.html`.
- **Play from source:** `npm start`, then http://localhost:8080. The folder also works on GitHub Pages as it is.
- **Test:** `npm i`, then `node tests/play.mjs`, `node tests/peer.mjs`, `node tests/pad.mjs`, `node tests/arms.mjs`, `node tests/tutorial.mjs`, `node --import ./tests/three-hook.mjs tests/drive.mjs` (and `ramps.mjs`).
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
| `js/cars.js` | The four cars: numbers, paint, armour, guns |
| `js/arena.js`, `js/arenaart.js` | The Kiln: what is solid, and how it looks |
| `js/physics.js` | Infini-Rally's physics. `EASY` at the top sets grip, lean and how firmly slides are caught |
| `js/drive.js`, `js/world.js`, `js/deck.js` | Fit that physics to this arena |
| `js/game.js` | Weapons, damage, bots, matches |
| `js/fx.js`, `js/toon.js` | Smoke, fire, sparks, beams; cel shading, ink lines, glow |
| `js/sound.js`, `js/enginedsp.js`, `js/tyredsp.js` | Sound. Engines and tyres are Infini-Rally's |
| `js/tutorial.js` | The firing range lessons |
| `js/pad.js` | Controllers |
| `js/net.js`, `js/p2p.js` | Lobbies and messages |

Car meshes, physics and engine sound come from Infini-Rally. Three.js and PeerJS are MIT licensed (see `vendor/`).
