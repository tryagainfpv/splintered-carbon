#!/bin/sh
# Models every vehicle and packs them:  sh models/build.sh [name ...]
cd "$(dirname "$0")";for k in ${*:-ironwake tensile sharkbite lastfare scorpion warhorse frostbite crusher deadweight marrow};do python3 $k.py 2>&1 | grep -v "No mesh data" | cut -c1-120||exit 1;done;python3 pack.py ${NPZ:-/home/claude/npz}
python3 aircraft.py && python3 pack.py "${NPZ:-/home/claude/npz}" craft
