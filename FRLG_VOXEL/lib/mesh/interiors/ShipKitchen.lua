local V=...
-- Exact admitted S.S. Anne galley. Native art supplies every material.
local M={}
function M.emit(ctx)
 local e,L=ctx.env,ctx.env.opaque;local g=ctx:at(3,11).hgt
 local function pigment(mid,x,y)local r=e.underRect(mid);return e.subRect(r,(x+.5)/16,(y+.5)/16,(x+.5)/16,(y+.5)/16)end
 local panel=pigment(703,8,8);local dark=pigment(730,1,12);local light=pigment(730,3,12)
 local function box(x0,z0,x1,z1,lo,hi,uv,top)
  ctx:hquad(L,x0,z0,x1,z1,hi,top or uv)
  ctx:vquad(L,x0,z1,x1,z1,lo,hi,uv[1],uv[3],uv[2],uv[4],0,0,1)
  ctx:vquad(L,x1,z0,x0,z0,lo,hi,uv[1],uv[3],uv[2],uv[4],0,0,-1)
  ctx:vquad(L,x0,z0,x0,z1,lo,hi,uv[1],uv[3],uv[2],uv[4],-1,0,0)
  ctx:vquad(L,x1,z1,x1,z0,lo,hi,uv[1],uv[3],uv[2],uv[4],1,0,0)
 end
 -- Gray native work surface is horizontal, not the height of the room wall.
 box(1,10.995,15,13,g,g+.5,dark,panel)
 -- One closed case; its top rim does not overlap the front or side faces.
 ctx:hquad(L,1,11,15,11.065,g+.501,light)
 -- Retain the wallpaper above the low worktop and its side returns.
 ctx:paper(L,15,12.98,1,12.98,g,g+.5,g+ctx.WH,0,0,0,-1)
 ctx:paper(L,1,13,1,11,g,g+.5,g+ctx.WH,0,1,0,0)
 ctx:paper(L,15,11,15,13,g,g+.5,g+ctx.WH,0,-1,0,0)
 V.require("mesh/interiors/props/ShipKitchenFixtures").south(ctx)
end
return M
