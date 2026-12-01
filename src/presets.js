const W=[15,15,15], N=[0,0,0];
const T=(name,label,shirt,shorts,socks)=>({name,label,shirt:shirt==null?null:(shirt.s?{a:shirt.s[0],b:shirt.s[1]}:{a:shirt,b:null}),shorts,socks,skin:null,hair:null});
const S=(a,b)=>({s:[a,b]});
const PRESETS={
 selecciones:{p1:T('ESP',2,[15,0,0],[1,2,11],N),p2:T('ITA',1,[2,6,15],W,[2,6,15]),opp:[
  T('SCO',1,null,null,null),T('ENG',0,null,[1,2,9],W),T('BRA',6,null,null,null),T('FRA',1,null,null,[15,0,0]),
  T('NED',3,[15,7,0],W,[15,7,0]),T('ARG',5,null,null,W),T('FRG',0,null,null,null)]},
 liga:{p1:T('RMA',0,W,W,W),p2:T('BAR',1,S([13,0,2],[2,3,14]),[2,3,13],[2,3,13]),opp:[
  T('GET',1,[2,4,15],[2,4,15],[2,4,15]),T('CEL',5,[7,12,15],W,[7,12,15]),T('VIL',6,[15,14,0],[15,14,0],[1,2,12]),
  T('BET',4,S([0,11,3],W),W,N),T('RSO',1,S([1,3,14],W),W,[1,3,14]),T('ATM',2,S([15,0,0],W),[1,2,12],[1,2,12]),
  T('BAR',1,S([13,0,2],[2,3,14]),[2,3,13],[2,3,13])]},
 clubes:{p1:T('BAR',2,[10,0,4],[1,2,12],[1,2,12]),p2:T('RMA',0,W,W,W),opp:[
  T('CEL',4,[0,10,3],W,W),T('JUV',0,W,N,W),T('BOC',1,[1,2,9],[1,2,9],[15,13,0]),T('BVB',6,[15,13,0],N,[15,13,0]),
  T('INT',1,[1,3,13],N,N),T('LIV',2,[15,0,0],[15,0,0],[15,0,0]),T('RMA',0,W,W,W)]}};
