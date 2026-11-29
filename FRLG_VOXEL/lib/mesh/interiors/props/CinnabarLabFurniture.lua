local M={}

local function topFace(a,x,z,X,Z,h,pigment)
 a.face({{x,h,z},{x,h,Z},{X,h,Z},{X,h,z}},{0,1,0},pigment)
end

-- A clean rectangle within one native tile. Keep its texel frequency while
-- stretching only across the direction in which the material is constant.
local function topSwatch(ctx,a,sx,sy,width,rows,x,z,X,Z,h)
 local cell=ctx:at(math.floor(sx/16),math.floor(sy/16))
 local over=ctx.env.atlas.texels(cell.mid,'over')
 local function overAt(col,row)
  if not over then return false end
  local v=over[(row%16)*16+col%16+1]
  return v~=nil and v>=0
 end
 local fromOver=overAt(sx,sy)
 for row=sy,sy+rows-1 do for col=sx,sx+width-1 do
  if overAt(col,row)~=fromOver then
   a.mapped({sx,sy,sx+width,sy+rows},function(u,v)return{x+u*(X-x),h,z+v*(Z-z)}end,{0,1,0})
   return
  end
 end end
 local rect=(fromOver and ctx.env.overRect or ctx.env.underRect)(cell.mid)
 local uStep,vStep=(rect[3]-rect[1])/16,(rect[4]-rect[2])/16
 local u,v=rect[1]+(sx%16+.001)*uStep,rect[2]+(sy%16+.001)*vStep
 local U,V=u+(width-.002)*uStep,v+(rows-.002)*vStep
 local buffer=ctx:buffer(fromOver and 'over' or 'opaque')
 local vertex=ctx:newVfn()
 local function add(px,pz,tu,tv)buffer[#buffer+1]=vertex(px,h,pz,tu,tv,0,1,0)end
 add(x,z,u,v);add(x,Z,u,V);add(X,Z,U,V)
 add(x,z,u,v);add(X,Z,U,V);add(X,z,U,v)
end

local function edgeCourse(a,x,z,X,Z,lo,hi,pigment)
 a.face({{x,lo,z},{X,lo,z},{X,hi,z},{x,hi,z}},{0,0,-1},pigment)
 a.face({{x,lo,Z},{X,lo,Z},{X,hi,Z},{x,hi,Z}},{0,0,1},pigment)
 a.face({{x,lo,z},{x,lo,Z},{x,hi,Z},{x,hi,z}},{-1,0,0},pigment)
 a.face({{X,lo,z},{X,lo,Z},{X,hi,Z},{X,hi,z}},{1,0,0},pigment)
end

local function experimentTable(ctx,a,x,z,X,Z,hi,topRows,checked)
 local donor=a.donor
 local pixel=1/16
 local outline=donor(32,74)
 local rail=checked and donor(129,71) or donor(33,64)
 local rightRail=checked and donor(142,71) or rail
 local paleEdge=checked and donor(130,112) or donor(36,72)
 local lowerEdge=checked and outline or donor(36,73)
 local rimWidth=checked and pixel or 2*pixel
 local rearZ=z+(Z-z)/topRows
 local coreZ=checked and z+2*(Z-z)/topRows or rearZ
 local left,right=x+pixel+rimWidth,X-pixel-rimWidth
 topFace(a,x,z,X,rearZ,hi,donor(33,60))
 topFace(a,x,rearZ,x+pixel,Z,hi,outline)
 topFace(a,X-pixel,rearZ,X,Z,hi,outline)
 topFace(a,x+pixel,rearZ,left,Z,hi,rail)
 topFace(a,right,rearZ,X-pixel,Z,hi,rightRail)
 if checked then topFace(a,left,rearZ,right,coreZ,hi,donor(130,70))end
 local remaining=topRows-(checked and 2 or 1)
 local swatchX,swatchY,swatchW,swatchH
 if checked then swatchX,swatchY,swatchW,swatchH=130,81,12,8
 else swatchX,swatchY,swatchW,swatchH=36,65,1,6 end
 local dz=(Z-coreZ)/remaining
 for first=0,remaining-1,swatchH do
  local count=math.min(swatchH,remaining-first)
  topSwatch(ctx,a,swatchX,swatchY,swatchW,count,left,coreZ+dz*first,right,coreZ+dz*(first+count),hi)
 end
 local lo=hi-(checked and 2 or 3)*pixel
 edgeCourse(a,x,z,X,Z,hi-pixel,hi,paleEdge)
 if not checked then edgeCourse(a,x,z,X,Z,lo+pixel,hi-pixel,lowerEdge)end
 edgeCourse(a,x,z,X,Z,lo,lo+pixel,outline)
 a.face({{x,lo,z},{X,lo,z},{X,lo,Z},{x,lo,Z}},{0,-1,0},outline)
 local legW=4*pixel
 local metal=checked and donor(114,116) or donor(34,76)
 for _,xx in ipairs{x+pixel,X-pixel-legW}do for _,zz in ipairs{z+pixel,Z-pixel-legW}do
  a.box(xx,zz,xx+legW,zz+legW,a.g,lo,outline)
  local inset=.055
  a.face({{xx+inset,a.g+.035,zz-.001},{xx+legW-inset,a.g+.035,zz-.001},{xx+legW-inset,lo,zz-.001},{xx+inset,lo,zz-.001}},{0,0,-1},metal)
  a.face({{xx+inset,a.g+.035,zz+legW+.001},{xx+legW-inset,a.g+.035,zz+legW+.001},{xx+legW-inset,lo,zz+legW+.001},{xx+inset,lo,zz+legW+.001}},{0,0,1},metal)
  a.face({{xx-.001,a.g+.035,zz+inset},{xx-.001,a.g+.035,zz+legW-inset},{xx-.001,lo,zz+legW-inset},{xx-.001,lo,zz+inset}},{-1,0,0},metal)
  a.face({{xx+legW+.001,a.g+.035,zz+inset},{xx+legW+.001,a.g+.035,zz+legW-inset},{xx+legW+.001,lo,zz+legW-inset},{xx+legW+.001,lo,zz+inset}},{1,0,0},metal)
 end end
end

local function experimentSeat(a,r,cx,cz,hi)
 local shell=a.donor(r[1]+7,r[2]+4)
 local light=a.donor(r[1]+4,r[2]+4)
 local dark=a.donor(r[1]+2,r[2]+4)
 local backEdge=a.donor(r[1]+7,r[2])
 local lip=a.donor(r[1]+6,r[2]+9)
 local radius=6/16 -- 12 px across the source, including the outline
 for i=0,11 do
  local t,T=i*math.pi/6,(i+1)*math.pi/6
  local function at(angle,fraction,y)return{cx+radius*fraction*math.cos(angle),y,cz+radius*fraction*math.sin(angle)}end
  local function band(inner,outer,pigment)
   a.face({at(t,inner,hi),at(T,inner,hi),at(T,outer,hi),at(t,outer,hi)},{0,1,0},pigment)
  end
  local n={math.cos((t+T)/2),0,math.sin((t+T)/2)}
  a.face({{cx,hi,cz},at(t,.52,hi),at(T,.52,hi),{cx,hi,cz}},{0,1,0},shell)
  band(.52,.68,light);band(.68,.85,shell);band(.85,1,n[3]<-.1 and backEdge or dark)
  a.face({at(t,1,hi),at(T,1,hi),at(T,.96,hi-.075),at(t,.96,hi-.075)},n,lip)
  a.face({at(t,.96,hi-.075),at(T,.96,hi-.075),at(T,.83,hi-.11),at(t,.83,hi-.11)},n,dark)
  a.face({{cx,hi-.11,cz},at(t,.83,hi-.11),at(T,.83,hi-.11),{cx,hi-.11,cz}},{0,-1,0},dark)
 end
end

function M.emit(ctx,items,a)
 local face,box,mapped,donor,g=a.face,a.box,a.mapped,a.donor,a.g
 for _,p in ipairs(items)do if p.owner=='furniture'then
  local r,b=p.crop,p.bounds;local x,X,z,Z=b[1],b[2],b[3],b[4];local hi=g+p.height
  local frame=donor(r[1],p.split);local panel=donor(r[1]+3,p.split+1)
  if p.kind=='bench'or p.kind=='cushion'then
   local blue=donor(r[1]+6,r[2]+20);local dark=donor(r[1]+4,r[2]+12);local border=donor(r[1]+2,r[2]+18)
   if p.kind=='cushion'then blue=donor(r[1]+7,r[2]+7);dark=donor(r[1]+4,r[2]+11);border=donor(r[1]+1,r[2]+5)end
   if p.kind=='bench'and ctx.mapId:match('LOUNGE$')then blue=donor(7,84);dark=donor(3,106);border=donor(0,80)end
   box(x,z,X,Z,g+.09,hi,border);box(x+.025,z+.025,X-.025,Z-.025,g+.12,hi-.025,dark)
   face({{x+.03,hi+.001,z+.03},{X-.03,hi+.001,z+.03},{X-.03,hi+.001,Z-.03},{x+.03,hi+.001,Z-.03}},{0,1,0},blue)
   if p.kind=='bench'then
    for _,xx in ipairs{x-.002,X+.002}do face({{xx,g+.14,z+.03},{xx,g+.14,Z-.03},{xx,hi-.03,Z-.03},{xx,hi-.03,z+.03}},{xx<x and -1 or 1,0,0},dark)end
    for _,zz in ipairs{z-.002,Z+.002}do face({{x+.03,g+.14,zz},{X-.03,g+.14,zz},{X-.03,hi-.03,zz},{x+.03,hi-.03,zz}},{0,0,zz<z and -1 or 1},dark)end
   end
   for _,xx in ipairs{x+.10,X-.17}do for _,zz in ipairs{z+.1,Z-.17}do box(xx,zz,xx+.07,zz+.07,g,g+.12,border)end end
   if p.kind=='bench'then local a,b=x,x+.13;if x>7 then a,b=X-.13,X end;box(a,z,b,Z,hi-.03,hi+.32,border);box(a-.001,z+.04,b+.001,Z-.04,hi+.04,hi+.28,blue)
    for _,zz in ipairs{z,Z-.10}do box(x,zz,X,zz+.10,hi-.02,hi+.14,border);box(x+.025,zz+.025,X-.025,zz+.075,hi+.025,hi+.115,blue)end
    for _,zz in ipairs{z,Z-.10}do face({{x+.025,hi+.141,zz+.025},{X-.025,hi+.141,zz+.025},{X-.025,hi+.141,zz+.075},{x+.025,hi+.141,zz+.075}},{0,1,0},blue)end
   end
  elseif p.kind=='stool'then
   local cx,cz=(x+X)/2,(z+Z)/2;local radius=(X-x)/2;local seat=donor(r[1]+7,r[2]+4);local rim=donor(r[1]+2,r[2]+4)
   local gray=donor(r[1]+5,r[2]+12);local highlight=donor(r[1]+5,r[2]+1)
   box(cx-.065,cz-.065,cx+.065,cz+.065,g+.04,hi-.09,gray)
   local labSeat=ctx.mapId:match('EXPERIMENT_ROOM$') or ctx.mapId:match('RESEARCH_ROOM$')
   if labSeat then
    -- Round native metal foot, without the old square dark skirt/shadow.
    local footX,footY=48,80
    if ctx.mapId:match('RESEARCH_ROOM$') then footX,footY=r[1],r[2] end
    local metal=donor(footX+6,footY+13);local edge=donor(footX+4,footY+12)
    for i=0,11 do local t,T=i*math.pi/6,(i+1)*math.pi/6;local ax,az=cx+.17*math.cos(t),cz+.17*math.sin(t);local bx,bz=cx+.17*math.cos(T),cz+.17*math.sin(T)
     face({{cx,g+.045,cz},{ax,g+.045,az},{bx,g+.045,bz},{cx,g+.045,cz}},{0,1,0},metal)
     local iax,iaz=cx+.15*math.cos(t),cz+.15*math.sin(t);local ibx,ibz=cx+.15*math.cos(T),cz+.15*math.sin(T)
     face({{ax,g+.046,az},{bx,g+.046,bz},{ibx,g+.046,ibz},{iax,g+.046,iaz}},{0,1,0},edge)
     face({{ax,g,az},{bx,g,bz},{bx,g+.045,bz},{ax,g+.045,az}},{math.cos((t+T)/2),0,math.sin((t+T)/2)},edge)
    end
   else box(cx-.18,cz-.18,cx+.18,cz+.18,g,g+.045,rim)end
   if labSeat then experimentSeat(a,r,cx,cz,hi)else
   for i=0,7 do local t,T=i*math.pi/4,(i+1)*math.pi/4;local ax,az=cx+radius*math.cos(t),cz+radius*math.sin(t);local bx,bz=cx+radius*math.cos(T),cz+radius*math.sin(T)
    face({{cx,hi,cz},{ax,hi,az},{bx,hi,bz},{cx,hi,cz}},{0,1,0},seat)
    local iax,iaz=cx+(ax-cx)*.86,cz+(az-cz)*.86;local ibx,ibz=cx+(bx-cx)*.86,cz+(bz-cz)*.86
    face({{ax,hi+.001,az},{bx,hi+.001,bz},{ibx,hi+.001,ibz},{iax,hi+.001,iaz}},{0,1,0},highlight)
    face({{ax,hi-.09,az},{bx,hi-.09,bz},{bx,hi,bz},{ax,hi,az}},{math.cos((t+T)/2),0,math.sin((t+T)/2)},rim)
   end end
  elseif p.kind=='table'and ctx.mapId:match('EXPERIMENT_ROOM$')then
   if p.id=='workbench-0'then
    local join=(x+X)/2
    experimentTable(ctx,a,x,z,join,Z,hi,43,true)
    experimentTable(ctx,a,join,z,X,Z,hi,43,true)
   else
    experimentTable(ctx,a,x,z,X,Z,hi,p.id=='specimen-table'and 44 or 12,false)
   end
  else
   local lo=p.legs and hi-.10 or g
   box(x,z,X,Z,lo,hi,frame)
   box(x-.001,z+.025,X+.001,Z-.025,lo+.02,hi-.02,panel)
   if p.kind=='table'and(p.id:match('workbench')or p.id:match('monitor%-desk')or p.id=='rear-pc-desk'or(p.id=='specimen-table'and ctx.mapId:match('EXPERIMENT_ROOM$')))then
    -- Sample unobstructed native tabletop strip; exclude overlapping monitor/tower art.
    local sx,sy=r[1]+2,r[2]+12; if p.id:match('workbench')then sx,sy=r[1]+21,r[2]+8 elseif p.id=='rear-pc-desk'then sx,sy=r[1]+26,r[2]+12 end
    if p.id:match('monitor%-desk')then sx,sy=36,64 elseif p.id=='specimen-table'then sx,sy=184,84 end
    for yy=0,31 do
     local uv=donor(sx,sy+(yy%3))
     face({{x,hi+.002,z+(Z-z)*yy/32},{X,hi+.002,z+(Z-z)*yy/32},{X,hi+.002,z+(Z-z)*(yy+1)/32},{x,hi+.002,z+(Z-z)*(yy+1)/32}},{0,1,0},uv)
    end
   else mapped({r[1],r[2],r[3],p.split},function(u,v)return{x+u*(X-x),hi+.002,z+v*(Z-z)}end,{0,1,0})end
   mapped({r[1],p.split,r[3],r[4]},function(u,v)return{x+u*(X-x),hi-v*(hi-lo),Z+.003}end,{0,0,1})
   if p.legs then for _,xx in ipairs{x+.08,X-.20}do for _,zz in ipairs{z+.08,Z-.20}do box(xx,zz,xx+.12,zz+.12,g,lo,frame)end end end
  end
 end end
end
return M
