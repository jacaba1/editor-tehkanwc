exec(open('vicplan.py').read().split("WH={")[0])
import json
tiles={}
bad=[]
for (r,c),(code,p,a) in T.items():
  if p not in (9,10): continue
  has=any(px(code,x,y) in (4,5,6,7) for x in range(8) for y in range(8))
  if not has: continue
  if cnt[code]>1 or code<0x100: bad.append((hex(code),r,c,cnt[code]))
  tiles[code]=[code,c,r]
print('bad',bad, len(tiles))
json.dump(sorted(tiles.values()),open('vic_shirt.json','w'))
