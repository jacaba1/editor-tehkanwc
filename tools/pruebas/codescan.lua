local sp=manager.machine.devices[":maincpu"].spaces["program"]
local f=0; local sys=manager.machine.ioport.ports[":SYSTEM"]; local coin=sys.fields["Coin 1"]; local st=sys.fields["1 Player Start"]
local mode=os.getenv("MODE"); local used={}
emu.register_frame_done(function() f=f+1
 if mode~="attract" then
  if f==300 then coin:set_value(1) elseif f==305 then coin:set_value(0) end
  if f==400 then st:set_value(1) elseif f==405 then st:set_value(0) end
  if mode=="win" and f>400 and sp:read_u8(0xcfea)>=0x80 then sp:write_u8(0xc100,5); sp:write_u8(0xc101,0) end
  if mode=="lose" and f>400 and sp:read_u8(0xcfea)>=0x80 then sp:write_u8(0xc100,0); sp:write_u8(0xc101,5) end
 end
 if f%10==0 then
  for t=0,1023 do local a=sp:read_u8(0xd400+t); local p=a&15
   if p<9 or p>13 then local c=sp:read_u8(0xd000+t)+((a&0x10)<<4); if c>=0x100 then used[c]=(used[c] or 0)+1 end end end end
 if f>=tonumber(os.getenv("NF")) then local o=io.open(os.getenv("OUTD").."/codes_"..mode..".txt","w")
   for c,n in pairs(used) do o:write(string.format("%x %d\n",c,n)) end o:close(); manager.machine:exit() end end)
