-- Route11 upstairs: paired horizontal viewing barrels, yoke, pedestal and foot.
-- Caps occupy native rows0..6, front collars6..8; those rows are not height.
-- Hidden barrel length and rear lens closure are explicit reconstruction.
local M={}
function M.classify(ctx)
 if (ctx.mapId~='FR_ROUTE_11_EAST_ENTRANCE_2F' and ctx.mapId~='FR_ROUTE_16_NORTH_ENTRANCE_2F' and ctx.mapId~='FR_ROUTE_18_EAST_ENTRANCE_2F' and ctx.mapId~='FR_ROUTE_15_WEST_ENTRANCE_2F' and ctx.mapId~='FR_ROUTE_12_NORTH_ENTRANCE_2F') or not ctx.env.require('data/InteriorWallProfile').forEnv(ctx.env)then return end
 for _,q in ipairs{{4,713},{8,712}}do local c=ctx:at(q[1],2)
  if not c or c.mid~=q[2]then return end
 end
 for _,x in ipairs{4,8}do local c=ctx:at(x,2);ctx:set(c,'groundMid',641);ctx:set(c,'suppressDecal',true)end
 return true
end
function M.emit(ctx)
 local L=ctx:buffer('opaque');local f=ctx:newVfn()
 local function uv(px,py)
  local mid=py<16 and 705 or 713;local r=ctx.env.underRect(mid)
  return r[1]+(r[3]-r[1])*(px+.5)/16,r[2]+(r[4]-r[2])*(py%16+.5)/16
 end
 local pigments={pale={3,2},edge={1,3},dark={6,7},grey={3,5},post={7,18},base={5,21}}
 local function quad(p,n,col)
  local c=pigments[col];local u,v=uv(c[1],c[2]);local a,b,d=p[1],p[2],p[3]
  local ax,ay,az=b[1]-a[1],b[2]-a[2],b[3]-a[3];local bx,by,bz=d[1]-a[1],d[2]-a[2],d[3]-a[3]
  if (ay*bz-az*by)*n[1]+(az*bx-ax*bz)*n[2]+(ax*by-ay*bx)*n[3]<0 then p={p[1],p[4],p[3],p[2]}end
  for _,k in ipairs{1,2,3,1,3,4}do local q=p[k];L[#L+1]=f(q[1],q[2],q[3],u,v,n[1],n[2],n[3])end
 end
 local function box(x0,x1,z0,z1,y0,y1,col,top)
  quad({{x0,y0,z0},{x1,y0,z0},{x1,y1,z0},{x0,y1,z0}},{0,0,-1},col)
  quad({{x0,y0,z1},{x1,y0,z1},{x1,y1,z1},{x0,y1,z1}},{0,0,1},col)
  quad({{x0,y0,z0},{x0,y0,z1},{x0,y1,z1},{x0,y1,z0}},{-1,0,0},col)
  quad({{x1,y0,z0},{x1,y0,z1},{x1,y1,z1},{x1,y1,z0}},{1,0,0},col)
  quad({{x0,y1,z0},{x1,y1,z0},{x1,y1,z1},{x0,y1,z1}},{0,1,0},top or col)
  quad({{x0,y0,z0},{x1,y0,z0},{x1,y0,z1},{x0,y0,z1}},{0,-1,0},col)
 end
 for _,x in ipairs{4,8}do
  local cx,cz,g=x+.5,2.5,.75
  box(cx-.25,cx+.25,cz-.20,cz+.20,g,g+.07,'dark','edge')
  box(cx-.19,cx+.19,cz-.14,cz+.14,g+.07,g+.10,'edge','pale')
  box(cx-.055,cx+.055,cz-.055,cz+.055,g+.10,g+.63,'post')
  box(cx-.30,cx+.30,cz-.07,cz+.07,g+.59,g+.68,'dark','grey')
  for _,dx in ipairs{-.28,.28}do box(cx+dx-.035,cx+dx+.035,cz-.07,cz+.07,g+.68,g+.89,'edge','pale')end
  -- Each octagonal barrel has a continuous pale upper surface, darker return
  -- and recessed lens at either end, rather than two tall wall cards.
  for _,dx in ipairs{-.17,.17}do
   local bx=cx+dx;local z0,z1=cz-.36,cz+.24;local y=g+.94;local r=.135
   local ring={{-.65,1},{.65,1},{1,.65},{1,-.65},{.65,-1},{-.65,-1},{-1,-.65},{-1,.65}}
   local function p(i,z,scale)local q=ring[i];return{bx+q[1]*r*scale,y+q[2]*r*scale-(z-cz)*.20,z}end
   for i=1,8 do local j=i%8+1;local nx=(ring[i][1]+ring[j][1])/2;local ny=(ring[i][2]+ring[j][2])/2;local len=math.sqrt(nx*nx+ny*ny*1.04)
    quad({p(i,z0,1),p(j,z0,1),p(j,z1,1),p(i,z1,1)},{nx/len,ny/len,.20*ny/len},ny>.5 and 'pale' or(ny<-.5 and 'dark' or 'edge'))
    for _,z in ipairs{z0,z1}do
     local nz=z==z0 and -1 or 1
     quad({p(i,z,1),p(j,z,1),p(j,z,.73),p(i,z,.73)},{0,0,nz},'grey')
     local q=p(i,z-.002*nz,.73);local t=p(j,z-.002*nz,.73);local c={bx,y-(z-cz)*.20,z-.002*nz}
     quad({q,t,c,c},{0,0,nz},'dark')
    end
   end
  end
 end
end
return M

