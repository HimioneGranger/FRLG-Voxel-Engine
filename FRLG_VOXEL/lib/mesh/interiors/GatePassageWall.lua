-- Exact Route5/Route6 gate family. Native cap0..5 is not standing height.
-- The north dark aperture is a passage, not a painted pair of door leaves.
local M={}
local function admitted(ctx)
 return ctx.mapId=='FR_ROUTE_5_SOUTH_ENTRANCE' or ctx.mapId=='FR_ROUTE_6_NORTH_ENTRANCE'
end
function M.paper(ctx,L,ax,az,bx,bz,g,y0,y1,s0,nx,ny,nz,column)
 local dx,dz=bx-ax,bz-az;local len=math.sqrt(dx*dx+dz*dz)
 if len<1e-9 or y1<=y0 then return end
 local last=s0+len;local k=math.floor(s0+1e-9)
 while k<last-1e-9 do
  local a,b=math.max(s0,k),math.min(last,k+1)
  local xa,za=ax+dx*(a-s0)/len,az+dz*(a-s0)/len
  local xb,zb=ax+dx*(b-s0)/len,az+dz*(b-s0)/len
  for _,rows in ipairs{{5,16},{16,24},{24,32}}do
   local first,final=rows[1],rows[2];local cy=math.floor(first/16)
   local top,bottom=g+ctx.WH*(32-first)/27,g+ctx.WH*(32-final)/27
   local lo,hi=math.max(y0,bottom),math.min(y1,top)
   if hi>lo+1e-9 then
    local cx=column or 2;local u,U=a-k,b-k
    -- Native lower wall is occluded by the long cream dividers at2 and6.
    -- Reconstruct only that backing from clean column1, not divider paint.
    if first>=24 and(column==nil or cx==2 or cx==6)then cx=1;u=8.5/16;U=u end
    local c=assert(ctx:at(cx,cy),'Gate wallpaper source missing')
    local r=ctx.env.underRect(c.mid)
    local v=first+(top-hi)/(top-bottom)*(final-first)-cy*16
    local V=first+(top-lo)/(top-bottom)*(final-first)-cy*16
    local uv=ctx.env.subRect(r,u,v/16,U,V/16)
    ctx:vquad(L,xa,za,xb,zb,lo,hi,uv[1],uv[3],uv[2],uv[4],nx,ny,nz)
   end
  end
  k=k+1
 end
end
function M.bind(ctx)
 if not admitted(ctx)then return end
 ctx.paper=function(self,...)return M.paper(self,...)end
