-- Original independent furniture solid/underside adapter; generated profiles gate rooms and native artwork.
local H={}
local rugFloor
local function uv(ctx,x,z)
 local c=ctx:at(math.floor(x),math.floor(z));assert(c and c.mid,'furniture source missing')
 local r=ctx.env.underRect(c.mid);assert(r,'furniture source rect missing')
 return r[1]+(r[3]-r[1])*(x-math.floor(x)),r[2]+(r[4]-r[2])*(z-math.floor(z))
end
local function quad(ctx,list,points,n,u,v)
 local f=ctx:newVfn();local vs={};for i,p in ipairs(points)do vs[i]=f(p[1],p[2],p[3],u,v,n[1],n[2],n[3])end
 local a,b,c=points[1],points[2],points[3];local ux,uy,uz=b[1]-a[1],b[2]-a[2],b[3]-a[3];local vx,vy,vz=c[1]-a[1],c[2]-a[2],c[3]-a[3]
 if (uy*vz-uz*vy)*n[1]+(uz*vx-ux*vz)*n[2]+(ux*vy-uy*vx)*n[3]<0 then vs={vs[1],vs[4],vs[3],vs[2]}end
 for _,i in ipairs({1,2,3,1,3,4})do list[#list+1]=vs[i]end
end
local function box(ctx,list,x0,x1,z0,z1,y0,y1,u,v,du,dv)
 quad(ctx,list,{{x0,y0,z1},{x1,y0,z1},{x1,y1,z1},{x0,y1,z1}},{0,0,1},u,v)
 quad(ctx,list,{{x0,y0,z0},{x1,y0,z0},{x1,y1,z0},{x0,y1,z0}},{0,0,-1},u,v)
 quad(ctx,list,{{x0,y0,z0},{x0,y0,z1},{x0,y1,z1},{x0,y1,z0}},{-1,0,0},du,dv)
 quad(ctx,list,{{x1,y0,z0},{x1,y0,z1},{x1,y1,z1},{x1,y1,z0}},{1,0,0},du,dv)
 quad(ctx,list,{{x0,y0,z0},{x1,y0,z0},{x1,y0,z1},{x0,y0,z1}},{0,-1,0},du,dv)
 -- Top is flush against the slab underside, so omit its internal coplanar face.
end
local function clipBelow(list,start,cut)
 local fresh={}
 for i=start,#list,3 do
  local poly={list[i],list[i+1],list[i+2]};local clipped={};local a=poly[3];local ia=a[2]>=cut
  for _,b in ipairs(poly)do
   local ib=b[2]>=cut
   if ia~=ib then local t=(cut-a[2])/(b[2]-a[2]);local q={};for k=1,8 do q[k]=a[k]+t*(b[k]-a[k])end;q[2]=cut;q.ic=a.ic;clipped[#clipped+1]=q end
   if ib then clipped[#clipped+1]=b end;a,ia=b,ib
  end
  for k=2,#clipped-1 do fresh[#fresh+1]=clipped[1];fresh[#fresh+1]=clipped[k];fresh[#fresh+1]=clipped[k+1]end
 end
 for i=#list,start,-1 do list[i]=nil end
 for _,q in ipairs(fresh)do list[#list+1]=q end
end
-- Table-specific projection: the native tabletop is one continuous drawing.
-- Its south rows are apron/legs/shadow, never a repeated hidden-depth lid.
local function tablePiece(ctx,s,p)
 local list=s.under;local firstVertex=#list+1;local firstOverVertex=s.over and #s.over+1;local g=s.g or 0;local top=g+s.h;local bottom=top-p.apronThickness
 local ox,oz=s.nativeX,s.nativeZ
 if p.rugSource then for dz=0,1 do for dx=0,1 do rugFloor(ctx,list,ox+dx,oz+dz,g,p.rugSource)end end end
 if p.nativeBenches then for _,b in ipairs(p.nativeBenches)do if b.origin[1]==s.nativeX and b.origin[2]==s.nativeZ and b.surfaceConfig then local q={};for k,v in pairs(p)do q[k]=v end;for k,v in pairs(b.surfaceConfig)do q[k]=v end;p=q end end end
 local pr=assert(p.projection,"table projection required");local tr,ar=pr.topRect,pr.apronRect
 local function sourceRect(cell,px,py)
  if pr.composedSurfaces then
   local over=ctx.env.atlas.texels(cell.mid,'over');local sample=over and over[math.floor(py)*16+math.floor(px)+1]
   if sample and sample>=0 then return assert(ctx.env.overRect(cell.mid)),assert(s.over),true end
  end
  return assert(ctx.env.underRect(cell.mid)),list,false
 end
 local function pigment(px,py)
  local cx,cy=math.floor(px/16),math.floor(py/16);local r,target=sourceRect(assert(ctx:at(ox+cx,oz+cy)),px-cx*16,py-cy*16)
  return r[1]+(r[3]-r[1])*(px-cx*16)/16,r[2]+(r[4]-r[2])*(py-cy*16)/16,target
 end
 local function mapped(u0,v0,u1,v1,xyz,n)
  local xs={u0};for k=math.floor(u0/16)+1,math.ceil(u1/16)-1 do xs[#xs+1]=k*16 end;xs[#xs+1]=u1
  local ys={v0};for k=math.floor(v0/16)+1,math.ceil(v1/16)-1 do ys[#ys+1]=k*16 end;ys[#ys+1]=v1
  if pr.pixelComposed then
   xs={u0};for k=math.floor(u0)+1,math.ceil(u1)-1 do xs[#xs+1]=k end;xs[#xs+1]=u1
   ys={v0};for k=math.floor(v0)+1,math.ceil(v1)-1 do ys[#ys+1]=k end;ys[#ys+1]=v1
  end
  for j=1,#ys-1 do for i=1,#xs-1 do
   local a,b,c,d=xs[i],xs[i+1],ys[j],ys[j+1];local cx,cy=math.floor((a+b)/32),math.floor((c+d)/32)
   local cell=assert(ctx:at(ox+cx,oz+cy));local r,target,isOver=sourceRect(cell,(a+b)/2-cx*16,(c+d)/2-cy*16);local f=ctx:newVfn();local vs={};local pts={}
   -- The Bike Shop cap straddles UNDER/OVER at an atlas-cell seam. Its
   -- admitted rectangular regions are each wholly owned by one layer.
   if pr.composedSurfaces then local pixels=ctx.env.atlas.texels(cell.mid,'over');for yy=math.floor(c),math.ceil(d)-1 do for xx=math.floor(a),math.ceil(b)-1 do
    local v=pixels and pixels[(yy-cy*16)*16+(xx-cx*16)+1];assert((v~=nil and v>=0)==isOver,'mixed native table layer region requires a separate source boundary')
   end end end
   for k,q in ipairs{{a,c},{b,c},{b,d},{a,d}}do
    local x,y,z=xyz((q[1]-u0)/(u1-u0),(q[2]-v0)/(v1-v0));pts[k]={x,y,z}
    vs[k]=f(x,y,z,r[1]+(r[3]-r[1])*(q[1]-cx*16)/16,r[2]+(r[4]-r[2])*(q[2]-cy*16)/16,n[1],n[2],n[3])
   end
   local A,B,C=pts[1],pts[2],pts[3];local ux,uy,uz=B[1]-A[1],B[2]-A[2],B[3]-A[3];local vx,vy,vz=C[1]-A[1],C[2]-A[2],C[3]-A[3]
   if (uy*vz-uz*vy)*n[1]+(uz*vx-ux*vz)*n[2]+(ux*vy-uy*vx)*n[3]<0 then vs={vs[1],vs[4],vs[3],vs[2]}end
   for _,k in ipairs{1,2,3,1,3,4}do target[#target+1]=vs[k]end
  end end
 end
 local width,depth=s.x1-s.x0,s.z1-s.z0
 local function magazineAt(x,y)
  -- Include the adjacent plain tabletop texel so exact atlas-edge sampling
  -- cannot leave a hairline from the old projected cover outside the new one.
  for _,m in ipairs(pr.magazines or{})do if x>=m.x-2 and x<m.x+14 and y>=16 and y<33 then return m end end
 end
 -- Two extreme north-corner texels are native rug, not tabletop ownership.
 -- Continue the adjacent native grey outline over these hidden corner returns.
 local rowDepth=depth*pr.cornerInsetPx/(tr[4]-tr[2]);local colWidth=width*pr.cornerInsetPx/(tr[3]-tr[1])
 if p.cornerClip then
  -- Only this admitted glass-table crop: corner stair-step pixels include
  -- native floor. A smooth clipped edge must not keep those yellow triangles.
  local floor={};for _,rgb in ipairs(ctx.env.atlas.texels(p.groundMid,'under'))do floor[rgb]=true end
  local ep=pr.edgePigment or{4.5,2.5};local eu,ev=pigment(ep[1],ep[2])
  local function isFloor(x,y)
   -- Route16 glass top: the pale last cap row needs the same dark edge
   -- as its native side outline; partition the existing cap, no overlay.
   if p.glassTableStandard then
    -- Native front projection compresses the painted corner; physical cap
    -- has matching four-pixel corner cuts at both ends, not [4,1].
    local dx=math.min(x+.5-tr[1],tr[3]-x-.5)
    local dz=math.min(y+.5-tr[2],tr[4]-y-.5)
    if y==tr[4]-1 or dx+dz<=5.5 then return true end
   end
   local safe=pr.interiorColumns or{6,26}
   if x>=safe[1]and x<safe[2]then return false end
   local c=ctx:at(ox+math.floor(x/16),oz+math.floor(y/16))
   local idx=(y%16)*16+x%16+1;local rgb=ctx.env.atlas.texels(c.mid,'under')[idx]
   if pr.composedSurfaces then local over=ctx.env.atlas.texels(c.mid,'over');if over and over[idx]and over[idx]>=0 then rgb=over[idx]end end
   return floor[rgb]or false
  end
  for y=tr[2],tr[4]-1 do local x=tr[1]
   while x<tr[3] do local clean=isFloor(x,y);local mag=magazineAt(x,y);local last=x+1
    while last<tr[3] and isFloor(last,y)==clean and magazineAt(last,y)==mag do last=last+1 end
    local function point(u,v)return s.x0+width*(x-tr[1]+(last-x)*u)/(tr[3]-tr[1]),top,s.z0+depth*(y-tr[2]+v)/(tr[4]-tr[2])end
    if mag then local u,v,target=pigment(pr.tableFill[1],pr.tableFill[2]);quad(ctx,target,{{point(0,0)},{point(1,0)},{point(1,1)},{point(0,1)}},{0,1,0},u,v)
    elseif clean then local a,b,c,d={point(0,0)},{point(1,0)},{point(1,1)},{point(0,1)};quad(ctx,list,{a,b,c,d},{0,1,0},eu,ev)
    else mapped(x,y,last,y+1,point,{0,1,0})end
    x=last
   end
  end
 elseif p.continuousTopOutline then
  -- Fan Club: native grey perimeter witness (0,10); one connected ring,
  -- partitioned at corners, not an overlapping decal or extra slab.
  local edge=p.continuousTopOutline;local w=edge.width
  local u,v,target=pigment(edge.pigment[1],edge.pigment[2])
  local function strip(x0,x1,z0,z1)
   quad(ctx,target,{{x0,top,z0},{x1,top,z0},{x1,top,z1},{x0,top,z1}},{0,1,0},u,v)
  end
  strip(s.x0,s.x1,s.z0,s.z0+w);strip(s.x0,s.x1,s.z1-w,s.z1)
  strip(s.x0,s.x0+w,s.z0+w,s.z1-w);strip(s.x1-w,s.x1,s.z0+w,s.z1-w)
  local function capPoint(px,py,y)
   return {s.x0+w+(width-2*w)*(px-tr[1]-1)/(tr[3]-tr[1]-2),y,s.z0+w+(depth-2*w)*(py-tr[2]-1)/(tr[4]-tr[2]-2)}
  end
  if p.nativeMug then
   local m=p.nativeMug
   local x0,y0,x1,y1=tr[3],tr[4],0,0
   for _,a in ipairs(m.erasePixels)do x0=math.min(x0,a[1]);y0=math.min(y0,a[2]);x1=math.max(x1,a[1]+1);y1=math.max(y1,a[2]+1)end
   x0=math.max(x0,tr[1]+1);x1=math.min(x1,tr[3]-1);y0=math.max(y0,tr[2]+1);y1=math.min(y1,tr[4]-1)
   local function patch(a,b,c,d,shift)
    if c<=a or d<=b then return end
    mapped(a-shift,b,c-shift,d,function(u,v)local q=capPoint(a+(c-a)*u,b+(d-b)*v,top);return q[1],q[2],q[3]end,{0,1,0})
   end
   -- Same-phase native weave replaces the mug footprint; five disjoint
   -- UV rectangles keep the table inexpensive and avoid coplanar patches.
   patch(tr[1]+1,tr[2]+1,tr[3]-1,y0,0)
   patch(tr[1]+1,y1,tr[3]-1,tr[4]-1,0)
   patch(tr[1]+1,y0,x0,y1,0);patch(x1,y0,tr[3]-1,y1,0)
   patch(x0,y0,x1,y1,8)
   local c=capPoint(m.contact[1],m.contact[2],top);local r,h,t=m.radius,m.height,m.wall
   local bu,bv=pigment(m.bodyPigment[1],m.bodyPigment[2]);local ru,rv=pigment(m.rimPigment[1],m.rimPigment[2]);local du,dv=pigment(m.darkPigment[1],m.darkPigment[2])
   local function point(a,rad,y)return{c[1]+math.cos(a)*rad,y,c[3]+math.sin(a)*rad}end
   for i=0,11 do
    local a,b=i*math.pi/6,(i+1)*math.pi/6;local n={math.cos((a+b)/2),0,math.sin((a+b)/2)}
    quad(ctx,list,{point(a,r*.86,top),point(b,r*.86,top),point(b,r,top+h),point(a,r,top+h)},n,bu,bv)
    quad(ctx,list,{point(a,r,top+h),point(b,r,top+h),point(b,r-t,top+h),point(a,r-t,top+h)},{0,1,0},ru,rv)
    quad(ctx,list,{point(a,r-t,top+h),point(b,r-t,top+h),point(b,r-t,top+h*.35),point(a,r-t,top+h*.35)},{-n[1],0,-n[3]},du,dv)
    quad(ctx,list,{point(a,r-t,top+h*.35),point(b,r-t,top+h*.35),{c[1],top+h*.35,c[3]},{c[1],top+h*.35,c[3]}},{0,1,0},du,dv)
   end
   -- Open loop on the source-right: a small tube, not a filled side block.
   local function hp(a,b)
    local rad=.0625+math.cos(b)*.018
    return {c[1]+r+.025+math.cos(a)*rad,top+h*.53+math.sin(a)*rad,c[3]+math.sin(b)*.018}
   end
   for i=0,11 do for j=0,5 do
    local a,b=i*math.pi/6,(i+1)*math.pi/6;local q,v=j*math.pi/3,(j+1)*math.pi/3
    quad(ctx,list,{hp(a,q),hp(b,q),hp(b,v),hp(a,v)},{math.cos((a+b)/2)*math.cos((q+v)/2),math.sin((a+b)/2)*math.cos((q+v)/2),math.sin((q+v)/2)},bu,bv)
   end end
  else
  mapped(tr[1]+1,tr[2]+1,tr[3]-1,tr[4]-1,function(u,v)return s.x0+w+(width-2*w)*u,top,s.z0+w+(depth-2*w)*v end,{0,1,0})
  end
 else
 if pr.cornerInsetPx>0 then mapped(tr[1]+pr.cornerInsetPx,tr[2],tr[3]-pr.cornerInsetPx,tr[2]+pr.cornerInsetPx,function(u,v)return s.x0+colWidth+(width-2*colWidth)*u,top,s.z0+rowDepth*v end,{0,1,0}) end
 mapped(tr[1],tr[2]+pr.cornerInsetPx,tr[3],tr[4],function(u,v)return s.x0+width*u,top,s.z0+rowDepth+(depth-rowDepth)*v end,{0,1,0})
 local cu,cv,cornerTarget=pigment(pr.cornerPigment[1],pr.cornerPigment[2])
 for _,x in ipairs{s.x0,s.x1-colWidth}do quad(ctx,cornerTarget,{{x,top,s.z0},{x+colWidth,top,s.z0},{x+colWidth,top,s.z0+rowDepth},{x,top,s.z0+rowDepth}},{0,1,0},cu,cv)end
 end
 mapped(ar[1],ar[2],ar[3],ar[4],function(u,v)return s.x0+width*u,top-p.apronThickness*v,s.z1 end,{0,0,1})
 -- Unseen apron repeats only the native apron course, never the painted legs.
 mapped(ar[1],ar[2],ar[3],ar[4],function(u,v)return s.x1-width*u,top-p.apronThickness*v,s.z0 end,{0,0,-1})
 mapped(ar[1],ar[2],ar[3],ar[4],function(u,v)return s.x0,top-p.apronThickness*v,s.z0+depth*u end,{-1,0,0})
 mapped(ar[1],ar[2],ar[3],ar[4],function(u,v)return s.x1,top-p.apronThickness*v,s.z1-depth*u end,{1,0,0})
 -- A clipped native cap requires matching apron corners, not square fill.
 if p.cornerClip then
  local nx=width*p.cornerClip[1]/(tr[3]-tr[1]);local nz=depth*p.cornerClip[1]/(tr[4]-tr[2])
  local sx=width*p.cornerClip[2]/(tr[3]-tr[1]);local sz=depth*p.cornerClip[2]/(tr[4]-tr[2])
  for _,plane in ipairs{{1/nx,1/nz,s.x0/nx+s.z0/nz+1},{-1/nx,1/nz,-s.x1/nx+s.z0/nz+1},{1/sx,-1/sz,s.x0/sx-s.z1/sz+1},{-1/sx,-1/sz,-s.x1/sx-s.z1/sz+1}}do
   for _,target in ipairs(pr.pixelComposed and{{list,firstVertex},{s.over,firstOverVertex}}or{{list,firstVertex}})do
   local list,firstVertex=target[1],target[2]
   local out={}
   for i=firstVertex,#list,3 do
    local poly={list[i],list[i+1],list[i+2]};local clipped={};local a=poly[3]
    local function dist(v)return plane[1]*v[1]+plane[2]*v[3]-plane[3]end
    local da=dist(a)
    for _,b in ipairs(poly)do local db=dist(b)
     if (da>=0)~=(db>=0)then local t=da/(da-db);local q={};for k=1,8 do q[k]=a[k]+(b[k]-a[k])*t end;q.ic=a.ic;clipped[#clipped+1]=q end
     if db>=0 then clipped[#clipped+1]=b end;a,da=b,db
    end
    for k=2,#clipped-1 do for _,v in ipairs{clipped[1],clipped[k],clipped[k+1]}do out[#out+1]=v end end
   end
   for i=#list,firstVertex,-1 do list[i]=nil end;for _,v in ipairs(out)do list[#list+1]=v end
   end
  end
  for _,q in ipairs{{s.x0+nx,s.z0,s.x0,s.z0+nz,-1,-1},{s.x1-nx,s.z0,s.x1,s.z0+nz,1,-1},{s.x0,s.z1-sz,s.x0+sx,s.z1,-1,1},{s.x1,s.z1-sz,s.x1-sx,s.z1,1,1}}do
   mapped(ar[1],ar[2],ar[3],ar[4],function(u,v)return q[1]+(q[3]-q[1])*u,top-p.apronThickness*v,q[2]+(q[4]-q[2])*u end,{q[5]*.7071,0,q[6]*.7071})
  end
 end
 local u,v=uv(ctx,ox+pr.legPigment[1]/16,oz+pr.legPigment[2]/16);local du,dv=uv(ctx,ox+pr.outlinePigment[1]/16,oz+pr.outlinePigment[2]/16)
 local w,i=p.legWidth,p.legInset;local count=0
 for xi,x in ipairs{s.x0+i,s.x1-i-w}do for zi,z in ipairs{s.z0+i,s.z1-i-w}do
  local low=g
  if p.brokenSupport and p.brokenSupport.corner=='southwest'and xi==1 and zi==2 then low=g+p.brokenSupport.bottomGap end
  box(ctx,list,x,x+w,z,z+w,low,bottom,u,v,du,dv);count=count+1
 end end
 if p.closedUnderside then
  if p.cornerClip then
   local nx=width*p.cornerClip[1]/(tr[3]-tr[1]);local nz=depth*p.cornerClip[1]/(tr[4]-tr[2])
   local sx=width*p.cornerClip[2]/(tr[3]-tr[1]);local sz=depth*p.cornerClip[2]/(tr[4]-tr[2])
   local pts={{s.x0+nx,bottom,s.z0},{s.x1-nx,bottom,s.z0},{s.x1,bottom,s.z0+nz},{s.x1,bottom,s.z1-sz},{s.x1-sx,bottom,s.z1},{s.x0+sx,bottom,s.z1},{s.x0,bottom,s.z1-sz},{s.x0,bottom,s.z0+nz}}
   local center={(s.x0+s.x1)*.5,bottom,(s.z0+s.z1)*.5}
   for i=1,8 do quad(ctx,list,{pts[i],pts[i%8+1],center,center},{0,-1,0},du,dv)end
  else quad(ctx,list,{{s.x0,bottom,s.z0},{s.x1,bottom,s.z0},{s.x1,bottom,s.z1},{s.x0,bottom,s.z1}},{0,-1,0},du,dv)end
 end
 -- Magazines own their source pixels once, above the cleaned native table.
 -- Per-layer caps preserve the artwork; page/cover returns never repeat it.
 for _,m in ipairs(pr.magazines or{})do
  local shift=m.x-18;local t=pr.magazineThickness
  local function pos(x,y,h)return s.x0+width*(x-tr[1])/(tr[3]-tr[1]),h,s.z0+depth*(y-tr[2])/(tr[4]-tr[2])end
  local du,dv=pigment(18.5+shift,16.5);local pu,pv=pigment(21.5+shift,17.5)
  local function layer(x0,y0,x1,y1,low,high,upper)
   for y=y0,y1-1 do for x=x0,x1-1 do
    local hidden=not upper and x>=18+shift and x<29+shift and y<25
    if not hidden then mapped(x,y,x+1,y+1,function(u,v)return pos(x+u,y+v,high)end,{0,1,0})end
   end end
   for _,edge in ipairs{{x0,y0,x1,y0,0,0,-1},{x1,y0,x1,y1,1,0,0},{x1,y1,x0,y1,0,0,1},{x0,y1,x0,y0,-1,0,0}}do
    for _,band in ipairs{{low,low+.005,du,dv},{low+.005,high-.005,pu,pv},{high-.005,high,du,dv}}do
     quad(ctx,list,{{pos(edge[1],edge[2],band[1])},{pos(edge[3],edge[4],band[1])},{pos(edge[3],edge[4],band[2])},{pos(edge[1],edge[2],band[2])}},{edge[5],edge[6],edge[7]},band[3],band[4])
    end
   end
   quad(ctx,list,{{pos(x0,y0,low)},{pos(x1,y0,low)},{pos(x1,y1,low)},{pos(x0,y1,low)}},{0,-1,0},du,dv)
  end
  layer(17+shift,22,30+shift,31,top,top+t,false)
  -- Middle green magazine fans out to the native diagonal right edge.
  -- Visible artwork is sampled in place; the occluded rear corners are inferred.
  local poly={{23+shift,17},{31+shift,21},{25+shift,29},{17+shift,25}}
  local function clip(points,a,b)
   local out={};local prev=points[#points];if not prev then return out end
   local function dist(q)return(b[1]-a[1])*(q[2]-a[2])-(b[2]-a[2])*(q[1]-a[1])end
   local da=dist(prev)
   for _,q in ipairs(points)do local db=dist(q)
    if(da>=0)~=(db>=0)then local k=da/(da-db);out[#out+1]={prev[1]+(q[1]-prev[1])*k,prev[2]+(q[2]-prev[2])*k}end
    if db>=0 then out[#out+1]=q end;prev,da=q,db
   end;return out
  end
  for y=17,28 do for x=17+shift,30+shift do
   local cell={{x,y},{x+1,y},{x+1,y+1},{x,y+1}}
   for i,a in ipairs(poly)do cell=clip(cell,a,poly[i%4+1])end
   if #cell>=3 then
    local u,v,target=pigment(x+.5,y+.5)
    local c=ctx:at(ox+math.floor(x/16),oz+math.floor(y/16));local idx=(y%16)*16+x%16+1
    local rgb=ctx.env.atlas.texels(c.mid,'under')[idx];local over=ctx.env.atlas.texels(c.mid,'over');if over and over[idx]and over[idx]>=0 then rgb=over[idx]end
    -- Boundary texels of the oblique cover may include yellow tabletop.
    if rgb==14601835 or rgb==12957002 then u,v,target=du,dv,list end
    -- Red/gold pixels in this overlapped region belong to the lower red
    -- magazine, not the green cover. Continue its witnessed green pigment
    -- on those reconstructed portions instead of duplicating red printing.
    if rgb==255*65536+132*256+115 or rgb==206*65536+82*256+66 or rgb==173*65536+148*256+66 then u,v,target=pigment(29.5+shift,21.5)end
    for i=2,#cell-1 do
     local a,b,c=cell[1],cell[i],cell[i+1]
     quad(ctx,target,{{pos(a[1],a[2],top+t*2)},{pos(b[1],b[2],top+t*2)},{pos(c[1],c[2],top+t*2)},{pos(c[1],c[2],top+t*2)}},{0,1,0},u,v)
    end
   end
  end end
  for i,a in ipairs(poly)do local b=poly[i%4+1];local ax,_,az=pos(a[1],a[2],top);local bx,_,bz=pos(b[1],b[2],top);local dx,dz=bx-ax,bz-az;local len=math.sqrt(dx*dx+dz*dz)
   for _,band in ipairs{{top+t,top+t+.005,du,dv},{top+t+.005,top+t*2-.005,pu,pv},{top+t*2-.005,top+t*2,du,dv}}do
    quad(ctx,list,{{ax,band[1],az},{bx,band[1],bz},{bx,band[2],bz},{ax,band[2],az}},{dz/len,0,-dx/len},band[3],band[4])
   end
  end
  quad(ctx,list,{{pos(poly[1][1],poly[1][2],top+t)},{pos(poly[2][1],poly[2][2],top+t)},{pos(poly[3][1],poly[3][2],top+t)},{pos(poly[4][1],poly[4][2],top+t)}},{0,-1,0},du,dv)
  layer(18+shift,16,29+shift,25,top+t*2,top+t*3,true)
 end
 return {tableProjection=true,supportCount=count,topSource=tr,apronSource=ar,magazineGroups=pr.magazines and #pr.magazines or 0}
end
local function seatPiece(ctx,s,p)
 local pr=p.projection;local c=s.nativeSeat;local list=s.under;local g=s.g or 0;local top=g+s.h
 if p.rugSource and s.tag=='seat'then rugFloor(ctx,list,c.x,c.y,g,p.rugSource)end
 local r=assert(ctx.env.underRect(pr.sourceMid or c.mid));local flip=c.mid==78
 for _,mid in ipairs(pr.mirroredMids or{})do if c.mid==mid then flip=true end end
 local function tex(x,y)return r[1]+(r[3]-r[1])*(flip and 16-x or x)/16,r[2]+(r[4]-r[2])*y/16 end
 local function face(points,n,rect)
  local f=ctx:newVfn();local v={};for k,q in ipairs{{rect[1],rect[2]},{rect[3],rect[2]},{rect[3],rect[4]},{rect[1],rect[4]}}do local u,w=tex(q[1],q[2]);local a=points[k];v[k]=f(a[1],a[2],a[3],u,w,n[1],n[2],n[3])end
  local a,b,c=points[1],points[2],points[3];local ux,uy,uz=b[1]-a[1],b[2]-a[2],b[3]-a[3];local vx,vy,vz=c[1]-a[1],c[2]-a[2],c[3]-a[3]
  if (uy*vz-uz*vy)*n[1]+(uz*vx-ux*vz)*n[2]+(ux*vy-uy*vx)*n[3]<0 then v={v[1],v[4],v[3],v[2]}end
  for _,k in ipairs{1,2,3,1,3,4}do list[#list+1]=v[k]end
 end
 local x0,x1,z0,z1=s.x0,s.x1,s.z0,s.z1;local du,dv=tex(pr.framePigment[1],pr.framePigment[2])
 -- Cushion returns are upholstery, not solid frame. Reuse the witnessed
 -- blue cushion pixel and retain a narrow outline around each return.
 local bu,bv=tex((pr.backRect[1]+pr.backRect[3])*.5,pr.backRect[2]+1.5)
 local su,sv=tex((pr.apronRect[1]+pr.apronRect[3])*.5,(pr.apronRect[2]+pr.apronRect[4])*.5)
 if pr.sidePigment then su,sv=tex(pr.sidePigment[1],pr.sidePigment[2])end
 local function edged(point,n,w,h,side)
  local edge=1/64;local us={0,math.min(.2,edge/w),1-math.min(.2,edge/w),1}
  local vs={0,math.min(.2,edge/h),1-math.min(.2,edge/h),1}
  for i=1,3 do for j=1,3 do
   local blue=i==2 and j==2
   quad(ctx,list,{point(us[i],vs[j]),point(us[i+1],vs[j]),point(us[i+1],vs[j+1]),point(us[i],vs[j+1])},n,blue and (side and su or bu) or du,blue and (side and sv or bv) or dv)
  end end
 end
 if s.tag=='seat' then
  local low=top-pr.seatThickness
  edged(function(u,v)return{x0+(x1-x0)*u,top,z0+(z1-z0)*v}end,{0,1,0},x1-x0,z1-z0)
  edged(function(u,v)return{x0+(x1-x0)*u,low+(top-low)*v,z1}end,{0,0,1},x1-x0,top-low,true)
  edged(function(u,v)return{x0+(x1-x0)*u,low+(top-low)*v,z0}end,{0,0,-1},x1-x0,top-low,true)
  edged(function(u,v)return{x0,low+(top-low)*v,z0+(z1-z0)*u}end,{-1,0,0},z1-z0,top-low,true)
  edged(function(u,v)return{x1,low+(top-low)*v,z0+(z1-z0)*u}end,{1,0,0},z1-z0,top-low,true)
  local u,v=tex(pr.legPigment[1],pr.legPigment[2]);local w=pr.legWidth
  for _,x in ipairs{x0,x1-w}do for _,z in ipairs{z0,z1-w}do box(ctx,list,x,x+w,z,z+w,g,low,u,v,du,dv)end end
  if p.closedUnderside then quad(ctx,list,{{x0,low,z0},{x1,low,z0},{x1,low,z1},{x0,low,z1}},{0,-1,0},du,dv)end
  return{seatProjection=true,supportCount=4}
 end
 -- Existing thin back silhouette retained; its upper panel owns only back art.
 local bottom=g+p.seatHeight
 edged(function(u,v)return{x0,bottom+(top-bottom)*v,z0+(z1-z0)*u}end,{-1,0,0},z1-z0,top-bottom)
 edged(function(u,v)return{x1,bottom+(top-bottom)*v,z0+(z1-z0)*u}end,{1,0,0},z1-z0,top-bottom)
 edged(function(u,v)return{x0+(x1-x0)*u,top,z0+(z1-z0)*v}end,{0,1,0},x1-x0,z1-z0)
 edged(function(u,v)return{x0+(x1-x0)*u,bottom+(top-bottom)*v,z0}end,{0,0,-1},x1-x0,top-bottom)
 edged(function(u,v)return{x0+(x1-x0)*u,bottom+(top-bottom)*v,z1}end,{0,0,1},x1-x0,top-bottom)
 -- Back terminates on the cushion; only the four seat supports reach ground.
 if p.closedUnderside then quad(ctx,list,{{x0,bottom,z0},{x1,bottom,z0},{x1,bottom,z1},{x0,bottom,z1}},{0,-1,0},du,dv)end
 return{seatProjection=true,back=true}
end
-- An admitted source rectangle is split at atlas-cell seams, then mapped once.
local function mappedSurface(ctx,list,ox,oz,rect,xyz,n)
 local x0,y0,x1,y1=rect[1],rect[2],rect[3],rect[4];local xs={x0};local ys={y0}
 for x=math.floor(x0/16)+1,math.ceil(x1/16)-1 do xs[#xs+1]=x*16 end;xs[#xs+1]=x1
 for y=math.floor(y0/16)+1,math.ceil(y1/16)-1 do ys[#ys+1]=y*16 end;ys[#ys+1]=y1
 for j=1,#ys-1 do for i=1,#xs-1 do
  local a,b,c,d=xs[i],xs[i+1],ys[j],ys[j+1];local cx,cy=math.floor((a+b)/32),math.floor((c+d)/32);local cell=assert(ctx:at(ox+cx,oz+cy));local r=assert(ctx.env.underRect(cell.mid));local f=ctx:newVfn();local vs={};local pts={}
  for k,q in ipairs{{a,c},{b,c},{b,d},{a,d}}do local x,y,z=xyz((q[1]-x0)/(x1-x0),(q[2]-y0)/(y1-y0));pts[k]={x,y,z};vs[k]=f(x,y,z,r[1]+(r[3]-r[1])*(q[1]-cx*16)/16,r[2]+(r[4]-r[2])*(q[2]-cy*16)/16,n[1],n[2],n[3])end
  local A,B,C=pts[1],pts[2],pts[3];local ux,uy,uz=B[1]-A[1],B[2]-A[2],B[3]-A[3];local vx,vy,vz=C[1]-A[1],C[2]-A[2],C[3]-A[3]
  if (uy*vz-uz*vy)*n[1]+(uz*vx-ux*vz)*n[2]+(ux*vy-uy*vx)*n[3]<0 then vs={vs[1],vs[4],vs[3],vs[2]}end
  for _,k in ipairs{1,2,3,1,3,4}do list[#list+1]=vs[k]end
 end end
end
rugFloor=function(ctx,list,x,z,g,source)
 -- The actual native house atlas lacks an unoccluded rug-centre tile. Continue
 -- the eight-pixel interior repeat from its witnessed border tile, excluding trim.
 for j=0,1 do mappedSurface(ctx,list,source.cell[1],source.cell[2],source.rect,function(u,v)return x+u,g+.001,z+j*.5+v*.5 end,{0,1,0})end
end
local function nativeCompositeTop(ctx,list,over,ox,oz,rect,x0,x1,z0,z1,y)
 local atlas=assert(ctx.env.atlas);local rectangles={};local previous={}
 for sy=rect[2],rect[4]-1 do
  local runs={};local sx=rect[1]
  local function pixel(x)
   local cx,cy=math.floor(x/16),math.floor(sy/16);local cell=assert(ctx:at(ox+cx,oz+cy));local px,py=x-cx*16,sy-cy*16;local i=py*16+px+1
   local u=assert(atlas.texels(cell.mid,'under'));local o=atlas.texels(cell.mid,'over');local layer=o and o[i]and o[i]>=0 and'over'or'under';local colour=layer=='over'and o[i]or u[i]
   local r=assert((layer=='over'and ctx.env.overRect or ctx.env.underRect)(cell.mid));return colour,r[1]+(r[3]-r[1])*(px+.5)/16,r[2]+(r[4]-r[2])*(py+.5)/16,layer
  end
  while sx<rect[3]do local colour,u,v,layer=pixel(sx);local ex=sx+1;while ex<rect[3]do local c,_,__,l=pixel(ex);if c~=colour or l~=layer then break end;ex=ex+1 end
   local key=sx..':'..ex..':'..colour..':'..layer;local old=previous[key]
   if old then old.y1=sy+1;runs[key]=old else local q={x0=sx,x1=ex,y0=sy,y1=sy+1,u=u,v=v,layer=layer};rectangles[#rectangles+1]=q;runs[key]=q end;sx=ex
  end;previous=runs
 end
 for _,q in ipairs(rectangles)do
  local xa=x0+(x1-x0)*(q.x0-rect[1])/(rect[3]-rect[1]);local xb=x0+(x1-x0)*(q.x1-rect[1])/(rect[3]-rect[1]);local za=z0+(z1-z0)*(q.y0-rect[2])/(rect[4]-rect[2]);local zb=z0+(z1-z0)*(q.y1-rect[2])/(rect[4]-rect[2])
  quad(ctx,q.layer=='over'and assert(over,'native shelf over buffer')or list,{{xa,y,za},{xb,y,za},{xb,y,zb},{xa,y,zb}},{0,1,0},q.u,q.v)
 end
end
local function upstairsShelf(ctx,s,p)
 local pr
 if p.nativeShelfRuns then for _,run in ipairs(p.nativeShelfRuns)do if math.abs(run.physical[1]-s.x0)<.04 and math.abs(run.physical[2]-s.x1)<.04 then pr=run;break end end;assert(pr,'native shelf run was not admitted')
 else pr=p.projection.roomSurfaces[ctx.mapId]end
 local ox,oz=pr.sourceOrigin[1],pr.sourceOrigin[2];local list=s.under
 local x0,x1,z0,z1=s.x0,s.x1,s.z0+(s.lift or 0),s.z1+(s.lift or 0);local g=(s.g or 0)+(s.lift or 0);local h=pr.height or s.h;local top=g+h
 if pr.physical then x0,x1,z0,z1=pr.physical[1],pr.physical[2],pr.physical[3],pr.physical[4]end
 if p.nativeShelfRuns then nativeCompositeTop(ctx,list,s.over,ox,oz,pr.topRect,x0,x1,z0,z1,top)
 else mappedSurface(ctx,list,ox,oz,pr.topRect,function(u,v)return x0+(x1-x0)*u,top,z0+(z1-z0)*v end,{0,1,0})end
 mappedSurface(ctx,list,ox,oz,pr.frontRect,function(u,v)return x0+(x1-x0)*u,top-h*v,z1 end,{0,0,1})
 local u,v=uv(ctx,ox+pr.panelPigment[1]/16,oz+pr.panelPigment[2]/16);local du,dv=uv(ctx,ox+pr.framePigment[1]/16,oz+pr.framePigment[2]/16)
 -- Unseen sides are housing; the books and floor do not continue around them.
 for _,a in ipairs{{x0,-1},{x1,1}}do
  quad(ctx,list,{{a[1],g,z0},{a[1],g,z1},{a[1],top,z1},{a[1],top,z0}},{a[2],0,0},du,dv)
  quad(ctx,list,{{a[1]+a[2]*.001,g+.0625,z0+.0625},{a[1]+a[2]*.001,g+.0625,z1-.0625},{a[1]+a[2]*.001,top-.0625,z1-.0625},{a[1]+a[2]*.001,top-.0625,z0+.0625}},{a[2],0,0},u,v)
 end
 quad(ctx,list,{{x0,g,z0},{x1,g,z0},{x1,top,z0},{x0,top,z0}},{0,0,-1},du,dv)
 quad(ctx,list,{{x0,g,z0},{x1,g,z0},{x1,g,z1},{x0,g,z1}},{0,-1,0},du,dv)
 return {upstairsShelf=true}
end
-- The Day Care's stool is a complete tufted cap, a shallow skirt and short
-- supports. Its top source includes two clipped north corners, never rug.
-- This path is selected only by the exact-room/native-art profile.
local function lowStool(ctx,s,p)
 local pr=p.projection.lowStool;local c=s.nativeSeat;local list=s.under;local g=s.g or 0
 if p.rugSource then rugFloor(ctx,list,c.x,c.y,g,p.rugSource)end
 local x0=c.x+.5-pr.width/2;local x1=x0+pr.width;local z0=c.y+.5-pr.depth/2;local z1=z0+pr.depth
 local top=g+p.seatHeight;local low=top-pr.seatThickness;local tr=pr.topRect;local cut=pr.cornerInsetPx
 local dx=pr.width*cut/(tr[3]-tr[1]);local dz=pr.depth*cut/(tr[4]-tr[2])
 mappedSurface(ctx,list,c.x,c.y,{tr[1]+cut,tr[2],tr[3]-cut,tr[2]+cut},function(u,v)return x0+dx+(pr.width-2*dx)*u,top,z0+dz*v end,{0,1,0})
 mappedSurface(ctx,list,c.x,c.y,{tr[1],tr[2]+cut,tr[3],tr[4]},function(u,v)return x0+pr.width*u,top,z0+dz+(pr.depth-dz)*v end,{0,1,0})
 local du,dv=uv(ctx,c.x+pr.framePigment[1]/16,c.y+pr.framePigment[2]/16)
 local lu,lv=uv(ctx,c.x+pr.legPigment[1]/16,c.y+pr.legPigment[2]/16)
 local outline={{x0+dx,z0},{x1-dx,z0},{x1-dx,z0+dz},{x1,z0+dz},{x1,z1},{x0,z1},{x0,z0+dz},{x0+dx,z0+dz}}
 for i,a in ipairs(outline)do local b=outline[i%#outline+1];local vx,vz=b[1]-a[1],b[2]-a[2];local len=math.sqrt(vx*vx+vz*vz)
  mappedSurface(ctx,list,c.x,c.y,pr.apronRect,function(u,v)return a[1]+vx*u,top-pr.seatThickness*v,a[2]+vz*u end,{vz/len,0,-vx/len})
 end
 local w=pr.legWidth;local inset=dx
 for _,x in ipairs{x0+inset,x1-inset-w}do for _,z in ipairs{z0+dz,z1-w}do box(ctx,list,x,x+w,z,z+w,g,low,lu,lv,du,dv)end end
 if p.closedUnderside then
  quad(ctx,list,{{x0+dx,low,z0},{x1-dx,low,z0},{x1-dx,low,z0+dz},{x0+dx,low,z0+dz}},{0,-1,0},du,dv)
  quad(ctx,list,{{x0,low,z0+dz},{x1,low,z0+dz},{x1,low,z1},{x0,low,z1}},{0,-1,0},du,dv)
 end
 return{lowStool=true,supportCount=4,topSource=tr,apronSource=pr.apronRect}
end
-- Safari native clipped stool. Original cap rows3..13; no floor or shadow.
local function condoStool(ctx,s,p)
 -- Native692: orange oval0..8, apron8..11, short pedestal/foot11..16.
 -- The projected ellipse unfolds to a round cap; hidden rear repeats casing.
 local c=s.nativeSeat;local L=s.under;local g=s.g or 0;local top=g+p.seatHeight
 local cx,cz=c.x+.5,c.y+.5;local r=.375;local low=top-.07
 local function pigment(x,y)return uv(ctx,c.x+x/16,c.y+y/16)end
 local edgeU,edgeV=pigment(8.5,8.5);local sideU,sideV=pigment(8.5,9.5)
 local stemU,stemV=pigment(8.5,12.5);local footU,footV=pigment(8.5,13.5)
 local f=ctx:newVfn();local function tri(a,b,d)for _,v in ipairs{a,b,d}do L[#L+1]=v end end
 local function vertex(x,y,z,px,py,nx,ny,nz)local u,v=pigment(px,py);return f(x,y,z,u,v,nx,ny,nz)end
 for i=0,15 do
  local a,b=i*math.pi/8,(i+1)*math.pi/8;local ax,az,bx,bz=math.cos(a),math.sin(a),math.cos(b),math.sin(b)
  local nx,nz=math.cos((a+b)/2),math.sin((a+b)/2)
  -- Outer ellipse corners contain floor. Keep sampling inside the witnessed
  -- orange/cream cap and continue its dark outline around a separate rim.
  local ri=r-.018
  tri(vertex(cx,top,cz,8,4,0,1,0),vertex(cx+ri*bx,top,cz+ri*bz,8+5*bx,4+3*bz,0,1,0),vertex(cx+ri*ax,top,cz+ri*az,8+5*ax,4+3*az,0,1,0))
  quad(ctx,L,{{cx+r*ax,top,cz+r*az},{cx+r*bx,top,cz+r*bz},{cx+ri*bx,top,cz+ri*bz},{cx+ri*ax,top,cz+ri*az}},{0,1,0},edgeU,edgeV)
  for _,band in ipairs{{low,low+.018,edgeU,edgeV},{low+.018,top-.018,sideU,sideV},{top-.018,top,edgeU,edgeV}}do
   quad(ctx,L,{{cx+r*ax,band[1],cz+r*az},{cx+r*bx,band[1],cz+r*bz},{cx+r*bx,band[2],cz+r*bz},{cx+r*ax,band[2],cz+r*az}},{nx,0,nz},band[3],band[4])
  end
  -- Compact single pedestal and flared foot, not four orange table legs.
  for _,band in ipairs{{g,g+.04,.23,.23,edgeU,edgeV},{g+.04,g+.09,.23,.11,footU,footV},{g+.09,low,.10,.10,stemU,stemV}}do
   quad(ctx,L,{{cx+band[3]*ax,band[1],cz+band[3]*az},{cx+band[3]*bx,band[1],cz+band[3]*bz},{cx+band[4]*bx,band[2],cz+band[4]*bz},{cx+band[4]*ax,band[2],cz+band[4]*az}},{nx,0,nz},band[5],band[6])
  end
  quad(ctx,L,{{cx,low,cz},{cx,low,cz},{cx+r*bx,low,cz+r*bz},{cx+r*ax,low,cz+r*az}},{0,-1,0},edgeU,edgeV)
 end
 return{condoStool=true,supportCount=1,topSource={2,0,14,8},pedestalSource={4,11,12,16}}
end
local function safariStool(ctx,s,p)
 local c=s.nativeSeat;local L=s.under;local g=s.g or 0;local top=g+p.seatHeight;local low=top-.07
 local rows={{3,4,12},{4,3,13},{5,2,14},{6,1,15},{7,1,15},{8,1,15},{9,1,15},{10,1,15},{11,1,15},{12,2,14}}
 local function xy(x,y)return c.x+.5+(x-8)/16,c.y+.5+(y-8)/16 end
 for _,r in ipairs(rows)do
  local x0,z0=xy(r[2],r[1]);local x1,z1=xy(r[3],r[1]+1)
  mappedSurface(ctx,L,c.x,c.y,{r[2],r[1],r[3],r[1]+1},function(u,v)return x0+(x1-x0)*u,top,z0+(z1-z0)*v end,{0,1,0})
 end
 local outline={{4,3},{12,3},{12,4},{13,4},{13,5},{14,5},{14,6},{15,6},{15,12},{14,12},{14,13},{2,13},{2,12},{1,12},{1,6},{2,6},{2,5},{3,5},{3,4},{4,4}}
 local du,dv=uv(ctx,c.x+4.5/16,c.y+3.5/16);local u,v=uv(ctx,c.x+4.5/16,c.y+13.5/16)
 for i,a in ipairs(outline)do local b=outline[i%#outline+1];local x,z=xy(a[1],a[2]);local X,Z=xy(b[1],b[2]);local dx,dz=X-x,Z-z;local len=math.sqrt(dx*dx+dz*dz)
  quad(ctx,L,{{x,low,z},{X,low,Z},{X,top,Z},{x,top,z}},{dz/len,0,-dx/len},du,dv)
  local ox,oz=.001*dz/len,-.001*dx/len
  quad(ctx,L,{{x+ox,low+.012,z+oz},{X+ox,low+.012,Z+oz},{X+ox,top-.018,Z+oz},{x+ox,top-.018,z+oz}},{dz/len,0,-dx/len},u,v)
  quad(ctx,L,{{c.x+.5,low,c.y+.5},{c.x+.5,low,c.y+.5},{X,low,Z},{x,low,z}},{0,-1,0},du,dv)
 end
 for _,x in ipairs{c.x+.20,c.x+.68}do for _,z in ipairs{c.y+.31,c.y+.65}do box(ctx,L,x,x+.12,z,z+.12,g,low,u,v,du,dv)end end

 return{safariStool=true,supportCount=4}
end
local function upstairsStool(ctx,s,p)
 local pr=p.projection.upstairsStool;local c=s.nativeStool;local list=s.under;local x0=c.x+.5-pr.width/2;local x1=x0+pr.width;local z0=c.y+.5-pr.depth/2;local z1=z0+pr.depth;local g=s.g or 0;local top=g+s.h;local low=top-.09
 mappedSurface(ctx,list,c.x,c.y,pr.topRect,function(u,v)return x0+(x1-x0)*u,top,z0+(z1-z0)*v end,{0,1,0})
 local u,v=uv(ctx,c.x+pr.legPigment[1]/16,c.y+pr.legPigment[2]/16);local du,dv=uv(ctx,c.x+pr.framePigment[1]/16,c.y+pr.framePigment[2]/16)
 for _,a in ipairs{{x0,x1,z1,z1,0,0,1},{x1,x0,z0,z0,0,0,-1},{x0,x0,z0,z1,-1,0,0},{x1,x1,z1,z0,1,0,0}}do
  mappedSurface(ctx,list,c.x,c.y,pr.apronRect,function(f,t)return a[1]+(a[2]-a[1])*f,top-(top-low)*t,a[3]+(a[4]-a[3])*f end,{a[5],a[6],a[7]})
 end
 for _,x in ipairs{x0,x1-.0625}do for _,z in ipairs{z0,z1-.0625}do box(ctx,list,x,x+.0625,z,z+.0625,g,low,u,v,du,dv)end end
 quad(ctx,list,{{x0,low,z0},{x1,low,z0},{x1,low,z1},{x0,low,z1}},{0,-1,0},du,dv)
 return {upstairsStool=true,supportCount=4}
end
local function centerSofa(ctx,s,p)
 -- Native east-side back is drawn as a narrow X projection. Unfold that
 -- strip vertically; never stretch the complete cushion/feet onto the back.
 if s.tag~='seat' then return {nativeSofa=true,backOwnedBySeat=true} end
 local pr=p.projection.nativeSofa;local ox,oz=pr.sourceOrigin[1],pr.sourceOrigin[2]
 local x0,x1,z0,z1=pr.physical[1],pr.physical[2],pr.physical[3],pr.physical[4]
 local list=s.under;local g=s.g or 0;local sh=g+p.seatHeight;local bh=g+p.backHeight;local low=sh-.09
 local pu,pv=uv(ctx,ox+pr.panelPigment[1]/16,oz+pr.panelPigment[2]/16)
 local du,dv=uv(ctx,ox+pr.framePigment[1]/16,oz+pr.framePigment[2]/16)
 local hu,hv=uv(ctx,ox+pr.highlightPigment[1]/16,oz+pr.highlightPigment[2]/16)
 local backX=x1-.125;local arm=.125;local seatZ0,seatZ1=z0+arm,z1-arm
 -- Horizontal cushion owns only its blue native panel. The painted dark
 -- footprint belongs to the floor/support boundary, not another cushion.
 mappedSurface(ctx,list,ox,oz,pr.cushionRect,function(u,v)return x0+(backX-x0)*u,sh,seatZ0+(seatZ1-seatZ0)*v end,{0,1,0})
 box(ctx,list,x0,backX,seatZ0,seatZ1,low,sh,pu,pv,du,dv)
 -- Short open supports stay within the native footprint.
 for _,x in ipairs{x0+.0625,backX-.125}do for _,z in ipairs{z0+.0625,z1-.125}do box(ctx,list,x,x+.0625,z,z+.0625,g,low,du,dv,du,dv)end end
 -- East back panel, with a narrow native dark rim and pale blue cap.
 box(ctx,list,backX,x1,z0,z1,low,bh,du,dv,du,dv)
 mappedSurface(ctx,list,ox,oz,pr.backRect,function(u,v)return backX-.001,sh+(bh-sh)*u,z0+(z1-z0)*v end,{-1,0,0})
 quad(ctx,list,{{backX,bh,z0},{x1,bh,z0},{x1,bh,z1},{backX,bh,z1}},{0,1,0},du,dv)
 quad(ctx,list,{{backX+.015625,bh+.0005,z0+.03125},{x1-.015625,bh+.0005,z0+.03125},{x1-.015625,bh+.0005,z1-.03125},{backX+.015625,bh+.0005,z1-.03125}},{0,1,0},hu,hv)
 quad(ctx,list,{{x1+.001,sh,z0+.03125},{x1+.001,sh,z1-.03125},{x1+.001,bh-.03125,z1-.03125},{x1+.001,bh-.03125,z0+.03125}},{1,0,0},pu,pv)
 -- Native top and bottom arm bands become the two short horizontal arms.
 for _,a in ipairs{{z0,pr.northArmRect},{z1-arm,pr.southArmRect}}do
  local z=a[1];local ah=sh+.10
  box(ctx,list,x0,backX,z,z+arm,low,ah,pu,pv,du,dv)
  mappedSurface(ctx,list,ox,oz,a[2],function(u,v)return x0+(backX-x0)*u,ah,z+arm*v end,{0,1,0})
 end
 return {nativeSofa=true,supportCount=4,sourceBackUnfolded=true}
end
function H.piece(ctx,R,s,p)
 if s.nativeSeat and p.projection and p.projection.condoStool then return condoStool(ctx,s,p)end
 if s.nativeSeat and p.projection and p.projection.safariStool then return safariStool(ctx,s,p)end
 if s.nativeSeat and p.projection and p.projection.lowStool then return lowStool(ctx,s,p)end
 if s.nativeSofa and p.projection and p.projection.nativeSofa then return centerSofa(ctx,s,p)end
 if s.tag=='bookshelf' and p.museumBookcase then
  return ctx.env.require('mesh/interiors/props/MuseumBookcases').emitBay(ctx,s)
 end
 if s.tag=='bookshelf'and p.nativeShelfRuns then return upstairsShelf(ctx,s,p)end
 if s.tag=='bookshelf' and p.projection and p.projection.roomSurfaces and p.projection.roomSurfaces[ctx.mapId] then return upstairsShelf(ctx,s,p)end
 if s.nativeStool and p.projection and p.projection.upstairsStool then return upstairsStool(ctx,s,p)end
 if s.nativeSeat and p.projection then
  for _,turn in ipairs(p.projection.turns or{})do if turn.mid==s.nativeSeat.mid then
   local original=s.under;local q={};for k,v in pairs(p)do q[k]=v end;q.rugSource=nil
   local cx,cz=s.nativeSeat.x+.5,s.nativeSeat.y+.5;local co,si=math.cos(turn.yaw),math.sin(turn.yaw)
   -- Transform when a vertex is created. Quads share their corner tables
   -- between both triangles; mutating the triangle list rotates some corners
   -- twice and tears otherwise closed faces. The host also sees posed bounds.
   local posed=setmetatable({}, {__index=ctx})
   function posed:newVfn()
    local vertex=ctx:newVfn()
    return function(x,y,z,u,v,nx,ny,nz)
     x,z=(x-cx)*turn.scale,(z-cz)*turn.scale
     return vertex(cx+co*x-si*z,y,cz+si*x+co*z,u,v,co*nx-si*nz,ny,si*nx+co*nz)
    end
   end
   local result=seatPiece(posed,s,q)
   if p.rugSource and s.tag=='seat'then rugFloor(ctx,original,s.nativeSeat.x,s.nativeSeat.y,s.g or 0,p.rugSource)end
   result.nativeTurn=turn.yaw;return result
  end end
  return seatPiece(ctx,s,p)
 end
 if s.furnitureTable and p.openLegs and s.nativeX then return tablePiece(ctx,s,p) end
 local under=s.under;local before=#under+1;local overStart=s.over and #s.over+1
 local result=R.piece(ctx,s)
 local ground=s.g
 if ground==nil then local c=ctx:at(math.floor(s.x0),math.floor(s.z1-1e-6));ground=c and c.hgt or 0 end
 local base=ground+(s.lift or 0);local bottom=base
 if s.furnitureTable and p.openLegs then
  bottom=base+s.h-p.apronThickness
  clipBelow(under,before,bottom)
  if s.over then clipBelow(s.over,overStart,bottom)end
  local x=math.floor(s.x0);local z=math.floor(s.z1)-2
  -- Native table legs are yellow pixels(3,29); dark adjoining outline(2,29).
  local u,v=uv(ctx,x+3.5/16,z+29.5/16);local du,dv=uv(ctx,x+2.5/16,z+29.5/16)
  local w,i=p.legWidth,p.legInset
  for _,xx in ipairs({s.x0+i,s.x1-i-w})do for _,zz in ipairs({s.z0+i,s.z1-i-w})do box(ctx,under,xx,xx+w,zz,zz+w,base,bottom,u,v,du,dv)end end
 end
 if p.closedUnderside then
  -- Original native dark front/edge pigment reused on inferred hidden underside.
  local u,v=uv(ctx,s.x0+1/32,s.z1-1/32)
  -- Relief moves lifted pieces up AND south; the closing underside must follow.
  local southLift=ctx.mapId=='FR_PLAYERS_HOUSE_2F' and(s.lift or 0)or 0
  quad(ctx,under,{{s.x0,bottom,s.z0+southLift},{s.x1,bottom,s.z0+southLift},{s.x1,bottom,s.z1+southLift},{s.x0,bottom,s.z1+southLift}},{0,-1,0},u,v)
 end
 return result
end
-- Cabin bed: the native pillow stays horizontal, separate from its rear frame.
function H.nativeBed(ctx,k,p,L)
 local b=p.nativeBed;local ox,oz=b.sourceOrigin[1],b.sourceOrigin[2]
 local x0,x1,z0,z1=b.physical[1],b.physical[2],b.physical[3],b.physical[4]
 local g=k.g;local top,low=g+b.mattressTop,g+b.mattressBottom
 local function pigment(q)return uv(ctx,ox+q[1]/16,oz+q[2]/16)end
 local du,dv=pigment(b.edgePigment);local su,sv=pigment(b.sheetPigment);local wu,wv=pigment(b.woodPigment)
 local function solid(a,c,d,e,lo,hi,u,v)
  box(ctx,L,a,c,d,e,lo,hi,u,v,u,v)
  quad(ctx,L,{{a,hi,d},{c,hi,d},{c,hi,e},{a,hi,e}},{0,1,0},u,v)
 end
 -- Low wooden rail and four short feet; no painted shadow left on the floor.
 solid(x0,x1,z0,z1,g+b.frameBottom,low,wu,wv)
 for _,x in ipairs{x0+.04,x1-.14}do for _,z in ipairs{z0+.04,z1-.14}do solid(x,x+.10,z,z+.10,g,g+b.frameBottom,wu,wv)end end
 solid(x0,x1,z0,z1,low,top,su,sv)
 -- Small rear rail, not a full-height upholstered backrest or side arms.
 local hu,hv=su,sv;if b.headPigment then hu,hv=pigment(b.headPigment)end
 solid(x0,x1,z0,z0+.07,low,g+b.headTop,hu,hv)
 solid(x0,x1,z0,z0+.07,g+b.headTop-.025,g+b.headTop,du,dv)
 local pillowEnd=z0+.48
 if b.composite then nativeCompositeTop(ctx,L,ctx:buffer('over'),ox,oz,b.blanketRect,x0,x1,pillowEnd,z1,top+.0005)
 else mappedSurface(ctx,L,ox,oz,b.blanketRect,function(u,v)return x0+(x1-x0)*u,top+.0005,pillowEnd+(z1-pillowEnd)*v end,{0,1,0})end
 -- Native pillow panel is its own short raised horizontal piece.
 local px0,px1=x0+.12,x1-.12;local pz0,pz1=z0+.10,pillowEnd-.04
 local pu,pv=pigment(b.pillowPigment)
 solid(px0,px1,pz0,pz1,top,g+b.pillowTop,pu,pv)
 if b.composite then nativeCompositeTop(ctx,L,ctx:buffer('over'),ox,oz,b.pillowRect,px0,px1,pz0,pz1,g+b.pillowTop+.0005)
 else mappedSurface(ctx,L,ox,oz,b.pillowRect,function(u,v)return px0+(px1-px0)*u,g+b.pillowTop+.0005,pz0+(pz1-pz0)*v end,{0,1,0})end
 mappedSurface(ctx,L,ox,oz,b.frontRect,function(u,v)return x0+(x1-x0)*u,low-(low-g-b.frameBottom)*v,z1+.0005 end,{0,0,1})
 quad(ctx,L,{{x0,g+b.frameBottom,z0},{x1,g+b.frameBottom,z0},{x1,g+b.frameBottom,z1},{x0,g+b.frameBottom,z1}},{0,-1,0},du,dv)
end
H._clipBelow=clipBelow
return H

