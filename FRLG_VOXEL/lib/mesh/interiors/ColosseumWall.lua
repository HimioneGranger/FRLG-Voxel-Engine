local V=...
local M={}
function M.admitted(ctx)
 return ctx.env.mapId=='FR_BATTLE_COLOSSEUM_2P'or ctx.env.mapId=='FR_BATTLE_COLOSSEUM_4P'
end
function M.owns(ctx,c,x,y)return M.admitted(ctx)and(x==0 or x==13)and y>=2 and c.role=='wall'end
function M.emit(ctx)
 if not M.admitted(ctx)then return end
 local e=ctx.env;local cap=ctx:capUv();local g=.75;local ins=ctx.ins
 for _,q in ipairs{{ins,0,1},{14-ins,14,-1}}do
  local x,outer,n=q[1],q[2],q[3];local L=e.opaque
  if n==1 then ctx:paper(L,x,7,x,2,g,g,g+ctx.WH,0,n,0,0);ctx:paper(L,outer,2,outer,7,g,g,g+ctx.WH,0,-n,0,0)
  else ctx:paper(L,x,2,x,7,g,g,g+ctx.WH,0,n,0,0);ctx:paper(L,outer,7,outer,2,g,g,g+ctx.WH,0,-n,0,0)end
  ctx:hquad(L,math.min(x,outer),2,math.max(x,outer),7,g+ctx.WH,cap)
  local floor=e.underRect(ctx.floorMid)
  if n==1 then ctx:hquad(e.opaque,ins,2,1,7,g,floor)else ctx:hquad(e.opaque,13,2,14-ins,7,g,floor)end
 end
 ctx.stats.colosseumThinSides=2
end
return M
