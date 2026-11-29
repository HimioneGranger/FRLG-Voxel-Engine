-- Brock platform: native top and rim, projection offset preserved.
local T={id="PewterMound",version="draft1",walkable=true,maxWalkH=.30,walls=false,heightAt=false,supersedes={},budget=6000,stretchedAllowed=0,windingExempt=0}
local mids={{684,685,686},{692,693,694}}
local rows={{80,96,112},{81,94,114},{82,92,116},{83,91,117},{84,90,118},{85,89,119},{86,89,119},{87,89,119},{88,88,120},{89,88,120},{90,88,120},{91,88,120},{92,88,120},{93,88,120},{94,88,120},{95,88,120},{96,88,119},{97,89,119},{98,89,119},{99,89,119},{100,90,118},{101,91,117},{102,92,115},{103,96,113}}
function T.applies(ctx,idx)return ctx.mapId=="FR_PEWTER_CITY_GYM" end
function T.match(ctx,idx)
 local out={};for y=5,6 do for x=5,7 do local c=ctx:at(x,y);if not c or c.mid~=mids[y-4][x-4] or c.typeOwner or c.claimOwner then return{}end;out[#out+1]=c end end;return out
end
function T.classify(ctx,cells,ts)for _,c in ipairs(cells)do ctx:claim(c.x,c.y,677,.25)end end
function T.props(ctx,ts)
 local list=ctx:buffer("opaque");local f=ctx:newVfn();local ground=ctx:at(6,5).hgt
 local occupied={};for _,r in ipairs(rows)do for x=r[2],r[3]-1 do occupied[r[1]*256+x]=true end end
 local edges={}
 for _,r in ipairs(rows)do local y=r[1];for x=r[2],r[3]-1 do
  if not occupied[(y-1)*256+x]then edges[#edges+1]={x,y,x+1,y}end
  if not occupied[(y+1)*256+x]then edges[#edges+1]={x,y+1,x+1,y+1}end
  if not occupied[y*256+x-1]then edges[#edges+1]={x,y,x,y+1}end
  if not occupied[y*256+x+1]then edges[#edges+1]={x+1,y,x+1,y+1}end
 end end
 local function height(x,y)
  local distance=100
  for _,e in ipairs(edges)do
   local dx,dy=e[3]-e[1],e[4]-e[2];local t=math.max(0,math.min(1,((x-e[1])*dx+(y-e[2])*dy)/(dx*dx+dy*dy)))
   local qx,qy=x-e[1]-t*dx,y-e[2]-t*dy;distance=math.min(distance,math.sqrt(qx*qx+qy*qy))
  end
  return math.max(0,math.min(.20,distance*.045,(104-y)*.055))
 end
 local function vertex(x,y)local h=height(x,y);return{x/16,ground+h+.002,y/16+h}end
 local function tri(a,b,c,u,v)
  local ux,uy,uz=b[1]-a[1],b[2]-a[2],b[3]-a[3];local vx,vy,vz=c[1]-a[1],c[2]-a[2],c[3]-a[3]
  local nx,ny,nz=uy*vz-uz*vy,uz*vx-ux*vz,ux*vy-uy*vx;local n=math.sqrt(nx*nx+ny*ny+nz*nz)
  for _,q in ipairs{a,b,c}do list[#list+1]=f(q[1],q[2],q[3],u,v,nx/n,ny/n,nz/n)end
 end
 for _,row in ipairs(rows)do local y=row[1];for x=row[2],row[3]-1 do
  local c=ctx:at(math.floor(x/16),math.floor(y/16));local r=ctx.env.underRect(c.mid)
  local u=r[1]+(r[3]-r[1])*(x%16+.5)/16;local v=r[2]+(r[4]-r[2])*(y%16+.5)/16
  local a,b,c,d=vertex(x,y),vertex(x+1,y),vertex(x+1,y+1),vertex(x,y+1)
  tri(a,c,b,u,v);tri(a,d,c,u,v)
 end end
end
return T
