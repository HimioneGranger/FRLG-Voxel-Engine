local M={}
function M.admitted(ctx)local r=ctx.env.mapId;return r=='FR_CELADON_CITY_CONDOMINIUMS_1F'or r=='FR_CELADON_CITY_CONDOMINIUMS_2F'or r=='FR_CELADON_CITY_CONDOMINIUMS_3F'end
function M.owns(ctx,c,x,y)return M.admitted(ctx)and(c.role=='wall'or c.mid==720 or c.mid==721)end
function M.emit(ctx,p)
 local L=ctx.env.opaque;local g=.75;local cap=ctx:capUv();local P=ctx.env.require('mesh/interiors/ProjectedWallpaper')
 local function face(ax,az,bx,bz,nx,nz)P.paper(ctx,p,L,ax,az,bx,bz,g,g,g+ctx.WH,0,nx,0,nz,p.paperSourceX)end
 local function wall(a,z,b,Z)
  face(a,Z,b,Z,0,1);face(b,z,a,z,0,-1);face(a,z,a,Z,-1,0);face(b,Z,b,z,1,0);ctx:hquad(L,a,z,b,Z,g+ctx.WH,cap)
 end
 wall(0,.75,7.75,1);wall(8, .75,15,1);wall(0,5.75,7.75,6);wall(0,15.75,9,16)
 face(7.75,1,7.75,12,-1,0);face(8,12,8,1,1,0);face(7.75,12,8,12,0,1);ctx:hquad(L,7.75,1,8,12,g+ctx.WH,cap)
 -- Continuous outside returns close the source wall and stair overlap cells.
 face(0,19,0,1,1,0);face(-.06,1,-.06,19,-1,0);ctx:hquad(L,-.06,1,0,19,g+ctx.WH,cap)
 face(15,1,15,19,-1,0);face(15.06,19,15.06,1,1,0);ctx:hquad(L,15,1,15.06,19,g+ctx.WH,cap)
 for _,q in ipairs(p.ownedWallCells)do ctx:hquad(L,q[1],q[2],q[1]+1,q[2]+1,g,ctx.env.underRect(641))end
 -- Native windows, paintings and signs retain their standing source rows.
 local function panel(x,y,z)
  for row=0,1 do local c=ctx:at(x,y+row);local r=ctx.env.underRect(c.mid);local a=row==0 and 8 or 0;local b=16;local top=g+ctx.WH*(32-row*16-a)/24;local bottom=g+ctx.WH*(32-row*16-b)/24
   local v=ctx.env.subRect(r,0,a/16,1,b/16);ctx:vquad(L,x,z+.002,x+1,z+.002,bottom,top,v[1],v[3],v[2],v[4],0,0,1)
   local o=ctx.env.overRect(c.mid);if o then local w=ctx.env.subRect(o,0,a/16,1,b/16);ctx:vquad(ctx.env.over,x,z+.003,x+1,z+.003,bottom,top,w[1],w[3],w[2],w[4],0,0,1)end
  end
 end
 for x=0,14 do local c=ctx:at(x,0);if c and(c.mid==760 or c.mid==696 or c.mid==697 or c.mid==747)then panel(x,0,1)end end
 for _,y in ipairs{5,15}do for x=0,y==5 and 6 or 8 do local c=ctx:at(x,y);if c and(c.mid==696 or c.mid==697)then panel(x,y,y+1)end end end
 -- The one-cell projected rail tips extend beyond the owned two-cell flight.
 for x=0,14 do local c=ctx:at(x,3);if c and(c.mid==684 or c.mid==685 or c.mid==786 or c.mid==787)then ctx:hquad(L,x,3,x+1,4,g+.001,ctx.env.underRect(641))end end
 ctx.env.require("mesh/interiors/CondoNativePlants").emit(ctx)
 ctx.stats.condoThinWalls=1
end
return M
