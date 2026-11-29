-- Exact Fan Club admission is supplied by InteriorFurnitureProfile.
-- Source Y includes cap projection: cushion, standing back and arms are separate.
local M={}
function M.emit(ctx,ts,p)
 local L=ctx:buffer('opaque');local g=ts.cells[1].hgt or 0
 local function uv(x,y)
  local c=assert(ctx:at(math.floor(x/16),math.floor(y/16)));local r=assert(ctx.env.underRect(c.mid))
  return r[1]+(r[3]-r[1])*(x%16)/16,r[2]+(r[4]-r[2])*(y%16)/16
 end
 local function quad(points,n,coords)
  local f=ctx:newVfn();local vs={}
  for i,a in ipairs(points)do local u,v=uv(coords[i][1],coords[i][2]);vs[i]=f(a[1],a[2],a[3],u,v,n[1],n[2],n[3])end
  local a,b,c=points[1],points[2],points[3];local x,y,z=b[1]-a[1],b[2]-a[2],b[3]-a[3];local X,Y,Z=c[1]-a[1],c[2]-a[2],c[3]-a[3]
  if(y*Z-z*Y)*n[1]+(z*X-x*Z)*n[2]+(x*Y-y*X)*n[3]<0 then vs={vs[1],vs[4],vs[3],vs[2]}end
  for _,i in ipairs{1,2,3,1,3,4}do L[#L+1]=vs[i]end
 end
 -- Small rounded upholstery edges, scoped to each component. Subdivide only
 -- near its edge radius, preserving native UVs on the broad flat surfaces.
 local rawQuad=quad
 local roundShape,roundDisabled
 local function mix(a,b,t)return a+(b-a)*t end
 quad=function(points,n,coords)
  if not roundShape then return rawQuad(points,n,coords)end
  local b=roundShape;local radius=b[7]
  local function cuts(a,c)
   local q={0,1}
   for axis=1,3 do local delta=c[axis]-a[axis]
    if math.abs(delta)>1e-8 then
     for _,edge in ipairs{b[axis]+radius*.5,b[axis]+radius,b[axis+3]-radius,b[axis+3]-radius*.5}do
      local t=(edge-a[axis])/delta;if t>1e-6 and t<1-1e-6 then q[#q+1]=t end
     end
    end
   end
   table.sort(q);return q
  end
  local us,vs=cuts(points[1],points[2]),cuts(points[1],points[4])
  local function vertex(u,v)
   local p,tex={},{},{}
   for k=1,3 do p[k]=mix(mix(points[1][k],points[2][k],u),mix(points[4][k],points[3][k],u),v)end
   for k=1,2 do tex[k]=mix(mix(coords[1][k],coords[2][k],u),mix(coords[4][k],coords[3][k],u),v)end
   local c,d={},{};local len,epsilon=0,0
   for k=1,3 do c[k]=math.max(b[k]+radius,math.min(b[k+3]-radius,p[k]));d[k]=p[k]-c[k];len=len+d[k]*d[k];epsilon=math.max(epsilon,b[k]-p[k],p[k]-b[k+3])end
   len=math.sqrt(len)
   if len>radius then for k=1,3 do p[k]=c[k]+d[k]*(radius+epsilon)/len end end
   return p,tex
  end
  for i=1,#us-1 do for j=1,#vs-1 do
   local pts,uvs={},{}
   for _,t in ipairs{{us[i],vs[j]},{us[i+1],vs[j]},{us[i+1],vs[j+1]},{us[i],vs[j+1]}}do local p,uv=vertex(t[1],t[2]);pts[#pts+1]=p;uvs[#uvs+1]=uv end
   rawQuad(pts,n,uvs)
  end end
 end
 local function flat(points,n,pig)quad(points,n,{pig,pig,pig,pig})end
 local function mapped(rect,xyz,n)
  for cy=math.floor(rect[2]/16),math.floor((rect[4]-1)/16)do for cx=math.floor(rect[1]/16),math.floor((rect[3]-1)/16)do
   local a,b=math.max(rect[1],cx*16),math.min(rect[3],cx*16+16);local c,d=math.max(rect[2],cy*16),math.min(rect[4],cy*16+16)
   -- Keep boundary UVs in this cell rather than selecting the next cell.
   local pts,coords={},{};for _,q in ipairs{{a,c},{b,c},{b,d},{a,d}}do
    pts[#pts+1]={xyz((q[1]-rect[1])/(rect[3]-rect[1]),(q[2]-rect[2])/(rect[4]-rect[2]))}
    coords[#coords+1]={math.min(cx*16+15.9999,math.max(cx*16+.0001,q[1])),math.min(cy*16+15.9999,math.max(cy*16+.0001,q[2]))}
   end;quad(pts,n,coords)
  end end
 end
 local dark={82.5,77.5};local ochre={90.5,70.5};local shadow={90.5,64.5};local apron={90.5,75.5}
 local function box(x0,x1,z0,z1,y0,y1,col)
  roundShape=nil
  if not roundDisabled and math.max(x1-x0,z1-z0)>.25 then roundShape={x0,y0,z0,x1,y1,z1,math.min(.055,(x1-x0)*.24,(y1-y0)*.24,(z1-z0)*.24)}end
  flat({{x0,y0,z1},{x1,y0,z1},{x1,y1,z1},{x0,y1,z1}},{0,0,1},col)
  flat({{x1,y0,z0},{x0,y0,z0},{x0,y1,z0},{x1,y1,z0}},{0,0,-1},col)
  flat({{x0,y0,z0},{x0,y0,z1},{x0,y1,z1},{x0,y1,z0}},{-1,0,0},col)
  flat({{x1,y0,z1},{x1,y0,z0},{x1,y1,z0},{x1,y1,z1}},{1,0,0},col)
  flat({{x0,y1,z0},{x1,y1,z0},{x1,y1,z1},{x0,y1,z1}},{0,1,0},col)
  flat({{x0,y0,z1},{x1,y0,z1},{x1,y0,z0},{x0,y0,z0}},{0,-1,0},col)
 end
 -- Reconstruct the uniform native rug only beneath the six owned seat cells.
 for _,c in ipairs(ts.cells)do flat({{c.x,g+.001,c.y},{c.x+1,g+.001,c.y},{c.x+1,g+.001,c.y+1},{c.x,g+.001,c.y+1}},{0,1,0},{56.5,72.5})end
 -- The north back projects into the preceding rug row. Cover that source
 -- footprint geometrically, retaining the atlas pixels for its upright face.
 for _,x in ipairs{5,6}do flat({{x,g+.002,3.5},{x+1,g+.002,3.5},{x+1,g+.002,4},{x,g+.002,4}},{0,1,0},{56.5,72.5})end
 local sh,bh=g+p.seatHeight,g+p.backHeight
 local function feet(x0,x1,z0,z1)
  for _,x in ipairs{x0+.04,x1-.12}do for _,z in ipairs{z0+.04,z1-.12}do box(x,x+.08,z,z+.08,g,sh-.07,dark)end end
 end
 -- Long side sofas: native narrow X strip is the upholstered back, not a flat lid.
 for _,west in ipairs{true,false}do
  local x0,x1=west and 4.0625 or 7.0625,west and 4.9375 or 7.9375;local z0,z1=5.125,6.875
  local bx0,bx1=west and x0 or x1-.1875,west and x0+.1875 or x1
  local cx0,cx1=west and bx1 or x0,west and x1 or bx0
  feet(x0,x1,z0,z1);box(cx0,cx1,z0+.18,z1-.18,sh-.07,sh,{85.5,77.5})
  local cr=west and{70,90,78,102}or{114,90,122,102}
  -- Keep a continuous native dark seam around the cushion, including the
  -- table-facing edge; mapping the fill to the box edge erased that outline.
  mapped(cr,function(u,v)return cx0+.04+(cx1-cx0-.08)*u,sh+.001,z0+.22+(z1-z0-.44)*v end,{0,1,0})
  -- Brown upholstered apron is vertical, facing the table; not cushion top.
  local sx=west and cx1+.001 or cx0-.001
  flat({{sx,sh-.06,z0+.18},{sx,sh-.06,z1-.18},{sx,sh-.008,z1-.18},{sx,sh-.008,z0+.18}},{west and 1 or -1,0,0},apron)
  -- Inner/back panels use native casing shades with a continuous dark frame.
  box(bx0,bx1,z0,z1,sh-.07,bh,dark)
  local fx=west and bx1+.001 or bx0-.001;local nx=west and 1 or -1
  flat({{fx,sh,z0+.03},{fx,sh,z1-.03},{fx,bh-.03,z1-.03},{fx,bh-.03,z0+.03}},{nx,0,0},ochre)
  local rx=west and bx0-.001 or bx1+.001
  flat({{rx,sh-.035,z0+.03},{rx,sh-.035,z1-.03},{rx,bh-.03,z1-.03},{rx,bh-.03,z0+.03}},{-nx,0,0},shadow)
  mapped(west and{65,86,69,97}or{123,86,127,97},function(u,v)return bx0+(bx1-bx0)*u,bh+.001,z0+(z1-z0)*v end,{0,1,0})
  for _,north in ipairs{true,false}do
   local za=north and z0 or z1-.18;box(cx0,cx1,za,za+.18,sh-.07,sh+.12,dark)
   local ar=west and(north and{70,85,78,88}or{70,103,78,106})or(north and{114,85,122,88}or{114,103,122,106})
   mapped(ar,function(u,v)return cx0+(cx1-cx0)*u,sh+.121,za+.18*v end,{0,1,0})
   local fr=west and(north and{70,88,78,90}or{70,106,78,110})or(north and{114,88,122,90}or{114,106,122,110})
   mapped(fr,function(u,v)return cx0+(cx1-cx0)*u,sh+.12-.18*v,za+.181 end,{0,0,1})
  end
 end
 -- North armchair: retain the native stepped rounded back silhouette.
 local x0,x1,z0,z1=5.0625,6.9375,4.05,4.9375;feet(x0,x1,z0,z1)
 -- Seat meets the back plane. The former .15 gap was source projection
 -- incorrectly retained as empty physical space.
 box(x0+.20,x1-.20,z0,z1-.03,sh-.07,sh,dark)
 mapped({85,67,107,74},function(u,v)return x0+.20+(x1-x0-.40)*u,sh+.001,z0+(z1-z0-.03)*v end,{0,1,0})
 mapped({85,74,107,77},function(u,v)return x0+.20+(x1-x0-.40)*u,sh-.07*v,z1-.029 end,{0,0,1})
 local widths={{91,101},{88,104},{85,107},{83,109},{82,110},{81,111},{81,111},{81,111},{81,111},{81,111},{81,111}}
 roundDisabled=true;roundShape=nil
 for i,span in ipairs(widths)do
  -- Native rows include top projection, not eleven rows of standing height.
  -- Preserve crown proportions within a lower, authored .40-unit back rise.
  local a,b=span[1]/16,span[2]/16;local top=sh+(12-i)*(.40/11);local bottom=sh+(11-i)*(.40/11)
  box(a,b,z0-.125,z0,bottom,top,dark)
  -- The light native band depicts the cap. Preserve the scalloped silhouette
  -- but put its pigment on upward faces, never on the upright upholstery.
  flat({{a+.012,top+.001,z0-.113},{b-.012,top+.001,z0-.113},{b-.012,top+.001,z0-.012},{a+.012,top+.001,z0-.012}},{0,1,0},ochre)
  for _,r in ipairs(p.northBackRuns)do if r[1]==56+i-1 then
   local pigment={r[4],r[5]}
   -- Exact admitted native light/transition witnesses; dark outlines stay.
   if(r[4]==66.5 and r[5]==82.5)or(r[4]==65.5 and r[5]==84.5)then pigment=apron end
   flat({{r[2]/16,top,z0+.001},{r[3]/16,top,z0+.001},{r[3]/16,bottom,z0+.001},{r[2]/16,bottom,z0+.001}},{0,0,1},pigment)
  end end
  flat({{b,bottom,z0-.126},{a,bottom,z0-.126},{a,top,z0-.126},{b,top,z0-.126}},{0,0,-1},shadow)
 end
 roundDisabled=false;roundShape=nil
 for _,east in ipairs{false,true}do
  local a=east and x1-.20 or x0;box(a,a+.20,z0+.01,z1,sh-.07,sh+.14,dark)
  mapped(east and{107,66,111,73}or{81,66,85,73},function(u,v)return a+.20*u,sh+.141,z0+.01+(z1-z0-.01)*v end,{0,1,0})
  mapped(east and{107,73,111,77}or{81,73,85,77},function(u,v)return a+.20*u,sh+.14-.20*v,z1+.001 end,{0,0,1})
 end
 return{nativeFanClubSeats=true,sofas=3,supportCount=12}
end
return M
