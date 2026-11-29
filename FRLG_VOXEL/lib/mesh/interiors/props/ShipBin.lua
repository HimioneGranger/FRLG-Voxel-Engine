-- S.S. Anne's two evidenced round bin families; native rim/body split.
local V=...
local M={}
function M.emit(ctx,ts,heights)
 if not ctx.mapId:match('^FR_SSANNE_')or not V.require('data/InteriorWallProfile').forEnv(ctx.env)then return false end
 local L=ctx:buffer('opaque');local vertex=ctx:newVfn()
 for _,b in ipairs(ts.bins or{})do
  local c,s=b.cell,b.spec;local r=ctx.env.underRect(c.mid)
  local radius=(s.c1-s.c0)/32;local cx=c.x+(s.c0+s.c1)/32;local cz=c.y+s.foot/16-radius
  local g=c.hgt;local h=heights[s.kind];local top=g+h;local count=16
  local function uv(x,y)return r[1]+(r[3]-r[1])*x/16,r[2]+(r[4]-r[2])*y/16 end
  local function face(points,coords,n)
   local a,b,c=points[1],points[2],points[3];local ux,uy,uz=b[1]-a[1],b[2]-a[2],b[3]-a[3];local vx,vy,vz=c[1]-a[1],c[2]-a[2],c[3]-a[3]
   local order=(uy*vz-uz*vy)*n[1]+(uz*vx-ux*vz)*n[2]+(ux*vy-uy*vx)*n[3]<0 and{1,4,3,1,3,2}or{1,2,3,1,3,4}
   for _,i in ipairs(order)do local p=points[i];local u,v=uv(coords[i][1],coords[i][2]);L[#L+1]=vertex(p[1],p[2],p[3],u,v,n[1],n[2],n[3])end
  end
  local function p(a,rad,y)return{cx+math.cos(a)*rad,y,cz+math.sin(a)*rad}end
  for i=0,count-1 do
   local a,z=i*2*math.pi/count,(i+1)*2*math.pi/count;local mid=(a+z)/2
   local pts={p(a,radius,top),p(z,radius,top),p(z,radius*.82,g),p(a,radius*.82,g)}
   face(pts,{{4,9},{12,9},{12,14},{4,14}},{math.cos(mid),0,math.sin(mid)})
   local inner=c.mid==649 and radius*.70 or 0
   face({p(a,radius,top),p(z,radius,top),p(z,inner,top),p(a,inner,top)},{{8+math.cos(a)*6,4+math.sin(a)*3},{8+math.cos(z)*6,4+math.sin(z)*3},{8+math.cos(z)*inner/radius*6,4+math.sin(z)*inner/radius*3},{8+math.cos(a)*inner/radius*6,4+math.sin(a)*inner/radius*3}},{0,1,0})
   if inner>0 then
    face({p(a,inner,top),p(z,inner,top),p(z,inner,top-.18),p(a,inner,top-.18)},{{8,4},{8,4},{8,4},{8,4}},{-math.cos(mid),0,-math.sin(mid)})
    face({p(a,inner,top-.18),p(z,inner,top-.18),p(z,0,top-.18),p(a,0,top-.18)},{{8,4},{8,4},{8,4},{8,4}},{0,1,0})
   end
  end
 end
 return true
end
return M
