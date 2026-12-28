# Splintered Carbon

Vehicular combat for up to eight players, in the browser. An original game with ten armed vehicles, six arenas, bots at four difficulty levels, free for all and team matches. Three.js, cel shaded, no server of its own.

![A car going up in flames](docs/explosion.jpg)

![Title screen](docs/title.jpg)

![The ten vehicles](docs/vehicles.jpg)

- **Play from one file:** open `dist/Splintered-Carbon.html`.
- **Play from source:** `npm start`, then http://localhost:8080. The folder also works on GitHub Pages as it is.
- **Test:** `npm i`, then `npm test`. The other tests are in `tests/`; `drive.mjs` and `ramps.mjs` need `node --import ./tests/three-hook.mjs`.
- **Check the vehicles:** `npm run audit`. Required for every new vehicle, see [docs/ONBOARDING.md](docs/ONBOARDING.md).
- **Rebuild the single file:** `npm run build`.

## Rooms

![The rooms screen](docs/rooms.jpg)

**Play** shows the rooms that are open now and a button to host your own. A new room is full of bots, and everyone who joins takes over from one. Browsers connect straight to each other with PeerJS, and if the host leaves, somebody else takes over. If other players cannot be reached, hosting still gives you the fight with bots. Teams and bot difficulty are in the host's pause menu.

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

## Arenas

| Arena | What it is |
|---|---|
| The Kiln | A dead carbon-fibre plant around a pit of molten resin, with a tower, a roof to climb and a skyway |
| Breaker Bay | A ship-breaking beach. A freighter cut in half that you can drive through, or jump across, a slipway, and a pier over the shallows |
| Deadstick Field | A dead airbase. A control tower with a ramp that winds round it to the top, three green domed hangars, wrecked jets, helicopters and a transport to drive through, and aircraft that still fly over |
| Whiteout Array | A radio telescope in the snow under the northern lights. The dish is a bowl to drive in, with a station roof, a pipe bridge and a hill around it |
| The Tangle | A motorway junction at night. Two levels of overpass with drive-through garages on them, two underpasses, and a car park underneath |
| Foundry Row | Eight blocks of an industrial quarter by day. Streets, alleys, warehouses and a foundry to drive through, a loading dock, and a building site with two floors |

![Breaker Bay](docs/breaker.jpg)

![Deadstick Field](docs/deadstick.jpg)

![Whiteout Array](docs/whiteout.jpg)

![The Tangle](docs/tangle.jpg)

![Foundry Row](docs/foundry.jpg)

The aircraft are original designs, modelled in Blender by `models/aircraft.py`.

![The aircraft](docs/aircraft.jpg)

A new room opens in any of them. After each fight the host picks the next one, or everyone votes if there are two or more people: most votes wins, and a tie is settled at random between the arenas that tied. All of them follow the same rules, which `tests/arena.mjs` checks: no gap narrower than 8 m, broad ramps, and every place reachable. The layouts are in `js/maps.js`.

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

Guns never run dry, but they overheat. Everything else comes from pickups. There are always 26 in play. Take one, and ten seconds later something random appears somewhere random. The only rule is that there is always some repair and some armor about.

| Weapon | What it does |
|---|---|
| Heat seekers | Chase a target. A hard slide shakes them |
| Flamethrower | High damage, reaches 45 m |
| Blast rounds | Explosive bullets for eight seconds |
| Rail gun | Charges, then goes through everyone in line |
| Mines | Dropped behind you |
| EMP | Weapons and special down for eight seconds, armor halved |
| Acid spray | Light damage that sticks for a few seconds, reaches 54 m |
| Javelin | Goes up, then you fly it down with either stick. Look at someone until it locks, then hold the right trigger. Nobody can hurt you while it flies |
| Battering ram | Seven seconds. Boost into someone to launch them |

A wreck counts for whoever did the most damage to it. If someone else struck the last blow, the screen says who finished the job.

In arenas with roads above the ground, bots find their way with a web of joined places, `web` in `js/maps.js`. `tests/web.mjs` drives every stretch of it.

## Multiplayer

Browsers connect directly with [PeerJS](https://peerjs.com), so players can see each other's IP addresses. Everyone needs the same version. PeerJS's free public service introduces players; to use your own, set `BROKER` in `js/p2p.js`. Inside a Claude page the game uses Claude's live rooms instead.

## Where things are

| File | What it does |
|---|---|
| `models/` | The Blender scripts that model each vehicle and the rider. `sh models/build.sh` rebuilds them all |
| `js/cars.js` | The ten vehicles: numbers, paint, turrets, the rider's arms |
| `js/cardata.js` | The packed models. Made by `models/pack.py` |
| `js/maps.js` | The layout of each arena, and where pickups can appear |
| `js/arena.js` | What is solid, how high the ground is, finding a way around |
| `js/arenaart.js`, `js/breakerart.js`, `js/fieldart.js`, `js/snowart.js`, `js/cityart.js` | How the arenas look. `js/scenery.js` and `js/noise.js` hold what they share |
| `js/craft.js`, `js/craftdata.js` | The aircraft: paint, wear, whole or wrecked; and their packed models |
| `js/physics.js` | Infini-Rally's physics. `EASY` at the top sets grip, lean and how firmly slides are caught |
| `js/drive.js`, `js/world.js`, `js/deck.js` | Fit that physics to this arena |
| `js/game.js` | Weapons, damage, bots, matches |
| `js/fx.js`, `js/toon.js` | Smoke, fire, sparks, beams; cel shading, ink lines, glow |
| `js/sound.js`, `js/enginedsp.js`, `js/tyredsp.js` | Sound. Engines and tyres are Infini-Rally's |
| `js/tutorial.js` | The firing range lessons |
| `js/pad.js` | Controllers |
| `js/net.js`, `js/p2p.js` | Lobbies and messages |

Physics and engine sound come from Infini-Rally. Three.js and PeerJS are MIT licensed (see `vendor/`).
