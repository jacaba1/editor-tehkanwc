from PIL import Image
v=open('vic_vram.bin','rb').read(); P=open('vic_pal.bin','rb').read()
g=open('rom/twc-12.bin','rb').read()
XO=[4,0,12,8,20,16,28,24]
def col(p,i):
    w=(P[p*64+i*2]<<8|P[p*64+i*2+1]) if False else (P[p*32+i*2]<<8|P[p*32+i*2+1])
    return ((w&15)*17,((w>>4)&15)*17,((w>>8)&15)*17)
img=Image.new('RGB',(256,256)); idx=Image.new('RGB',(256,256))
from collections import Counter
cnt=Counter()
for r in range(32):
  for c in range(32):
    t=r*32+c; a=v[0x400+t]; code=v[t]+((a&0x10)<<4); p=a&15
    for y in range(8):
      for x in range(8):
        bo=code*256+y*32+XO[x]; b=g[bo>>3]; n=(b>>4) if (bo&7)==0 else b&15
        img.putpixel((c*8+x,r*8+y),col(p,n))
        if 7<=r<=17 and n: cnt[(p,n)]+=1
img.resize((768,768),Image.NEAREST).save('vic_r.png')
img.crop((0,48,256,152)).resize((1024,416),Image.NEAREST).save('vic_crop.png')
print(sorted(cnt.items()))
import sys
def hl(groups,name):
  im=img.copy()
  for r in range(6,19):
    for c in range(32):
      t=r*32+c; a=v[0x400+t]; code=v[t]+((a&0x10)<<4); p=a&15
      for y in range(8):
        for x in range(8):
          bo=code*256+y*32+XO[x]; b=g[bo>>3]; n=(b>>4) if (bo&7)==0 else b&15
          for gi,(gp,gn) in enumerate(groups):
            if p in gp and n in gn: im.putpixel((c*8+x,r*8+y),[(255,0,255),(0,255,0),(0,0,0),(255,255,0)][gi])
  im.crop((0,48,256,152)).resize((1024,416),Image.NEAREST).save(name)
hl([((10,),(13,14,15)),((9,),(12,)),((12,),(13,14,15)),((10,12),(8,))],'vic_h1.png')
hl([((11,13),range(16)),((12,),range(16))],'vic_h2.png')
