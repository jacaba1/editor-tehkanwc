import os, subprocess, re, sys
S=os.path.dirname(os.path.abspath(__file__)); T=os.path.join(S,'build_tmp'); os.makedirs(T,exist_ok=True)
def asm(src, defs=''):
    p=os.path.join(T,src); open(p,'w').write(defs+open(os.path.join(S,src)).read())
    out=p+'.bin'
    r=subprocess.run(['z80asm','-I',T,'-L','-o',out,p],capture_output=True,text=True,cwd=T)
    if r.returncode or 'error' in r.stderr: sys.exit(r.stderr)
    labs={m.group(1):int(m.group(2),16) for m in re.finditer(r'^(\w+):\s+equ \$([0-9a-f]+)',r.stderr,re.M)}
    return open(out,'rb').read(), labs
open(os.path.join(T,'tables.inc'),'w').write('otab:\n        db '+','.join(['0']*28)+'\n')
blob,bl=asm('blob.asm'); tack,_=asm('tackle.asm')
assert len(blob)<=0x1a0 and len(tack)<=0x27, (len(blob),len(tack))
hook,_=asm('subhook.asm','SIGLO: equ 0%02xh\nBLOBLEN: equ %d\nBLOBAT: equ 0ce40h\nTLEN: equ %d\n'%(blob[1],len(blob),len(tack)))
code=hook+blob+tack
w,wl=asm('weather.asm','DSLOP: equ 0%04xh\n'%bl['dslop'])
print('hook',len(hook),'blob',len(blob),'tack',len(tack),'code',len(code),'end %x'%(0x5100+len(code)))
print('OTAB_OFF',len(hook)+bl['otab']-0xce40,'SPRATE_OFF',len(hook)+bl['sprate']+1-0xce40,'dslow %x'%bl['dslow'])
print('weather len',len(w),'wend %x'%wl['wend'], {k:hex(v) for k,v in wl.items() if k in('wx','rowhk','balat','wcfg')})
assert wl['wend']<=0x5700
cp,cl=asm('coop.asm')
print('coop len',len(cp),'cend %x'%cl['cend'],'cchk %x'%cl['cchk'],'SPOWN_OFF',len(hook)+bl['spown']+1-0xce40)
assert cl['cend']<=0x5b00
open(os.path.join(S,'code_coop.hex'),'w').write(cp.hex())
open(os.path.join(S,'code_template3.hex'),'w').write(code.hex())
open(os.path.join(S,'code_weather.hex'),'w').write(w.hex())
