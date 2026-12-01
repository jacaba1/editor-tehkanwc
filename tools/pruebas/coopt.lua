local f=0
local total=tonumber(os.getenv("TOTAL") or "6000")
local mode=os.getenv("MODE") or "2"
local sys=manager.machine.ioport.ports[":SYSTEM"]
local coin=sys.fields["Coin 1"]; local st1=sys.fields["1 Player Start"]; local st2=sys.fields["2 Players Start"]
local sp=manager.machine.devices[":maincpu"].spaces["program"]
DX=0;DY=0;BTN=false;DX2=0;DY2=0;BTN2=false
TX=sp:install_read_tap(0xf800,0xf813,"inp",function(o,d,m)
  if o==0xf800 then return (0x80+DX)&0xff elseif o==0xf801 then return (0x80+DY)&0xff
  elseif o==0xf803 then if BTN then return d & 0xdf else return d|0x20 end
  elseif o==0xf810 then return (0x80+DX2)&0xff elseif o==0xf811 then return (0x80+DY2)&0xff
  elseif o==0xf813 then if BTN2 then return d & 0xdf else return d|0x20 end end
  return d end)
local function s16(v) if v>=0x8000 then return v-0x10000 end return v end
local function hx(v,n) return string.format("%0"..(n or 2).."x",v) end
local function idx(p) if p>=0xc800 and p<0xcd80 then return (p-0xc800)//0x40 end return -1 end
local acc={}
emu.register_frame_done(function()
  f=f+1
  if f==300 or f==320 or f==340 then coin:set_value(1) elseif f==305 or f==325 or f==345 then coin:set_value(0) end
  if f==400 then if mode=="2" then st2:set_value(1) else st1:set_value(1) end elseif f==405 then st1:set_value(0); st2:set_value(0) end
  local ph=(f//200)%4
  -- phase 0: P2 pushes +x ; 1: P2 pushes +y ; 2: P1 pushes +x ; 3: P1 pushes +y
  DX,DY,DX2,DY2=0,0,0,0
  if ph==0 then DX2=30 elseif ph==1 then DY2=30 elseif ph==2 then DX=30 else DY=30 end
  local inm=sp:read_u8(0xcfea)>=0x80
  if inm then
    local p1=sp:read_u16(0xcdc4); local p2i=sp:read_u8(0xcff9)
    local function vel(p) return s16(sp:read_u16(p+7)), s16(sp:read_u16(p+13)) end
    local k=ph
    acc[k]=acc[k] or {n=0,p1x=0,p1y=0,p2x=0,p2y=0}
    local a=acc[k]; a.n=a.n+1
    local vx,vy=vel(p1); a.p1x=a.p1x+vx; a.p1y=a.p1y+vy
    if p2i<11 then local vx2,vy2=vel(0xc800+p2i*0x40); a.p2x=a.p2x+vx2; a.p2y=a.p2y+vy2 end
  end
  if f%150==0 then
    local h0,h1,b4="","",""
    for i=0,21 do local fl=sp:read_u8(0xc800+i*0x40) if fl&4~=0 then if i<11 then h0=h0..i.."," else h1=h1..(i-11).."," end end if fl&0x10~=0 then b4=b4..i.."," end end
    print(f,"inm",inm and 1 or 0,"coopf",hx(sp:read_u8(0xcfef)),"P2I",hx(sp:read_u8(0xcff9)),"P1I",hx(sp:read_u8(0xcffa)),"LOWN",hx(sp:read_u8(0xcffb)),"cdc4",idx(sp:read_u16(0xcdc4)),"cdc6",idx(sp:read_u16(0xcdc6)),"own",hx(sp:read_u8(0xcdc2)),"cdc0",idx(sp:read_u16(0xcdc0)),"h0",h0,"h1",h1,"b4",b4,"c06c",hx(sp:read_u32(0xc06c),8),"c068",hx(sp:read_u32(0xc068),8))
  end
  if f>=total then
    for k=0,3 do local a=acc[k] if a then print("phase",k,"n",a.n,"P1 v",a.p1x//a.n,a.p1y//a.n,"P2 v",a.p2x//a.n,a.p2y//a.n) end end
    manager.machine:exit() end
end)
