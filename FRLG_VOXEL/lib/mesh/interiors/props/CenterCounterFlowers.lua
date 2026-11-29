-- Center counter arrangements: native bloom pixels; inferred shallow depth and tapered pot.
local M={}
function M.emit(ctx,s)
 local list=s.under;local f=ctx:newVfn();local cx=s.x0+.5;local cz=3.08;local g=s.g+s.h
 local function uv(x,y)local c=ctx:at(s.x0,2+math.floor(y/16));local r=ctx.env.underRect(c.mid);return r[1]+(r[3]-r[1])*(x+.5)/16,r[2]+(r[4]-r[2])*(y%16+.5)/16 end
 local function tri(a,b,c,n,px,py)local u,v=uv(px,py);for _,q in ipairs{a,b,c}do list[#list+1]=f(q[1],q[2],q[3],u,v,n[1],n[2],n[3])end end
 local function quad(a,b,c,d,n,x,y)tri(a,b,c,n,x,y);tri(a,c,d,n,x,y)end
 -- Exact native bouquet silhouette and petal pattern. Depth is a shallow inferred
 -- return, not three independently invented spherical flower heads.
 local spans={{6,5,10},{7,4,11},{8,3,12},{9,2,11},{10,2,12},{11,3,12},{12,3,11},{13,2,12},{14,5,9}}
 local occupied={}
 for _,r in ipairs(spans)do for x=r[2],r[3]do occupied[r[1]*16+x]=true end end
 local step=.05
 for _,r in ipairs(spans)do local y=r[1]
  for x=r[2],r[3]do
   local x0=cx+(x-7.5)*step;local x1=x0+step
   local y0=g+.23+(14-y)*step;local y1=y0+step
   local z0=cz-.065;local z1=cz+.065
   quad({x0,y0,z1},{x1,y0,z1},{x1,y1,z1},{x0,y1,z1},{0,0,1},x,y)
   quad({x1,y0,z0},{x0,y0,z0},{x0,y1,z0},{x1,y1,z0},{0,0,-1},x,y)
   if not occupied[y*16+x-1]then quad({x0,y0,z0},{x0,y0,z1},{x0,y1,z1},{x0,y1,z0},{-1,0,0},x,y)end
   if not occupied[y*16+x+1]then quad({x1,y0,z1},{x1,y0,z0},{x1,y1,z0},{x1,y1,z1},{1,0,0},x,y)end
   if not occupied[(y-1)*16+x]then quad({x0,y1,z1},{x1,y1,z1},{x1,y1,z0},{x0,y1,z0},{0,1,0},x,y)end
   if not occupied[(y+1)*16+x]then quad({x0,y0,z0},{x1,y0,z0},{x1,y0,z1},{x0,y0,z1},{0,-1,0},x,y)end
  end
 end
 for i=0,11 do
  local a,b=i*math.pi/6,(i+1)*math.pi/6;local ax,az=math.cos(a),math.sin(a);local bx,bz=math.cos(b),math.sin(b);local nx,nz=math.cos((a+b)/2),math.sin((a+b)/2)
  quad({cx+.20*ax,g,cz+.20*az},{cx+.27*ax,g+.23,cz+.27*az},{cx+.27*bx,g+.23,cz+.27*bz},{cx+.20*bx,g,cz+.20*bz},{nx,0,nz},9,17)
  tri({cx,g,cz},{cx+.20*bx,g,cz+.20*bz},{cx+.20*ax,g,cz+.20*az},{0,-1,0},5,19)
  tri({cx,g+.23,cz},{cx+.22*ax,g+.23,cz+.22*az},{cx+.22*bx,g+.23,cz+.22*bz},{0,1,0},8,15)
  quad({cx+.22*ax,g+.23,cz+.22*az},{cx+.27*ax,g+.23,cz+.27*az},{cx+.27*bx,g+.23,cz+.27*bz},{cx+.22*bx,g+.23,cz+.22*bz},{0,1,0},4,14)
 end
end
return M
