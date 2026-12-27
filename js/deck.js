// The physics treats every surface as a deck, so cars can be on top of or beneath anything in the arena.
import {ground} from './arena.js';
const D={h:0};
export function deckAt(x,z,y){D.h=ground(x,z,(y??3)+.25);return D}
export const slabOver=()=>null;
