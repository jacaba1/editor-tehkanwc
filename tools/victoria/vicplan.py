from collections import Counter
v=open('vic_vram.bin','rb').read(); g=bytearray(open('rom/twc-12.bin','rb').read())
XO=[4,0,12,8,20,16,28,24]
def px(code,x,y):
  bo=code*256+y*32+XO[x]; b=g[bo>>3]; return (b>>4) if (bo&7)==0 else b&15
T={}
for r in range(7,18):
  for c in range(2,30):
    t=r*32+c; a=v[0x400+t]; T[(r,c)]=(v[t]+((a&0x10)<<4), a&15, a)
cnt=Counter(code for code,p,a in T.values())
# full image of indices for rows 7-17
W,H=28*8,11*8
I=[[0]*W for _ in range(H)]; Pp=[[0]*W for _ in range(H)]
for (r,c),(code,p,a) in T.items():
  assert a&0xc0==0
  for y in range(8):
    for x in range(8): I[(r-7)*8+y][(c-2)*8+x]=px(code,x,y); Pp[(r-7)*8+y][(c-2)*8+x]=p
# per pal per entry, which rows
for p in (10,12):
  for e in (1,2,9,12):
    loc=Counter(((yy//8)+7,(xx//8)+2) for yy in range(H) for xx in range(W) if Pp[yy][xx]==p and I[yy][xx]==e)
    print(p,e,dict(loc))
from PIL import Image
P=open('vic_pal.bin','rb').read()
def col(p,i):
    w=(P[p*32+i*2]<<8|P[p*32+i*2+1]); return ((w&15)*17,((w>>4)&15)*17,((w>>8)&15)*17)
WH={8,13,14,15}
Y0=int(__import__('os').environ.get('Y0','14'))
seen=set(); comps=[]
for yy in range((Y0-7)*8,(16-7)*8):
  for xx in range(W):
    if (yy,xx) in seen or I[yy][xx] not in WH or Pp[yy][xx] not in (10,12): continue
    st=[(yy,xx)]; seen.add((yy,xx)); comp=[]
    while st:
      a,b=st.pop(); comp.append((a,b))
      for da,db in ((1,0),(-1,0),(0,1),(0,-1)):
        q=(a+da,b+db)
        if (Y0-7)*8<=q[0]<(16-7)*8 and 0<=q[1]<W and q not in seen and I[q[0]][q[1]] in WH and Pp[q[0]][q[1]] in (10,12):
          seen.add(q); st.append(q)
    comps.append(comp)
MIN=int(__import__('os').environ.get('MIN','12'))
big=[c for c in comps if len(c)>=MIN]
print('comps',len(comps),'big',[len(c) for c in big])
im=Image.new('RGB',(W,H))
for yy in range(H):
  for xx in range(W): im.putpixel((xx,yy),col(Pp[yy][xx],I[yy][xx]))
for c in big:
  for a,b in c: im.putpixel((b,a),(255,0,255))
im.crop((0,40,W,H)).resize((W*5,(H-40)*5),Image.NEAREST).save('vic_sh.png')