end
local function drawing(ctx,L)
 local newV=ctx:newVfn()
 local function uv(px,py,cx,cy)
  local c=assert(ctx:at(cx,cy),'Gate native aperture source missing')
  local r=ctx.env.underRect(c.mid)
  return r[1]+(r[3]-r[1])*(px-cx*16)/16,r[2]+(r[4]-r[2])*(py-cy*16)/16
 end
 local function quad(points,tex,n)
  local vv={};for i,p in ipairs(points)do vv[i]=newV(p[1],p[2],p[3],tex[i][1],tex[i][2],n[1],n[2],n[3])end
  local a,b,c=points[1],points[2],points[3]
  local ux,uy,uz=b[1]-a[1],b[2]-a[2],b[3]-a[3]
  local vx,vy,vz=c[1]-a[1],c[2]-a[2],c[3]-a[3]
  local dot=(uy*vz-uz*vy)*n[1]+(uz*vx-ux*vz)*n[2]+(ux*vy-uy*vx)*n[3]
  local order=dot>0 and{1,2,3,1,3,4}or{1,3,2,1,4,3}
  for _,i in ipairs(order)do L[#L+1]=vv[i]end
 end
 local function art(x0,y0,x1,y1,point,n)
  local yy=y0
  while yy<y1 do
   local cy=math.floor(yy/16);local yb=math.min(y1,(cy+1)*16);local xx=x0
   while xx<x1 do
    local cx=math.floor(xx/16);local xb=math.min(x1,(cx+1)*16)
    local pixels={{xx,yy},{xb,yy},{xb,yb},{xx,yb}};local points,tex={},{}
    for i,p in ipairs(pixels)do points[i]=point(p[1],p[2]);local u,v=uv(p[1],p[2],cx,cy);tex[i]={u,v}end
    quad(points,tex,n);xx=xb
   end
   yy=yb
  end
 end
 local function pigment(px,py)
  local u,v=uv(px,py,math.floor(px/16),math.floor(py/16));return{{u,v},{u,v},{u,v},{u,v}}
 end
 return art,quad,pigment
end
local function frame(ctx,L,left,right,z,nz,g)
 local art,quad,pigment=drawing(ctx,L)
 local width=right-left;local innerLeft,innerRight=left+width*3/32,right-width*3/32
 local head=ctx.WH*22/27;local opening=ctx.WH*19/27
 local function front(x0,y0,x1,y1,top,bottom)
  art(x0,y0,x1,y1,function(px,py)return{left+(px-56)*width/32,g+top+(bottom-top)*(py-y0)/(y1-y0),z}end,{0,0,nz})
 end
 front(56,10,88,13,head,opening)
 front(56,13,59,32,opening,0)
 front(85,13,88,32,opening,0)
 local rear=z-nz*.25 -- inferred shallow passage depth, with no invented leaf
 local casing=pigment(57.5,14.5)
 quad({{innerLeft,g,z},{innerLeft,g,rear},{innerLeft,g+opening,rear},{innerLeft,g+opening,z}},casing,{1,0,0})
 quad({{innerRight,g,rear},{innerRight,g,z},{innerRight,g+opening,z},{innerRight,g+opening,rear}},casing,{-1,0,0})
 quad({{innerLeft,g+opening,z},{innerLeft,g+opening,rear},{innerRight,g+opening,rear},{innerRight,g+opening,z}},casing,{0,-1,0})
 quad({{innerLeft,g,rear},{innerRight,g,rear},{innerRight,g+opening,rear},{innerLeft,g+opening,rear}},pigment(64.5,13.5),{0,0,nz})
 -- Source threshold is horizontal; do not inflate frame or opening height.
 art(59,29,85,32,function(px,py)return{left+(px-56)*width/32,g+.001,z+nz*(py-29)/16}end,{0,1,0})
 return opening,head,innerLeft,innerRight
end
-- Shared native passage art, also used by admitted lateral gatehouse exits.
M.frame=frame
function M.emit(ctx,p)
 if not admitted(ctx)then return false end
 local L=ctx.env.opaque;local z=2;local rear=z-ctx.ins;local g=.75
 local function paper(ax,az,bx,bz,lo,hi,nx,nz,col)
  M.paper(ctx,L,ax,az,bx,bz,g,g+lo,g+hi,0,nx,0,nz,col)
 end
 for x=0,8 do
  if x<3 or x>5 then paper(x,z,x+1,z,0,ctx.WH,0,1,x)end
 end
 local art=drawing(ctx,L)
 local function front(x0,y0,x1,y1)
  art(x0,y0,x1,y1,function(px,py)return{px/16,g+ctx.WH*(32-py)/27,z}end,{0,0,1})
 end
 front(48,5,96,10);front(48,10,56,32);front(88,10,96,32)
 local opening,head,left,right=frame(ctx,L,56/16,88/16,z,1,g)
 paper(left,rear,0,rear,0,ctx.WH,0,-1)
 paper(9,rear,right,rear,0,ctx.WH,0,-1)
 paper(right,rear,left,rear,opening,ctx.WH,0,-1)
 paper(0,rear,0,z,0,ctx.WH,-1,0);paper(9,z,9,rear,0,ctx.WH,1,0)
 local cap=ctx:capUv();if cap then ctx:hquad(L,0,rear,9,z,g+ctx.WH,cap)end
 ctx.stats.profileNorthColumns=9
 ctx.stats.profileGatePassages=1
 ctx.stats.profileGateNorthOpening={left,right,g,g+opening,z}
 return true
end
function M.buildSlot(ctx,slot,st)
 if not admitted(ctx)or slot.kind~='gap'or slot.face~='S'or slot.side~='down'or slot.x0~=4 or slot.x1~=5 or math.abs(slot.z-9.94)>1e-7 then return false end
 local grp=ctx:group('door',slot.plane,'GatePassageWall');local L=grp.list;local first=#L
 local opening,head,left,right=frame(ctx,L,slot.x0,slot.x1,slot.z,-1,slot.g)
 M.paper(ctx,L,slot.x1,slot.z,slot.x0,slot.z,slot.g,slot.g+head,slot.g+ctx.WH,0,0,0,-1)
 local cap=ctx:capUv();if cap then ctx:hquad(L,slot.x0,slot.z,slot.x1,10,slot.g+ctx.WH,cap)end
 local tris=(#L-first)/3
 slot.built=true;slot.style='native-open-passage';slot.styleFrom='exact gate profile'
 slot.door={face='S',p=slot.z,g=slot.g,openings={{left,right}},list='roomShell',group=grp.id,tris=tris}
 st.built=st.built+1;st.byStyle[slot.style]=(st.byStyle[slot.style]or 0)+1;st.shellTris=st.shellTris+tris
 ctx.stats.profileGatePassages=(ctx.stats.profileGatePassages or 0)+1
 return true
end
return M
