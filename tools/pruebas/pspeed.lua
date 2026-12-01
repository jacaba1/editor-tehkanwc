local sp=manager.machine.devices[":maincpu"].spaces["program"]
local f=0; local sys=manager.machine.ioport.ports[":SYSTEM"]; local coin=sys.fields["Coin 1"]; local st=sys.fields["1 Player Start"]
local function s16(v) if v>=0x8000 then return v-0x10000 end return v end
local sum,n=0,0; local hist={}
emu.register_frame_done(function() f=f+1
 if f==300 then coin:set_value(1) elseif f==305 then coin:set_value(0) end
 if f==400 then st:set_value(1) elseif f==405 then st:set_value(0) end
 if f>1000 and sp:read_u8(0xcfea)>=0x80 then for a=0xc800,0xcd40,0x40 do
   local vx,vy=s16(sp:read_u16(a+7)),s16(sp:read_u16(a+0xd)); local v=math.sqrt(vx*vx+vy*vy)
   if v>50 and v<2000 then sum=sum+v; n=n+1; local k=math.floor(v/32)*32; hist[k]=(hist[k] or 0)+1 end end end
 if f==8000 then local best,bk=0,0 for k,c in pairs(hist) do if c>best then best=c;bk=k end end
   print(string.format("mean moving speed %.1f mode %d",sum/n,bk)) manager.machine:exit() end end)
