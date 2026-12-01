SS=manager.machine.devices[":sub"].spaces["program"]
local f=0
local total=tonumber(os.getenv("TOTAL") or "30000")
local mode=os.getenv("MODE") or "1"
local sys=manager.machine.ioport.ports[":SYSTEM"]
local coin=sys.fields["Coin 1"]; local st1=sys.fields["1 Player Start"]; local st2=sys.fields["2 Players Start"]
local sp=manager.machine.devices[":maincpu"].spaces["program"]
local cpu=manager.machine.devices[":maincpu"]
local boots=0
DX=0;DY=0;BTN=false;DX2=0;DY2=0;BTN2=false
TX=sp:install_read_tap(0xf800,0xf813,"inp",function(o,d,m)
  if o==0xf800 then return (0x80+DX)&0xff elseif o==0xf801 then return (0x80+DY)&0xff
  elseif o==0xf803 then if BTN then return d & 0xdf else return d|0x20 end
  elseif o==0xf810 then return (0x80+DX2)&0xff elseif o==0xf811 then return (0x80+DY2)&0xff
  elseif o==0xf813 then if BTN2 then return d & 0xdf else return d|0x20 end end
  return d end)
TW=sp:install_write_tap(0xd000,0xd000,"boot",function(o,d,m) if cpu.state["PC"].value==0x13e3 then boots=boots+1 end end)
local dirs={{40,0},{-40,0},{0,40},{0,-40},{40,40},{-40,-40},{40,-40},{-40,40},{0,0}}
local rs=12345
local function rnd(n) rs=(rs*1103515245+12345)%2147483648; return rs%n end
local cur=1; local cur2=1; local hold=0; local hold2=0
local losses=0; local pcool=0; local drib=0; local spd=0; local dslnop=0; local inmatch=0
local function s16(v) if v>=0x8000 then return v-0x10000 end return v end
emu.register_frame_done(function()
  f=f+1
  local m=f%7000
  if m==300 or m==320 then coin:set_value(1) elseif m==305 or m==325 then coin:set_value(0) end
  if m==400 then if mode=="2" then st2:set_value(1) else st1:set_value(1) end elseif m==405 then st1:set_value(0); st2:set_value(0) end
  if f%30==0 then cur=rnd(9)+1; cur2=rnd(9)+1 end
  DX=dirs[cur][1]; DY=dirs[cur][2]; DX2=dirs[cur2][1]; DY2=dirs[cur2][2]
  if hold>0 then hold=hold-1; BTN=true else BTN=false; if rnd(40)==0 then hold=({3,5,12,30})[rnd(4)+1] end end
  if hold2>0 then hold2=hold2-1; BTN2=true else BTN2=false; if rnd(40)==0 then hold2=({3,5,12,30})[rnd(4)+1] end end
  local c=sp:read_u8(0xcdfb); if c==40 and pcool~=40 then losses=losses+1; lossp=sp:read_u16(0xcdc0); lossf=f end; pcool=c
  if lossf and f==lossf+30 then local o=sp:read_u8(0xcdc2); if o>=0x80 then stillloose=(stillloose or 0)+1 elseif sp:read_u16(0xcdc0)==lossp then same=(same or 0)+1 else other=(other or 0)+1 end end
  if sp:read_u8(0xcfea)>=0x80 then inmatch=inmatch+1 end
  if sp:read_u8(0xcfab)==0 then dslnop=dslnop+1 end
  local own=sp:read_u8(0xcdc2)
  if own>=0x80 and sp:read_u8(0xcda9)<2 then local bx=s16(sp:read_u16(0xcd87)); local by=s16(sp:read_u16(0xcd8d)); bn=(bn or 0)+1; bs=(bs or 0)+math.sqrt(bx*bx+by*by) end
  if own<0x80 then local p=sp:read_u16(0xcdc0); if p>=0xc800 and p<0xd000 and (sp:read_u8(p)&4)~=0 then
     local vx=s16(sp:read_u16(p+7)); local vy=s16(sp:read_u16(p+13)); drib=drib+1; spd=spd+math.sqrt(vx*vx+vy*vy)
     local x=sp:read_u16(p+5); local y=sp:read_u16(p+11)
     if lastp==p and lastf==f-1 then local dx=x-lx; local dy=y-ly; if math.abs(dx)<8 and math.abs(dy)<8 then dn=(dn or 0)+1; dsum=(dsum or 0)+math.sqrt(dx*dx+dy*dy) end end
     lastp=p; lastf=f; lx=x; ly=y end end
  if sp:read_u8(0xcfea)>=0x80 then
    local c4=(sp:read_u16(0xcdc4)-0xc800)//0x40; local p2=SS:read_u8(0xc241)
    local nh=0; local st=false
    for i=0,10 do local fl=sp:read_u8(0xc800+i*0x40) if fl&4~=0 then nh=nh+1 if i~=c4 and i~=p2 then st=true end end end
    if st then strays=(strays or 0)+1 end
    local own=sp:read_u8(0xcdc2)&0x81; local cp=sp:read_u16(0xcdc0)
    if own==0 and cp>=0xc800 and cp<0xcac0 and (sp:read_u8(cp)&0x40)==0 then nob6=(nob6 or 0)+1 end
    if own==0 and LOWN0==0 and LCP and cp~=LCP and cp>=0xc800 and cp<0xcac0 then
      local dx=math.abs(sp:read_u16(cp+5)-sp:read_u16(LCP+5)); local dy=math.abs(sp:read_u16(cp+11)-sp:read_u16(LCP+11))
      if dx+dy>24 then tele=(tele or 0)+1 end
      local ri=(cp-0xc800)//0x40; local li=(LCP-0xc800)//0x40
      if (ri==p2 or ri==c4) and (li==LP2 or li==LC4) then hh=(hh or 0)+1; if LHH then local g=f-LHH; if g<(mingap or 99999) then mingap=g end if g<40 then quick=(quick or 0)+1 end end; LHH=f end end
    LP2=p2; LC4=c4
    LOWN0=own; LCP=cp
    if (sp:read_u8(0xcdc2)&0x81)==0 then
      local o=(sp:read_u16(0xcdc0)-0xc800)//0x40
      if PO and o~=PO.o then PEND={f=f,from=PO.role,o=o} end
      local role = (o==p2) and "P2" or ((o==c4) and "P1" or "cpu")
      PO={o=o,role=role}
    elseif (sp:read_u8(0xcdc2)&0x81)==1 then PO=nil end
    if PEND and f==PEND.f+6 then local r=(PEND.o==p2) and "P2" or ((PEND.o==c4) and "P1" or "cpu"); local k=PEND.from.."->"..r; TR=TR or {}; TR[k]=(TR[k] or 0)+1; PEND=nil end
    if p2>10 then nop2=(nop2 or 0)+1 end
    if p2==c4 then same12=(same12 or 0)+1 end
    if p2~=lastp2 then p2sw=(p2sw or 0)+1; lastp2=p2 end
    if (sp:read_u8(0xcdc2)&0x81)==0 then local o=(sp:read_u16(0xcdc0)-0xc800)//0x40; if o==p2 then p2ball=(p2ball or 0)+1 elseif o==c4 then p1ball=(p1ball or 0)+1 end end
  end
  if f>=total then for k,v in pairs(TR or {}) do print("pass",k,v) end end
  if f>=total then print("human-human steals",hh,"min gap",mingap,"gaps<40",quick,"teleports",tele,"owner-without-bit6",nob6,"coop strays",strays,"nop2",nop2,"same",same12,"p2switch",p2sw,"p2ball",p2ball,"p1ball",p1ball)
  if f>=total then print("boots",boots,"frames",f,"inmatch",inmatch,"losses",losses,"dribframes",drib,"avgspd",drib>0 and math.floor(spd/drib) or 0,"dslnop",dslnop,"ballv",bn and math.floor(bs/bn),"px/frame",dn and string.format("%.3f",dsum/dn),"after30: loose",stillloose,"same",same,"other",other); manager.machine:exit() end end
end)
