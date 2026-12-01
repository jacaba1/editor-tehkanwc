local sp=manager.machine.devices[":maincpu"].spaces["program"]
local f=0; local sys=manager.machine.ioport.ports[":SYSTEM"]; local coin=sys.fields["Coin 1"]; local st=sys.fields["1 Player Start"]
local last=0
emu.register_frame_done(function() f=f+1
 if f==300 then coin:set_value(1) elseif f==305 then coin:set_value(0) end
 if f==400 then st:set_value(1) elseif f==405 then st:set_value(0) end
 if f>400 and sp:read_u8(0xcfea)>=0x80 then sp:write_u8(0xc100,5); sp:write_u8(0xc101,0); last=f end
 if last>0 and f>last+60 and f%60==0 and f<last+1500 then manager.machine.video:snapshot() end
 if last>0 and f==last+400 then local o=io.open(os.getenv("OUTD").."/vic_vram.bin","wb") for a=0xd000,0xebff do o:write(string.char(sp:read_u8(a))) end o:close()
   local sh=manager.machine.memory.shares[":palette"]; local p=io.open(os.getenv("OUTD").."/vic_pal.bin","wb") for a=0,0x5ff do p:write(string.char(sh:read_u8(a))) end p:close() end
 if f>=12000 then manager.machine:exit() end end)
