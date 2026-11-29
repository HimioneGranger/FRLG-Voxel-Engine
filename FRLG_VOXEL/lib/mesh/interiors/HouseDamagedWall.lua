-- Exact native breach in the robbed Cerulean HOUSE2. The complete room, art,
-- source files and both reciprocal exits must be admitted by the caller.
-- Preserve the drawn cracked contour; never repair this room to HOUSE1.
local M={}
local SOURCES={{642,643,644},{650,651,652}}
local RUNS={
 [12]={{69,76}},[13]={{66,78}},[14]={{66,78}},[15]={{65,79}},
 [16]={{64,79},{80,81}},[17]={{64,81}}
}
for y=18,31 do RUNS[y]={{63,81}}end
local function hole(x,y)
 for _,r in ipairs(RUNS[y]or{})do if x>=r[1]and x<r[2]then return true end end
 return false
end
function M.emit(ctx)
 if ctx.mapId~='FR_CERULEAN_CITY_HOUSE2'or ctx.WH~=2 then return false end
 for y,mids in ipairs(SOURCES)do for i,mid in ipairs(mids)do
  local c=ctx:at(i+2,y-1);if not c or c.mid~=mid or c.hgt~=.75 then return false end
 end end
 for _,q in ipairs{{6,0,353},{6,1,361},{4,2,659}}do
  local c=ctx:at(q[1],q[2]);if not c or c.mid~=q[3]or c.hgt~=.75 then return false end
 end
 local e,L=ctx.env,ctx.env.opaque;local newV=ctx:newVfn()
 local g,z,rear=.75,1,1-ctx.ins
 local recess=z-.25 -- inferred shallow wall depth behind the native aperture
 local function nativeOver(px,py)
  local ix,iy=math.floor(px),math.floor(py)
  return(ix>=64 and ix<80 and iy<16 and not hole(ix,iy))or(ix==79 and iy==16)
 end
 local function uv(px,py,cx,cy,useOver)
  local mid=ctx:at(cx,cy).mid;local r
  if useOver then
   r={e.atlas.overRect(mid)};if type(r[1])=='table'then r=r[1]end
  else r=e.underRect(mid)end
  return r[1]+(r[3]-r[1])*(px-cx*16)/16,r[2]+(r[4]-r[2])*(py-cy*16)/16
 end
 local function quad(points,tex,n,useOver)
  local target=useOver and e.over or L
  local v={};for i,p in ipairs(points)do v[i]=newV(p[1],p[2],p[3],tex[i][1],tex[i][2],n[1],n[2],n[3])end
  local a,b,c=points[1],points[2],points[3]
  local ux,uy,uz=b[1]-a[1],b[2]-a[2],b[3]-a[3]
  local vx,vy,vz=c[1]-a[1],c[2]-a[2],c[3]-a[3]
  local d=(uy*vz-uz*vy)*n[1]+(uz*vx-ux*vz)*n[2]+(ux*vy-uy*vx)*n[3]
  for _,i in ipairs(d>0 and{1,2,3,1,3,4}or{1,3,2,1,4,3})do target[#target+1]=v[i]end
 end
 local function pigment(px,py)
  local u,v=uv(px,py,math.floor(px/16),math.floor(py/16),nativeOver(px,py));return{{u,v},{u,v},{u,v},{u,v}}
 end
 local stone,dark=pigment(68.5,12.5),pigment(70.5,13.5)
 local function art(x0,y0,x1,y1,point,n)
  local yy=y0
  while yy<y1 do
   local cy=math.floor(yy/16);local yb=math.min(y1,(cy+1)*16);local xx=x0
   while xx<x1 do
    local cx=math.floor(xx/16);local xb=math.min(x1,(cx+1)*16)
    local points,tex={},{};local useOver=nativeOver((xx+xb)/2,(yy+yb)/2)
    for i,p in ipairs{{xx,yy},{xb,yy},{xb,yb},{xx,yb}}do
     points[i]=point(p[1],p[2]);local u,v=uv(p[1],p[2],cx,cy,useOver);tex[i]={u,v}
    end
    quad(points,tex,n,useOver);xx=xb
   end
   yy=yb
  end
 end
 local function paper(x0,x1,y0,y1,depth,facing)
  local sx,sy,sz=ctx:shadeN(0,facing)
  local a,b=x0/16,x1/16;if facing<0 then a,b=b,a end
  ctx:paper(L,a,depth,b,depth,g,g+(32-y1)/16,g+(32-y0)/16,0,sx,sy,sz)
 end
 local function same(a,b)
  a,b=a or{},b or{};if #a~=#b then return false end
  for i,r in ipairs(a)do if r[1]~=b[i][1]or r[2]~=b[i][2]then return false end end
  return true
 end
 -- Merge adjacent rows sharing an aperture contour. Native UV rectangles are
 -- still split at tile boundaries, so no source edge samples a different tile.
 local y=0
 while y<32 do
  local bottom=y+1;while bottom<32 and same(RUNS[y],RUNS[bottom])do bottom=bottom+1 end
  local intervals={};local cursor=48
  for _,r in ipairs(RUNS[y]or{})do intervals[#intervals+1]={cursor,r[1]};cursor=r[2]end
  intervals[#intervals+1]={cursor,96}
  for _,r in ipairs(intervals)do
   local a,b=r[1],r[2]
   -- x48..56 is the neighboring cabinet's projected front, not broken wall.
   if a<56 then paper(a,math.min(b,56),y,bottom,z,1)end
   if b>56 then
    art(math.max(a,56),y,b,bottom,function(px,py)return{px/16,g+(32-py)/16,z}end,{0,0,1})
   end
   paper(a,b,y,bottom,rear,-1)
  end
  for _,r in ipairs(RUNS[y]or{})do
   quad({{r[1]/16,g+(32-bottom)/16,recess},{r[2]/16,g+(32-bottom)/16,recess},{r[2]/16,g+(32-y)/16,recess},{r[1]/16,g+(32-y)/16,recess}},dark,{0,0,1})
  end
  y=bottom
 end
 -- Shallow returns follow the exact stepped native hole, including its single
 -- chipped pixel at row16. The cracks stay native artwork on the front plane.
 for py=12,31 do for px=63,80 do if hole(px,py)then
  local left,right=px/16,(px+1)/16;local top,base=g+(32-py)/16,g+(31-py)/16
  if not hole(px-1,py)then quad({{left,base,z},{left,base,recess},{left,top,recess},{left,top,z}},stone,{1,0,0},true)end
  if not hole(px+1,py)then quad({{right,base,recess},{right,base,z},{right,top,z},{right,top,recess}},stone,{-1,0,0},true)end
  if not hole(px,py-1)then quad({{left,top,z},{left,top,recess},{right,top,recess},{right,top,z}},stone,{0,-1,0},true)end
  if py<31 and not hole(px,py+1)then quad({{left,base,recess},{left,base,z},{right,base,z},{right,base,recess}},stone,{0,1,0},true)end
 end end end
 local cap=ctx:capUv();if cap then ctx:hquad(L,3,rear,6,z,g+2,cap)end
 local floor=e.underRect(273)
 for x=3,5 do ctx:hquad(L,x,z,x+1,2,g,floor)end
 ctx:hquad(L,63/16,recess,81/16,z,g,floor)
 -- Source checker/shaded rows25..32 depict the broken threshold in projection.
 -- Keep them on the floor; do not turn them into a wall closing the passage.
 art(63,25,81,32,function(px,py)return{px/16,g+.001,z+(py-25)/16}end,{0,1,0})
 ctx.stats.profileDamagedWall=1
 ctx.stats.profileDamagedWallDepth=z-recess
 ctx.stats.profileDamagedWallOpening={63/16,81/16,g,g+20/16}
 return true
end
return M
