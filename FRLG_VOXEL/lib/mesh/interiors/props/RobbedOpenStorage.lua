-- Native HOUSE2 open storage. Projected door/drawer art is unfolded onto
-- movable parts, not left painted across a closed front or the floor.
-- Hidden depth, opening angle and board thickness are bounded inference.
local V=...
local M={}
function M.emit(ctx,s)
 local profile=V.require('mesh/interiors/props/InteriorApplianceProfile').get(ctx,'Cabinet')
 if ctx.mapId~='FR_CERULEAN_CITY_HOUSE2'or ctx.pair~='building__rom_082d4fa4'or not(profile and profile.robbedOpen)then return false end
 local cupboard=s.tag=='cabinet'
 if s.sourceY~=1 or s.sourceX~=(cupboard and 2 or 7)or ctx:at(s.sourceX,1).mid~=(cupboard and 649 or 655)then return false end
 local cfg,mat,o=s.cfg,s.cfg.surfaces,profile.robbedOpen
 local sx,sy=s.sourceX,s.sourceY
 local x0,x1,z0,z1,g=s.x0,s.x1,s.z0,s.z1,s.g
 local top=g+s.h*cfg.height_scale
 local newV,list=ctx:newVfn(),s.under
 local function uv(px,py)
  local cx,cy=math.floor(px/16),math.floor(py/16)
  local c=assert(ctx:at(sx+cx,sy+cy));local r=assert(ctx.env.underRect(c.mid))
  return {r[1]+(px-cx*16)/16*(r[3]-r[1]),r[2]+(py-cy*16)/16*(r[4]-r[2])}
 end
 local function quad(p,n,tex)
  local a,b,c=p[1],p[2],p[3];local ex,ey,ez=b[1]-a[1],b[2]-a[2],b[3]-a[3];local fx,fy,fz=c[1]-a[1],c[2]-a[2],c[3]-a[3]
  if (ey*fz-ez*fy)*n[1]+(ez*fx-ex*fz)*n[2]+(ex*fy-ey*fx)*n[3]<0 then p={p[1],p[4],p[3],p[2]};tex={tex[1],tex[4],tex[3],tex[2]}end
  for _,i in ipairs{1,2,3,1,3,4}do local q,t=p[i],tex[i];list[#list+1]=newV(q[1],q[2],q[3],t[1],t[2],n[1],n[2],n[3])end
 end
 local function solid(p,n,pigment)
  local t=uv(pigment[1],pigment[2]);quad(p,n,{t,t,t,t})
 end
 local function crop(rect,point,n)
  local ax,ay,bx,by=unpack(rect);local px=ax
  while px<bx do local qx=math.min(bx,(math.floor(px/16)+1)*16);local py=ay
   while py<by do local qy=math.min(by,(math.floor(py/16)+1)*16)
    local c=assert(ctx:at(sx+math.floor(px/16),sy+math.floor(py/16)));local r=assert(ctx.env.underRect(c.mid));local cx,cy=math.floor(px/16)*16,math.floor(py/16)*16
    local function at(x,y)return {r[1]+(x-cx)/16*(r[3]-r[1]),r[2]+(y-cy)/16*(r[4]-r[2])}end
    quad({point((px-ax)/(bx-ax),(py-ay)/(by-ay)),point((qx-ax)/(bx-ax),(py-ay)/(by-ay)),point((qx-ax)/(bx-ax),(qy-ay)/(by-ay)),point((px-ax)/(bx-ax),(qy-ay)/(by-ay))},n,{at(px,py),at(qx,py),at(qx,qy),at(px,qy)})
    py=qy
   end;px=qx
  end
 end
 local function panel(point,n)
  local cut={0,.0625,.9375,1}
  for a=1,3 do for b=1,3 do
   solid({point(cut[a],cut[b]),point(cut[a+1],cut[b]),point(cut[a+1],cut[b+1]),point(cut[a],cut[b+1])},n,a==2 and b==2 and mat.panel or mat.frame)
  end end
 end
 -- Keep the full accepted lid, casing bounds and side/rear pigment courses.
 local ax,ay,bx,by=unpack(mat.top)
 local function cap(rect,pigment)
  local function p(u,v)return{x0+(x1-x0)*(rect[1]+(rect[3]-rect[1])*u-ax)/(bx-ax),top,z0+(z1-z0)*(rect[2]+(rect[4]-rect[2])*v-ay)/(by-ay)}end
  if pigment then solid({p(0,0),p(1,0),p(1,1),p(0,1)},{0,1,0},pigment)else crop(rect,p,{0,1,0})end
 end
 if mat.topPatches then
  -- This room's only accepted lid patch removes eight wallpaper-notch pixels.
  local p=mat.topPatches[1];assert(#mat.topPatches==1 and p.rect[1]==4 and p.rect[2]==2 and p.rect[3]==12 and p.rect[4]==3)
  cap({ax,ay,4,3});cap({4,ay,12,3},p.pigment);cap({12,ay,bx,3});cap({ax,3,bx,by})
 else cap(mat.top)end
 panel(function(u,v)return{x0,top-(top-g)*v,z0+(z1-z0)*u}end,{-1,0,0})
 panel(function(u,v)return{x1,top-(top-g)*v,z1-(z1-z0)*u}end,{1,0,0})
 panel(function(u,v)return{x1-(x1-x0)*u,top-(top-g)*v,z0}end,{0,0,-1})
 solid({{x0,g,z0},{x1,g,z0},{x1,g,z1},{x0,g,z1}},{0,-1,0},mat.frame)
 local fl,ft,fr,fb=unpack(mat.front)
 local function X(px)return x0+(x1-x0)*(px-fl)/(fr-fl)end
 local function Y(py)return top-(top-g)*(py-ft)/(fb-ft)end
 local left,right=cupboard and 4 or 3,13
 local openingTop=18
 local function front(rect)
  crop(rect,function(u,v)return{X(rect[1]+(rect[3]-rect[1])*u),Y(rect[2]+(rect[4]-rect[2])*v),z1}end,{0,0,1})
 end
 front({fl,ft,fr,openingTop});front({fl,openingTop,left,fb});front({right,openingTop,fr,fb})
 -- A genuine open compartment: no front quad spans this aperture. Back,
 -- side returns, ceiling and floor close it at separate depth planes.
 local xl,xr,yt,yb=X(left),X(right),Y(openingTop),g+o.boardThickness
 local rear=math.max(z0+o.boardThickness,z1-o.cavityDepth)
 local dark=mat.frame;local wood=mat.panel
 solid({{xl,yb,rear},{xr,yb,rear},{xr,yt,rear},{xl,yt,rear}},{0,0,1},dark)
 solid({{xl,yb,z1},{xl,yb,rear},{xl,yt,rear},{xl,yt,z1}},{1,0,0},dark)
 solid({{xr,yb,rear},{xr,yb,z1},{xr,yt,z1},{xr,yt,rear}},{-1,0,0},dark)
 solid({{xl,yt,z1},{xr,yt,z1},{xr,yt,rear},{xl,yt,rear}},{0,-1,0},dark)
 solid({{xl,yb,rear},{xr,yb,rear},{xr,yb,z1},{xl,yb,z1}},{0,1,0},wood)
 -- Close the raised base board's exposed front lip below the true aperture.
 solid({{xl,g,z1},{xr,g,z1},{xr,yb,z1},{xl,yb,z1}},{0,0,1},dark)
 if cupboard then
  local angle=o.doorAngle*math.pi/180;local dx,dz=math.cos(angle),math.sin(angle)
  local normal={-dz,0,dx};local width=xr-xl;local thick=o.boardThickness
  local function leaf(u,v,back)
   local t=(back and -.5 or .5)*thick
   return{xl+width*u*dx+normal[1]*t,yt-(yt-yb)*v,z1+width*u*dz+normal[3]*t}
  end
  -- The native stepped parallelogram identifies a flat wooden leaf. Its
  -- projected staircase border is not texture on that plane: reconstruct
  -- straight door-local rim strips from exact native material witnesses.
  local cuts={0,1/9,8/9,1}
  local rows={0,1/6,5/6,1}
  for i=1,3 do for j=1,3 do
   local pigment={5.5,20.5} -- native gold face
   if i==1 then pigment={4.5,20.5}elseif i==3 then pigment={9.5,24.5}elseif j==1 then pigment={5.5,18.5}elseif j==3 then pigment={10.5,24.5}end
   solid({leaf(cuts[i],rows[j]),leaf(cuts[i+1],rows[j]),leaf(cuts[i+1],rows[j+1]),leaf(cuts[i],rows[j+1])},normal,pigment)
  end end
  panel(function(u,v)return leaf(1-u,v,true)end,{dz,0,-dx})
  solid({leaf(0,0),leaf(0,0,true),leaf(1,0,true),leaf(1,0)},{0,1,0},{5.5,18.5})
  solid({leaf(0,1,true),leaf(0,1),leaf(1,1),leaf(1,1,true)},{0,-1,0},dark)
  solid({leaf(0,0,true),leaf(0,0),leaf(0,1),leaf(0,1,true)},{-dx,0,-dz},dark)
  solid({leaf(1,0),leaf(1,0,true),leaf(1,1,true),leaf(1,1)},{dx,0,dz},dark)
  return{surfaceMapped=true,openStorage='cupboard',opening={xl,xr,yb,yt,rear,z1},angle=o.doorAngle}
 end
 -- The bottom drawer projects toward the room. Its white pixels are contents
 -- crossing the upper/front lip, not a broken foot or painted floor fragment.
 local thick=o.boardThickness;local face=z1+o.drawerExtension
 local drawerBase=g+thick+1/64
 local drawerTop=drawerBase+.25;local drawerBack=rear+thick
 local innerL,innerR=xl+thick,xr-thick
 local floor=drawerBase+thick
 -- Front panel samples the complete native pulled front, including its dark
 -- lower border, handle and the two hanging rows of the white contents.
 local function drawerFront(rect)
  crop(rect,function(u,v)return{X(rect[1]+(rect[3]-rect[1])*u),drawerTop-.25*(rect[2]+(rect[4]-rect[2])*v-22)/4,face}end,{0,0,1})
 end
 drawerFront({3,22,13,25});drawerFront({4,25,12,26})
 -- The two source corners at(3,25)/(12,25)are floor outside the projected
 -- tray. Complete the native dark lower rim instead of painting ground here.
 for _,a in ipairs{3,12}do solid({{X(a),drawerBase,face},{X(a+1),drawerBase,face},{X(a+1),drawerBase+.0625,face},{X(a),drawerBase+.0625,face}},{0,0,1},dark)end
 solid({{xl,drawerBase,face-thick},{xr,drawerBase,face-thick},{xr,drawerTop,face-thick},{xl,drawerTop,face-thick}},{0,0,-1},wood)
 solid({{xl,drawerTop,face-thick},{xr,drawerTop,face-thick},{xr,drawerTop,face},{xl,drawerTop,face}},{0,1,0},{3.5,22.5})
 solid({{xl,drawerBase,face},{xr,drawerBase,face},{xr,drawerBase,drawerBack},{xl,drawerBase,drawerBack}},{0,-1,0},dark)
 -- Two raised side boards and the tray bottom/back form a real open tray.
 for _,side in ipairs{{xl,innerL,-1},{innerR,xr,1}}do
  local a,b,n=side[1],side[2],side[3]
  solid({{n<0 and a or b,drawerBase,drawerBack},{n<0 and a or b,drawerBase,face},{n<0 and a or b,drawerTop,face},{n<0 and a or b,drawerTop,drawerBack}},{n,0,0},wood)
  solid({{n<0 and b or a,floor,face-thick},{n<0 and b or a,floor,drawerBack},{n<0 and b or a,drawerTop,drawerBack},{n<0 and b or a,drawerTop,face-thick}},{-n,0,0},wood)
  -- The front cap owns both front corners; do not overlap its plane.
  solid({{a,drawerTop,drawerBack},{b,drawerTop,drawerBack},{b,drawerTop,face-thick},{a,drawerTop,face-thick}},{0,1,0},{4.5,19.5})
 end
 solid({{innerL,floor,drawerBack},{innerR,floor,drawerBack},{innerR,floor,face-thick},{innerL,floor,face-thick}},{0,1,0},dark)
 solid({{xl,floor,drawerBack},{xr,floor,drawerBack},{xr,drawerTop,drawerBack},{xl,drawerTop,drawerBack}},{0,0,1},wood)
 -- Native row21 supplies only the upper part of the white drape. Rows22..23
 -- stay on the front panel once, keeping its irregular native silhouette.
 crop({7,21,11,22},function(u,v)return{X(7+4*u),drawerTop+.001,face-.125+.125*v}end,{0,1,0})
 return{surfaceMapped=true,openStorage='dresser',opening={xl,xr,yb,yt,rear,z1},extension=o.drawerExtension}
end
return M
