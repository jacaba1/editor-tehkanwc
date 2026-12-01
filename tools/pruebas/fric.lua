local sp=manager.machine.devices[":maincpu"].spaces["program"]
local ss=manager.machine.devices[":sub"].spaces["program"]
local f=0; local sys=manager.machine.ioport.ports[":SYSTEM"]; local coin=sys.fields["Coin 1"]; local st=sys.fields["1 Player Start"]
local w=0; local lf=0; local dsum=0
local function s16(v) if v>=0x8000 then return v-0x10000 end return v end
local before=nil
tp=ss:install_write_tap(0xcd88,0xcd88,"f",function(o,d,m) w=w+1 end)
emu.register_frame_done(function() f=f+1
 if f==300 then coin:set_value(1) elseif f==305 then coin:set_value(0) end
 if f==400 then st:set_value(1) elseif f==405 then st:set_value(0) end
 if sp:read_u8(0xcdc2)>=0x80 and sp:read_u8(0xcda9)<2 and sp:read_u8(0xcfea)>=0x80 then lf=lf+1 end
 if f==6000 then print("loose-low frames",lf,"sub writes to vx",w,"curg",ss:read_u8(0xc301),"gmask",ss:read_u8(0x5709),ss:read_u8(0x570a),ss:read_u8(0x570b),ss:read_u8(0x570c)) manager.machine:exit() end end)
