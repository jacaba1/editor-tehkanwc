local sp=manager.machine.devices[":maincpu"].spaces["program"]
local f=0; local sys=manager.machine.ioport.ports[":SYSTEM"]; local coin=sys.fields["Coin 1"]; local st=sys.fields["1 Player Start"]
local function s16(v) if v>=0x8000 then return v-0x10000 end return v end
local prev=nil; local sum=0; local n=0
emu.register_frame_done(function() f=f+1
 if f==300 then coin:set_value(1) elseif f==305 then coin:set_value(0) end
 if f==400 then st:set_value(1) elseif f==405 then st:set_value(0) end
 local loose=sp:read_u8(0xcdc2)>=0x80 and sp:read_u8(0xcda9)<2 and (sp:read_u8(0xcd80)&0x28)==0 and sp:read_u8(0xcfea)>=0x80
 local vx,vy=s16(sp:read_u16(0xcd87)),s16(sp:read_u16(0xcd8d)); local v=math.sqrt(vx*vx+vy*vy)
 if loose and prev and prev>150 and v>0 and v<=prev*1.2 then sum=sum+math.log(v/prev); n=n+1 end
 prev=loose and v or nil
 if f==12000 then print(string.format("frames=%d speed kept per 30 frames=%.3f",n,math.exp(sum/n*30))) manager.machine:exit() end end)
