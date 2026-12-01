exec(open('vicplan.py').read().split("WH={")[0])
from PIL import Image
P=open('vic_pal.bin','rb').read()
def col(p,i):
    w=(P[p*32+i*2]<<8|P[p*32+i*2+1]); return ((w&15)*17,((w>>4)&15)*17,((w>>8)&15)*17)
S={8,13,14,15}; D={8,13,14}
wt=[None]*W
for y in range(66,H):
  run=0
  for x in range(W+1):
    if x<W and I[y][x]==15: run+=1; continue
    if run>=12:
      for xx in range(x-run,x):
        if wt[xx] is None: wt[xx]=y
    run=0
for x in range(W):
  if wt[x] is None:
    l=next((wt[i] for i in range(x,-1,-1) if wt[i] is not None),H); r=next((wt[i] for i in range(x,W) if wt[i] is not None),H)
    wt[x]=min(l,r)
Y0=60; EXC=[(0,17)]
inb=lambda y,x: Y0<=y<wt[x] and not any(a<=x<=b for a,b in EXC)
seen=set(); mask=set()
for y in range(Y0,H):
  for x in range(W):
    if (y,x) in seen or not inb(y,x) or I[y][x] not in S: continue
    st=[(y,x)]; seen.add((y,x)); comp=[]
    while st:
      a,b=st.pop(); comp.append((a,b))
      for q in ((a+1,b),(a-1,b),(a,b+1),(a,b-1)):
        if 0<=q[0]<H and 0<=q[1]<W and q not in seen and inb(*q) and I[q[0]][q[1]] in S: seen.add(q); st.append(q)
    if sum(I[a][b] in D for a,b in comp)>=4 and len(comp)>=int(__import__("os").environ.get("MINC","15")): mask|=set(comp)
J=[x for x in range(1,W) if wt[x]!=wt[x-1]]
print('joints',J)
mask={(a,b) for a,b in mask if not any(abs(b-j)<=1 for j in J) or a<wt[b]-6}
im=Image.new('RGB',(W,H))
for yy in range(H):
  for xx in range(W): im.putpixel((xx,yy),col(Pp[yy][xx],I[yy][xx]))
im2=im.copy()
for a,b in mask: im2.putpixel((b,a),(255,0,255))
for x in range(W): im2.putpixel((x,wt[x]-1) if wt[x]<=H else (x,0),(0,255,0)) if wt[x]<=H else None
out=Image.new('RGB',(W*4,(H-48)*8))
out.paste(im.crop((0,48,W,H)).resize((W*4,(H-48)*4),Image.NEAREST),(0,0))
out.paste(im2.crop((0,48,W,H)).resize((W*4,(H-48)*4),Image.NEAREST),(0,(H-48)*4))
out.save('vic_mask.png'); print(len(mask))
import json; json.dump(sorted(mask),open('vic_mask.json','w'))
