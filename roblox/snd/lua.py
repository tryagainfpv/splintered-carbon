import json;L=json.load(open('/home/claude/rbx/snd/out/list.json'));f=lambda v:('%.4f'%v).rstrip('0').rstrip('.')
o='''-- The game's sounds. They live in seven files, uploaded to the account that owns the game. FILE holds the number of each file.
-- LIST says where in a file each sound is: its start and length in seconds, how loud it is, and for engines the revs it was made at
return {
	FILE = {
'''+''.join(f'\t\t{k} = "",\n' for k in dict.fromkeys(v['f'] for v in L.values()))+'\t},\n\tLIST = {\n'+''.join(f'\t\t{k} = {{ "{v["f"]}", {f(v["a"])}, {f(v["l"])}, {f(v["g"])}{", "+str(v["r"]) if "r" in v else ""} }},\n' for k,v in L.items())+'\t},\n}\n'
open('/home/claude/rbx/game/Sounds.luau','w').write(o)
