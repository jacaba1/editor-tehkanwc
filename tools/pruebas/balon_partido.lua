local sp=manager.machine.devices[":maincpu"].spaces["program"]
local f=0; local sys=manager.machine.ioport.ports[":SYSTEM"]; local coin=sys.fields["Coin 1"]; local st=sys.fields["1 Player Start"]
local sh=manager.machine.memory.shares[":palette"]; local last=-1
emu.register_frame_done(function() f=f+1
 if f==300 then coin:set_value(1) elseif f==305 then coin:set_value(0) end
 if f==400 then st:set_value(1) elseif f==405 then st:set_value(0) end
 local inm=sp:read_u8(0xcfea)>=0x80
 if inm then sp:write_u8(0xc100,5); sp:write_u8(0xc101,0) end
 if f%600==0 then local s="" for a=0x2c2,0x2cf do s=s..string.format("%02x",sh:read_u8(a)) end print(f,"inmatch",inm,"curr",sp:read_u8(0xcdfd),"kcnt",sp:read_u8(0xcdff),"ball",s) end
 if f>=14000 then manager.machine:exit() end end)
