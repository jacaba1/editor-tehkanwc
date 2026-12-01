# converts the logo image: white background -> transparent, crop, scale, 14-colour quantise
import sys
from PIL import Image, ImageFilter
from collections import deque
src=sys.argv[1]; out=sys.argv[2]
im=Image.open(src).convert('RGB'); W,H=im.size; px=im.load()
# background: flood fill from the border over near-white pixels
bg=[[False]*W for _ in range(H)]
q=deque([(x,y) for x in range(W) for y in (0,H-1)]+[(x,y) for y in range(H) for x in (0,W-1)])
def white(p): return min(p)>=200 and max(p)-min(p)<40
while q:
  x,y=q.popleft()
  if x<0 or y<0 or x>=W or y>=H or bg[y][x] or not white(px[x,y]): continue
  bg[y][x]=True; q.extend([(x+1,y),(x-1,y),(x,y+1),(x,y-1)])
a=Image.new('L',(W,H)); ap=a.load()
for y in range(H):
  for x in range(W): ap[x,y]=0 if bg[y][x] else 255
rgba=im.copy(); rgba.putalpha(a)
bb=a.getbbox(); rgba=rgba.crop(bb); print('bbox',bb,rgba.size)
rgba.save(out)
