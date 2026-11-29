-- Exact room admission is checked by WallPlanes before calling this module.
local M={}
function M.admitted(ctx)return ctx.env.mapId=='FR_RECORD_CORNER'or ctx.env.mapId=='FR_TRADE_CENTER'end
function M.owns(ctx,c,x,y)
 if not M.admitted(ctx)or c.role~='wall'then return false end
 local rec=ctx.env.mapId=='FR_RECORD_CORNER';local a,b=rec and 3 or 0,rec and 16 or 11
 return y<=2 or x==a or x==b
end
function M.emit(ctx,p)
 local rec=ctx.env.mapId=='FR_RECORD_CORNER';local a,b=rec and 3 or 0,rec and 16 or 11
 local L=ctx.env.opaque;local g=.75;local cap=ctx:capUv();local ins=ctx.ins
 local P=ctx.env.require('mesh/interiors/ProjectedWallpaper')
 local function wall(ax,az,bx,bz,nx,nz,col)
  P.paper(ctx,p,L,ax,az,bx,bz,g,g,g+ctx.WH,0,nx,0,nz,col)
 end
 for x=a+1,b-1 do
  wall(x,1,x+1,1,0,1,(x==a+1 or x==b-1)and p.paperSourceX or x);wall(x+1,1-ins,x,1-ins,0,-1)
  ctx:hquad(L,x,1-ins,x+1,1,g+ctx.WH,cap)
  ctx:hquad(L,x,1,x+1,3,g,ctx.env.underRect(rec and 836 or 648))
 end
 local far=rec and 9 or 8
 for _,q in ipairs{{a+.5,1,a+1},{b+.5,-1,b}}do
  local x,n,endx=q[1],q[2],q[3];local outer=x-ins*n
  if n==1 then wall(x,far,x,2,n,0);wall(x,2,endx,1,n*.7,.7)
  else wall(x,2,x,far,n,0);wall(endx,1,x,2,n*.7,.7)end
  wall(outer,2,outer,far,-n,0)
  ctx:hquad(L,math.min(x,outer),2,math.max(x,outer),far,g+ctx.WH,cap)
  ctx:fan(L,{{x,2},{endx,1},{endx,1-ins},{outer,2-ins}},g+ctx.WH,cap)
  local floor=ctx.env.underRect(rec and 836 or 648)
  ctx:hquad(L,math.min(x,endx),2,math.max(x,endx),far,g,floor)
  ctx:fan(L,{{x,2},{endx,1},{endx,2}},g,floor)
 end
 ctx.stats.linkRoomThinWalls=1
end
return M
