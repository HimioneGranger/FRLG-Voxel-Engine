-- Intact Cerulean HOUSE1 rear passage, not the robbed HOUSE2 wall breach.
-- Caller must admit the complete HOUSE1 room/pair/native artwork and preserve
-- its reciprocal north warp. This helper also checks its six source cells.
-- Native rows29..32 are projected threshold, not additional standing height.
local M={}
local SOURCES={{354,355,356},{362,363,364}}
function M.emit(ctx)
 if (ctx.mapId~='FR_CERULEAN_CITY_HOUSE1' and ctx.mapId~='FR_FUCHSIA_CITY_HOUSE2') or ctx.WH~=2 then return false end
 for row,mids in ipairs(SOURCES)do
  for i,mid in ipairs(mids)do
   local c=ctx:at(i+1,row-1)
   if not c or c.mid~=mid or c.hgt~=.75 then return false end
  end
 end
 local floor=ctx:at(3,2)
 if not floor or floor.mid~=273 or floor.hgt~=.75 then return false end
 local e,L=ctx.env,ctx.env.opaque;local newV=ctx:newVfn()
 local g,z,rear=.75,1,1-ctx.ins
 local left,right=47/16,65/16
 local outerLeft,outerRight=44/16,68/16
 local openingHeight,headerHeight=19/16,22/16
 local recess=z-.25 -- inferred shallow dark passage; no new collision/leaf
 local function uv(px,py,cx,cy)
  local r=e.underRect(ctx:at(cx,cy).mid)
  return r[1]+(r[3]-r[1])*(px-cx*16)/16,r[2]+(r[4]-r[2])*(py-cy*16)/16
 end
 local function quad(points,tex,n)
  local vertices={}
  for i,p in ipairs(points)do vertices[i]=newV(p[1],p[2],p[3],tex[i][1],tex[i][2],n[1],n[2],n[3])end
  local a,b,c=points[1],points[2],points[3]
  local ux,uy,uz=b[1]-a[1],b[2]-a[2],b[3]-a[3]
  local vx,vy,vz=c[1]-a[1],c[2]-a[2],c[3]-a[3]
  local dot=(uy*vz-uz*vy)*n[1]+(uz*vx-ux*vz)*n[2]+(ux*vy-uy*vx)*n[3]
  local order=dot>0 and{1,2,3,1,3,4}or{1,3,2,1,4,3}
  for _,i in ipairs(order)do L[#L+1]=vertices[i]end
 end
 -- Split only at native tile boundaries. A UV endpoint always uses that
 -- fragment's source tile, avoiding interpolation across separate atlas slots.
 local function art(x0,y0,x1,y1,point,n)
  local yy=y0
  while yy<y1 do
   local cy=math.floor(yy/16);local yb=math.min(y1,(cy+1)*16);local xx=x0
   while xx<x1 do
    local cx=math.floor(xx/16);local xb=math.min(x1,(cx+1)*16)
    local pixels={{xx,yy},{xb,yy},{xb,yb},{xx,yb}};local points,tex={},{}
    for i,p in ipairs(pixels)do
     points[i]=point(p[1],p[2]);local u,v=uv(p[1],p[2],cx,cy);tex[i]={u,v}
    end
    quad(points,tex,n);xx=xb
   end
   yy=yb
  end
 end
 local function front(x0,y0,x1,y1,top,bottom)
  art(x0,y0,x1,y1,function(px,py)return{px/16,g+top+(bottom-top)*(py-y0)/(y1-y0),z}end,{0,0,1})
 end
 -- One original native wall, with the measured header and complete frame.
 front(32,0,80,10,2,headerHeight)
 front(32,10,44,32,headerHeight,0)
 front(68,10,80,32,headerHeight,0)
 front(44,10,68,13,headerHeight,openingHeight)
 front(44,13,47,29,openingHeight,0)
 front(65,13,68,29,openingHeight,0)
 local function pigment(px,py)
  local u,v=uv(px,py,math.floor(px/16),math.floor(py/16));return{{u,v},{u,v},{u,v},{u,v}}
 end
 local casing=pigment(45.5,13.5)
 quad({{left,g,z},{left,g,recess},{left,g+openingHeight,recess},{left,g+openingHeight,z}},casing,{1,0,0})
 quad({{right,g,recess},{right,g,z},{right,g+openingHeight,z},{right,g+openingHeight,recess}},casing,{-1,0,0})
 quad({{left,g+openingHeight,z},{left,g+openingHeight,recess},{right,g+openingHeight,recess},{right,g+openingHeight,z}},casing,{0,-1,0})
 -- The source's dark aperture is a shallow shadowed interior, not wallpaper
 -- and not an invented blue door. Its depth is explicitly reconstructed.
 quad({{left,g,recess},{right,g,recess},{right,g+openingHeight,recess},{left,g+openingHeight,recess}},pigment(48.5,16.5),{0,0,1})
 local function paper(ax,az,bx,bz,lo,hi,nx,nz)
  local sx,sy,sz=ctx:shadeN(nx,nz)
  ctx:paper(L,ax,az,bx,bz,g,g+lo,g+hi,0,sx,sy,sz)
 end
 -- Rear skin has the same aperture: no hidden wallpaper sealing the passage.
 paper(left,rear,2,rear,0,2,0,-1)
 paper(5,rear,right,rear,0,2,0,-1)
 paper(right,rear,left,rear,openingHeight,2,0,-1)
 local cap=ctx:capUv()
 if cap then ctx:hquad(L,2,rear,5,z,g+2,cap)end
 -- Match the adjacent north projection repair and native floor material.
 local floorUv=e.underRect(273)
 for x=2,4 do ctx:hquad(L,x,z,x+1,2,g,floorUv)end
 ctx:hquad(L,left,recess,right,z,g,floorUv)
 art(44,29,68,32,function(px,py)return{px/16,g+.001,z+(py-29)/16}end,{0,1,0})
 ctx.stats.profileRearPassages=1
 ctx.stats.profileRearPassageOpening={left,right,g,g+openingHeight}
 ctx.stats.profileRearPassageDepth=z-recess
 return true
end
return M
