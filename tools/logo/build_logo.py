import json, sys
from PIL import Image
S='../../'  # raiz del repositorio (ejecutar desde tools/logo)
cut=Image.open('cut.png')
def fit(w,h):
  im=cut.copy(); r=min(w/im.width,h/im.height); nw,nh=round(im.width*r),round(im.height*r)
  rgb=Image.new('RGB',im.size,(0,0,0)); rgb.paste(im,(0,0),im)
  rgb=rgb.resize((nw,nh),Image.LANCZOS); al=im.split()[3].resize((nw,nh),Image.LANCZOS)
  c=Image.new('RGB',(w,h)); m=Image.new('L',(w,h),0)
  c.paste(rgb,((w-nw)//2,(h-nh)//2)); m.paste(al,((w-nw)//2,(h-nh)//2))
  return c,m
BIG=(192,128); SMALL=(96,64)
bc,bm=fit(*BIG); sc,sm=fit(*SMALL)
# palette: 0 black, 14 white (copyright text), 14 others from k-means of opaque pixels
pix=[]
for c,m in ((bc,bm),(sc,sm)):
  cp=c.load(); mp=m.load()
  for y in range(c.height):
    for x in range(c.width):
      if mp[x,y]>=128: pix.append(cp[x,y])
pix=[tuple(round(v/17)*17 for v in p) for p in pix]
import numpy as np
P=np.array(pix,dtype=float)
# k-means (15 centres) with farthest-point initialisation, so saturated colours survive
# seeds picked from the logo's main colours (4-bit), refined a little by k-means
SEEDS=[(15,1,1),(9,1,1),(11,13,1),(15,15,1),(1,3,7),(1,7,13),(1,7,3),(3,11,15),(1,3,5),(5,5,5),(1,5,11),(7,8,1),(8,13,15),(4,1,1),(15,15,15)]
C=np.array(SEEDS,dtype=float)*17
for it in range(4):
  lab=np.argmin(((P[:,None,:]-C[None,:,:])**2).sum(2),axis=1)
  C=np.array([P[lab==k].mean(0) if (lab==k).any() else C[k] for k in range(15)])
cols=[tuple(int(v) for v in c) for c in C]
snap=lambda c: tuple(round(v/17) for v in c)  # 4-bit
c4=[snap(c) for c in cols]
# drop the one nearest to white (white is fixed at 14), keep 14
wi=min(range(15),key=lambda i: sum((15-v)**2 for v in c4[i])); del c4[wi]
pal=[None]*16; pal[0]=(0,0,0); pal[14]=(15,15,15)
free=[i for i in range(16) if pal[i] is None]
for i,c in zip(free,c4): pal[i]=c
def idx(rgb):
  best=None
  for i in range(16):
    if i==0: continue
    p=pal[i]; d=sum((p[k]*17-rgb[k])**2 for k in range(3))
    if best is None or d<best[0]: best=(d,i)
  return best[1]
def index_img(c,m):
  cp=c.load(); mp=m.load(); out=[[0]*c.width for _ in range(c.height)]
  for y in range(c.height):
    for x in range(c.width):
      if mp[x,y]>=128: out[y][x]=idx(cp[x,y])
  return out
bi=index_img(bc,bm); si=index_img(sc,sm)
def tiles_of(img,cols,rows):
  t=[]
  for r in range(rows):
    row=[]
    for c in range(cols):
      row.append(tuple(img[r*8+y][c*16+x] for y in range(8) for x in range(16)))
    t.append(row)
  return t
bt=tiles_of(bi,12,16); st=tiles_of(si,6,8)
BL=tuple([0]*128)
# big logo tiles: codes 0x301.. (0x300 = blank)
bigmap={}; nxt=0x301; tilegfx={0x300:BL}
for row in bt:
  for t in row:
    if t!=BL and t not in bigmap: bigmap[t]=nxt; tilegfx[nxt]=t; nxt+=1
print('big unique tiles',len(bigmap),'last',hex(nxt-1))
assert nxt<=0x400
# small logo: pool of the original small-logo tiles (+0x135-0x139), 0x100 is blank
pool=[0x1b0,0x1b2,0x1b3,0x1b6,0x1b7,0x1b8,0x1b9,0x1ba,0x1bc,0x1bd]+list(range(0x1e0,0x200))+list(range(0x135,0x13a))
smap={}
for row in st:
  for t in row:
    if t!=BL and t not in smap: smap[t]=pool[len(smap)]
print('small unique tiles',len(smap),'pool',len(pool))
assert len(smap)<=len(pool)
for t,c in smap.items(): tilegfx[c]=t
# blank the pool tiles we don't use
for c in pool[len(smap):]: tilegfx[c]=BL
# encode tiles
SX=[4,0,12,8,20,16,28,24]; SX=SX+[256+v for v in SX]
def enc(px):
  b=bytearray(64)
  for y in range(8):
    for x in range(16):
      bo=y*32+SX[x]; v=px[y*16+x]
      if bo&7==0: b[bo>>3]|=v<<4
      else: b[bo>>3]|=v
  return bytes(b)
til=[[c,enc(px).hex()] for c,px in sorted(tilegfx.items())]
# palette 13 in main ROM (xBGR big-endian)
palb=b''.join(bytes([p[2],(p[1]<<4)|p[0]]) for p in pal)
# small map 8x8 at main 285a (attr 1d fixed: tile 0x100+code); logo 6 cols centred -> cols 1..6
smallmap=bytearray(64)
for r in range(8):
  for c in range(6):
    t=st[r][c]; smallmap[r*8+1+c]=(smap[t]-0x100) if t!=BL else 0
# big records in sub ROM 7a00: list of 32 pointers + one record per row (rows 4-19, cols 2-13)
orig=open(S+'rom/twc-4.bin','rb').read()
L=0x4995; optr=[orig[L+2*i]|orig[L+2*i+1]<<8 for i in range(32)]
base=0x7a00; recs=bytearray(); ptrs=[]
recat=base+64
for i in range(32):
  r=i-4
  if 0<=r<16:
    codes=[bigmap.get(t,0x300) if t!=BL else 0x300 for t in bt[r]]
    assert all(c>>8==3 for c in codes)
    addr=0xe000+i*64+2*2
    rec=bytes([addr&255,addr>>8,12,0x3d])+bytes(c&255 for c in codes)
    ptrs.append(recat+len(recs)); recs+=rec
  else: ptrs.append(optr[i])
sub=bytes(b for p in ptrs for b in (p&255,p>>8))+bytes(recs)
print('sub bytes',len(sub),'end',hex(base+len(sub)))
assert base+len(sub)<=0x8000
data={'til':til,'main':[[0x1093,palb.hex()],[0x285a,bytes(smallmap).hex()]],
      'sub':[[base,sub.hex()],[0x4958,'%02x%02x'%(base&255,base>>8)]],
      'subsmall':[[0x4d9f+32*r,bytes(b for c in range(8) for b in ((smallmap[r*8+c],0x1d) if smallmap[r*8+c] else (0,0))).hex()] for r in range(8)]}
json.dump(data,open('logo_patch.json','w'))
# previews
def prev(img,name,sc=3):
  h=len(img); w=len(img[0]); p=Image.new('RGB',(w,h))
  p.putdata([tuple(v*17 for v in pal[img[y][x]]) for y in range(h) for x in range(w)])
  p.resize((w*sc,h*sc),Image.NEAREST).save(name)
prev(bi,'big.png'); prev(si,'small.png')
print('pal',[('%x%x%x'%p) for p in pal])
