local sp=manager.machine.devices[":maincpu"].spaces["program"]
local f=0
local sys=manager.machine.ioport.ports[":SYSTEM"]; local coin=sys.fields["Coin 1"]; local st=sys.fields["1 Player Start"]
local last=""; local snapat={}
local total=tonumber(os.getenv("TOTAL") or "90000")
emu.register_frame_done(function() f=f+1
 if f==300 then coin:set_value(1) elseif f==305 then coin:set_value(0) end
 if f==400 then st:set_value(1) elseif f==405 then st:set_value(0) end
 if f>400 and sp:read_u8(0xcfea)>=0x80 then sp:write_u8(0xc100,5); sp:write_u8(0xc101,0) end
 local s=string.format("k=%d team=%d capb=%d c000=%02x ea=%02x d07f=%02x w=%s r=%d",sp:read_u8(0xcdff),sp:read_u8(0xcfec),sp:read_u8(0xcfed),sp:read_u8(0xc000),sp:read_u8(0xcfea),sp:read_u8(0xd07f),sp:read_u8(0xcdfa),sp:read_u8(0xcdfd))
 if s~=last then print(f,s); last=s; snapat[f+60]=true; snapat[f+5]=true end
 if snapat[f] then local _=0 end
 if f>=total then manager.machine:exit() end end)
