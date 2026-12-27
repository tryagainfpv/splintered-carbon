# health of each car, and what each attack does. The one place to balance the game from: python3 tune.py
import re
HP=dict(ironwake=330,tensile=308,warhorse=388,sharkbite=288,lastfare=368,scorpion=378,frostbite=405,crusher=388,deadweight=408,marrow=254)
HIT=dict(gun=.95,hot=2.0,seek=21,small=11.5,fire=2.7,acid=1.5,burn=1.8,rail=50,mine=34,emp=14,jav=110,bash=70,ram=48,bite=40,artillery=19,scream=30,freeze=24,hook=37)
s=open('/home/claude/rbx/game/CarSpecs.luau').read()
for k,v in HP.items():
    i=re.search(r'\b'+k+r' ?= ?\{',s).start();m=re.compile(r'\bhp ?= ?[\d.]+').search(s,i);s=s[:m.start()]+f'hp={v}'+s[m.end():]
open('/home/claude/rbx/game/CarSpecs.luau','w').write(s)
r=open('/home/claude/rbx/game/Rules.luau').read();r=re.sub(r'local HIT = \{[^}]*\}','local HIT = { '+', '.join(f'{k} = {v}' for k,v in HIT.items())+' }',r);open('/home/claude/rbx/game/Rules.luau','w').write(r)
print([m for m in re.findall(r'\bhp=(\d+)',s)])
