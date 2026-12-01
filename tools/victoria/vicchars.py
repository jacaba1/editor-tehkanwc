exec(open('vicplan.py').read().split("WH={")[0])
import json
from collections import Counter
mask=set(map(tuple,json.load(open('vic_mask.json'))))
# also remap pixels: pal10 idx1 -> 3 ; pal12 idx9 -> 12, idx1 -> 3
mods={}  # code -> {(x,y):new}
pc=Counter()
for yy in range(H):
  for xx in range(W):
    p=Pp[yy][xx]; i=I[yy][xx]; new=None
    if (yy,xx) in mask:
      pc[p]+=1
      if p==10: new = 1 if i in (8,13) else 2
      elif p==12: new = 9 if i in (8,13) else 1
      else: raise Exception(p)
    elif p==10 and i==1: new=3
    elif p==12 and i==9: new=12
    elif p==12 and i==1: new=3
    if new is not None:
      r,c=yy//8+7,xx//8+2; code=T[(r,c)][0]
      mods.setdefault(code,{})[(xx%8,yy%8)]=new
print(pc, len(mods), sorted(hex(c) for c in mods))
print('repeated hit',[hex(c) for c in mods if cnt[c]>1])
codes=sorted(set(code for code,p,a in T.values())); print('pic code range',hex(min(codes)),hex(max(codes)), len(codes))
out=[]
for code,m in sorted(mods.items()):
  old=bytes(g[code*32:code*32+32]); nb=bytearray(old)
  for (x,y),n in m.items():
    bo=code*256+y*32+XO[x]; i=bo>>3
    nb[i-code*32]= ((nb[i-code*32]&0x0f)|(n<<4)) if (bo&7)==0 else ((nb[i-code*32]&0xf0)|n)
  out.append([code,sum(old)&0xffff,bytes(a^b for a,b in zip(old,nb)).hex()])   # suma del original + XOR
json.dump(out,open('vic_chars.json','w')); print(len(json.dumps(out)))
