local M={}
function M.owns(ctx,c,x,y)
 return ctx.env.mapId=='FR_FUCHSIA_CITY_SAFARI_ZONE_OFFICE'and c.role=='wall'and(y==6 or y==7)and(x<3 or x>=6)
end
function M.emit(ctx,p)
 if ctx.env.mapId=='FR_FUCHSIA_CITY_SAFARI_ZONE_ENTRANCE'then
  ctx.env.require('mesh/interiors/SafariNativePlants').emit(ctx)
  for _,x in ipairs{0,1,7,8}do ctx:hquad(ctx.env.opaque,x,2,x+1,3,.75,ctx.env.underRect(674))end
  return
 end
 if ctx.env.mapId~='FR_FUCHSIA_CITY_SAFARI_ZONE_OFFICE'then return end
 local L=ctx.env.opaque;local g=.75;local P=ctx.env.require('mesh/interiors/ProjectedWallpaper');local cap=ctx:capUv()
 local function face(ax,az,bx,bz,nx,nz)P.paper(ctx,p,L,ax,az,bx,bz,g,g,g+ctx.WH,0,nx,0,nz,7)end
 for _,r in ipairs{{0,3},{6,20}}do
  for x=r[1],r[2]-1 do
   face(x,7.25,x+1,7.25,0,1);face(x+1,7,x,7,0,-1)
   ctx:hquad(L,x,7,x+1,7.25,g+ctx.WH,cap)
   ctx:hquad(L,x,6,x+1,8,g,ctx.env.underRect(656))
  end
  face(r[1],7,r[1],7.25,-1,0);face(r[2],7.25,r[2],7,1,0)
 end
 -- The partition owns two projected rows, including boundary cells. Close
 -- their side-wall spans explicitly instead of leaving the old blocks there.
 for _,x in ipairs{0,20}do
  local n=x==0 and 1 or -1;local outer=x-.06*n
  face(x,8,x,6,n,0);face(outer,6,outer,8,-n,0)
  ctx:hquad(L,math.min(x,outer),6,math.max(x,outer),8,g+ctx.WH,cap)
 end
 ctx.stats.safariOfficePartition=1
end
return M
