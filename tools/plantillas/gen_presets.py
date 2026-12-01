import openpyxl,sys,warnings,json
warnings.filterwarnings('ignore')
wb=openpyxl.load_workbook(sys.argv[1],data_only=True)
LABELS=['Blanco','Azul','Rojo','Naranja','Verde','Cian','Amarillo']
STY={'Lisa':'','Rayas verticales':'v','Rayas horizontales':'h','Banda diagonal':'s',None:''}
def h(x):
    if not x: return None
    x=str(x).strip().lstrip('#')
    return [round(int(x[i:i+2],16)/17) for i in (0,2,4)]
def shirt(a,sty,b):
    s=STY[sty]; a=h(a); b=h(b)
    if s and not b: b=[15,15,15] if a!=[15,15,15] else [15,0,0]
    return {'a':a,'b':b if s else None,'style':s or None} if s else {'a':a,'b':None}
ORIG={'RED (original)':'p1','BLU (original)':'p2'}
for i,n in enumerate(['SCO','ENG','BRA','FRA','NED','ARG','FRG']): ORIG[n+' (original)']=i
db=[]
for r in wb['Equipaciones'].iter_rows(min_row=2,values_only=True):
    if not r[1]: continue
    g,n,ab,sh,sty,b,sho,so,gs,gsh,gso,lab,notes=r[:13]
    if n in ORIG: db.append([g,n,ab,ORIG[n],LABELS.index(lab)]); continue
    db.append([g,n,(ab or '')[:3].upper(),shirt(sh,sty,b),h(sho),h(so),{'shirt':h(gs),'shorts':h(gsh),'socks':h(gso)},LABELS.index(lab) if lab in LABELS else 0,notes or ''])
tpl={};order=[]
for r in wb['Plantillas'].iter_rows(min_row=2,values_only=True):
    if not r[0] or r[0]=='Plantilla': continue
    p,slot,eq,ab,lab,sh,sty,b,sho,so,skin,hair,gs,gsh,gso=r[:15]
    if p not in tpl: tpl[p]=[]; order.append(p)
    tpl[p].append({'name':(ab or '')[:3].upper(),'label':LABELS.index(lab) if lab in LABELS else 0,'shirt':shirt(sh,sty,b),'shorts':h(sho),'socks':h(so),'skin':h(skin),'hair':h(hair),'gk':{'shirt':h(gs),'shorts':h(gsh),'socks':h(gso)},'team':eq})
KEYS={'Original':'original','Eurocopa':'eurocopa','Mundial':'mundial','Champions League':'champions','La Liga (ESP)':'liga',
 'La Liga (ESP) - Barcelona':'liga_bar','La Liga (ESP) - Atlético de Madrid':'liga_atm','Premier League (ENG)':'premier','Ligue 1 (FRA)':'ligue1',
 'Serie A (ITA)':'seriea','Bundesliga (GER)':'bundesliga','Liga Portuguesa (POR)':'portugal','Liga Brasileña (BRA)':'brasil','Liga Argentina (ARG)':'argentina'}
P={};LIST=[]
for p in order:
    k=KEYS[p]; LIST.append([k,p])
    if k=='original': continue
    s=tpl[p]; assert len(s)==9,(p,len(s))
    st={t['shirt'].get('style') for t in s if t['shirt'].get('style')}
    assert len(st)<=2,(p,st)
    P[k]={'p1':s[0],'p2':s[1],'opp':s[2:]}
    print(k,[t['name'] for t in s],st)
out='const PRESET_LIST='+json.dumps(LIST,ensure_ascii=False)+';\nconst PRESETS='+json.dumps(P,ensure_ascii=False,separators=(',',':'))+';\nconst KITDB='+json.dumps(db,ensure_ascii=False,separators=(',',':'))+';\n'
open(sys.argv[2],'w').write(out); print(len(out),len(db))
