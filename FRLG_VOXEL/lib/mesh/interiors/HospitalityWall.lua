-- Exact native hotel/restaurant shell; projected cap rows are not wall depth.
local M={}
function M.admitted(ctx)local id=ctx.env.mapId;return id=='FR_CELADON_CITY_HOTEL'or id=='FR_CELADON_CITY_RESTAURANT'end
function M.owns(ctx,c,x,y)return M.admitted(ctx)and(c.role=='wall'or(ctx.env.mapId=='FR_CELADON_CITY_HOTEL'and x<2 and y>=1 and y<=3))end
function M.emit(ctx,p)
 local hotel=ctx.env.mapId=='FR_CELADON_CITY_HOTEL';local W=hotel and 17 or 15
 local L=ctx.env.opaque;local g=.75;local H=g+ctx.WH;local cap=ctx:capUv();local P=ctx.env.require('mesh/interiors/ProjectedWallpaper')
 local function face(a,z,b,Z,nx,nz,col)P.paper(ctx,p,L,a,z,b,Z,g,g,H,0,nx,0,nz,col)end
 -- One rear plane, each unobstructed native window/sign column preserved.
 for x=0,W-1 do
  local col=x
  if hotel and(x==0 or x==1 or x==9)then col=3 end
  -- Native column zero contains the projected west map border, not wallpaper.
  if not hotel and(x==0 or x>=10)then col=6 end
  face(x,2,x+1,2,0,1,col)
 end
 face(W,1.94,0,1.94,0,-1);ctx:hquad(L,0,1.94,W,2,H,cap)
 for _,x in ipairs{0,W}do
  local nx=x==0 and 1 or -1;face(x,2,x,10,nx,0)
  face(x-nx*.06,10,x-nx*.06,1.94,-nx,0);ctx:hquad(L,math.min(x,x-nx*.06),1.94,math.max(x,x-nx*.06),10,H,cap)
 end
 if hotel then
  -- Decorative native west staircase: eight narrow treads and separate balusters.
  -- Source projection describes the rail slope, not a vertical wallpaper stripe.
  local function pigment(mid,x,y)return ctx.env.subRect(ctx.env.underRect(mid),(x+.5)/16,(y+.5)/16,(x+.5)/16,(y+.5)/16)end
  local tread=pigment(664,4,11);local pale=pigment(656,4,4);local edge=pigment(656,5,3)
  local function box(x,z,X,Z,lo,hi,uv)
   ctx:hquad(L,x,z,X,Z,hi,uv)
   ctx:vquad(L,x,Z,X,Z,lo,hi,uv[1],uv[3],uv[2],uv[4],0,0,1)
   ctx:vquad(L,X,z,x,z,lo,hi,uv[1],uv[3],uv[2],uv[4],0,0,-1)
   ctx:vquad(L,x,z,x,Z,lo,hi,uv[1],uv[3],uv[2],uv[4],-1,0,0)
   ctx:vquad(L,X,Z,X,z,lo,hi,uv[1],uv[3],uv[2],uv[4],1,0,0)
  end
  for i=0,7 do
   local x=i/4;local h=g+1.2*(1-i/8)
   box(x,2,x+.25,2.9,g,h,tread)
   box(x+.225,2,x+.25,2.9,h,h+.018,edge)
   box(x+.025,2.88,x+.065,2.94,h,h+.5,pale)
   box(x,2.87,x+.25,2.95,h+.5,h+.55,pale)
  end
  for x=0,1 do ctx:hquad(L,x,2,x+1,4,g,ctx.env.underRect(670))end
  -- Central divider's native face ends at row96; its cap stays narrow.
  face(9.25,2,9.25,6,-1,0);face(9.75,6,9.75,2,1,0);face(9.25,6,9.75,6,0,1)
  ctx:hquad(L,9.25,2,9.75,6,H,cap)
 end
 for _,q in ipairs(p.ownedWallCells)do
  if q[2]>=2 then ctx:hquad(L,q[1],q[2],q[1]+1,q[2]+1,g,ctx.env.underRect(hotel and 670 or 724))end
 end
 ctx.stats.hospitalityThinWalls=1
end
return M
