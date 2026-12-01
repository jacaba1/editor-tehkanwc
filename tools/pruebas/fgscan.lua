local sp=manager.machine.devices[":maincpu"].spaces["program"]
local f=0; local sys=manager.machine.ioport.ports[":SYSTEM"]; local coin=sys.fields["Coin 1"]; local st=sys.fields["1 Player Start"]
local mode=os.getenv("MODE"); local last=0; local prev=-1
local o=io.open(os.getenv("OUTD").."/fgscan_"..mode..".txt","w")
emu.register_frame_done(function() f=f+1
 if mode~="attract" then
  if f==300 then coin:set_value(1) elseif f==305 then coin:set_value(0) end
  if f==400 then st:set_value(1) elseif f==405 then st:set_value(0) end
  if mode=="win" and f>400 and sp:read_u8(0xcfea)>=0x80 then sp:write_u8(0xc100,5); sp:write_u8(0xc101,0) end
  if mode=="lose" and f>400 and sp:read_u8(0xcfea)>=0x80 then sp:write_u8(0xc100,0); sp:write_u8(0xc101,5) end
 end
 if f%20==0 then local n=0; local s=""
  for t=0,1023 do local a=sp:read_u8(0xd400+t)&15; if a>=9 and a<=13 and a~=0 then
     local c=sp:read_u8(0xd000+t); if c~=0x20 then n=n+1; if n<4 then s=s..string.format(" %d:%d,%d:%02x",a,t//32,t%32,c) end end end end
  if n~=prev then o:write(f.." "..n..s.."\n"); o:flush(); prev=n end end
 if f>=tonumber(os.getenv("NF")) then o:close(); manager.machine:exit() end end)
