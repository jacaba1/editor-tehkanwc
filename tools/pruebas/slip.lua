local sp=manager.machine.devices[":maincpu"].spaces["program"]
local f=0; local sys=manager.machine.ioport.ports[":SYSTEM"]; local coin=sys.fields["Coin 1"]; local st=sys.fields["1 Player Start"]
local ev={}; local n=0
local ss0=manager.machine.devices[":sub"].spaces["program"]
cooltap=ss0:install_write_tap(0xcdfb,0xcdfb,"c",function(o,d,m) if d==40 then n=n+1; local ix=sp:read_u16(0xcdc0); ev[#ev+1]={f=f,ix=ix}; watch=f end end)
local watch=-1000
local mcpu=manager.machine.devices[":maincpu"]
sttap=sp:install_write_tap(0xc800,0xcdbf,"s",function(o,d,m) if f<=watch+3 and (o-0xc800)%0x40==0x18 then print(string.format("  f=%d w %04x=%02x pc=%04x",f,o,d,mcpu.state["PC"].value)) end end)
sttap2=ss0:install_write_tap(0xc800,0xcdbf,"s2",function(o,d,m) if f<=watch+1 then print(string.format("  f=%d SUB w %04x=%02x",f,o,d)) end end)
local ss=manager.machine.devices[":sub"].spaces["program"]; local mx=0
emu.register_frame_done(function() f=f+1
 local v=ss:read_u8(0xc302); if v>mx then mx=v end
 if f%500==0 then print(f,"curw",sp:read_u8(0xcdfa),"slipc max",mx,"param slipt",ss:read_u8(0x5708),"curg",ss:read_u8(0xc301),"cdc2",sp:read_u8(0xcdc2)) end
 if f==300 then coin:set_value(1) elseif f==305 then coin:set_value(0) end
 if f==400 then st:set_value(1) elseif f==405 then st:set_value(0) end
 for _,e in ipairs(ev) do if f==e.f+1 or f==e.f+5 or f==e.f+10 or f==e.f+40 then
   print(string.format("slip@%d +%d ix=%04x state=%02x s19=%02x obj0=%02x ball=%02x", e.f, f-e.f, e.ix, sp:read_u8(e.ix+0x18), sp:read_u8(e.ix+0x19), sp:read_u8(e.ix), sp:read_u8(0xcdc2))) end end
 if f==7000 then print("slips",n) manager.machine:exit() end end)
