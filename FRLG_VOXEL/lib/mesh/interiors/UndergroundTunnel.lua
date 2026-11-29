-- Exact admitted Underground tunnels. All gameplay cells/warps remain native.
-- Native source rows15..36 are standing wall;8..15 are a projected thin cap.
local M={}
function M.emit(ctx)
 local W,H=ctx.W,ctx.H;local g=.75;local top=g+ctx.WH
 local x0,x1,z0,z1=1.25,W-1.25,2.25,H-2.5
 local newV=ctx:newVfn();local L=ctx.env.opaque
 local function uv(px,py)
  local cx,cy=math.floor(px/16),math.floor(py/16);local c=assert(ctx:at(cx,cy),'Tunnel source missing')
  local r=ctx.env.underRect(c.mid);return r[1]+(r[3]-r[1])*(px-cx*16)/16,r[2]+(r[4]-r[2])*(py-cy*16)/16
 end
 local function quad(points,tex,n)
  local v={};for i,p in ipairs(points)do v[i]=newV(p[1],p[2],p[3],tex[i][1],tex[i][2],n[1],n[2],n[3])end
  local a,b,c=points[1],points[2],points[3];local ax,ay,az=b[1]-a[1],b[2]-a[2],b[3]-a[3];local bx,by,bz=c[1]-a[1],c[2]-a[2],c[3]-a[3]
  local dot=(ay*bz-az*by)*n[1]+(az*bx-ax*bz)*n[2]+(ax*by-ay*bx)*n[3]
  for _,i in ipairs(dot>=0 and{1,2,3,1,3,4}or{1,3,2,1,4,3})do L[#L+1]=v[i]end
 end
 local function pigment(px,py)local u,v=uv(px+.5,py+.5);return{{u,v},{u,v},{u,v},{u,v}}end
 local function art(a,b,c,d,point,n)
  local yy=b
  while yy<d do local cy=math.floor(yy/16);local Y=math.min(d,(cy+1)*16);local xx=a
   while xx<c do local cx=math.floor(xx/16);local X=math.min(c,(cx+1)*16);local co={{xx,yy},{X,yy},{X,Y},{xx,Y}};local pt,tex={},{}
    local cell=assert(ctx:at(cx,cy));local r=ctx.env.underRect(cell.mid)
    for i,p in ipairs(co)do pt[i]=point(p[1],p[2]);tex[i]={r[1]+(r[3]-r[1])*(p[1]-cx*16)/16,r[2]+(r[4]-r[2])*(p[2]-cy*16)/16}end
    quad(pt,tex,n);xx=X
   end;yy=Y
  end
 end
 local grey=pigment(64,22);local dark=pigment(64,32);local cap=pigment(64,10)
 -- Preserve every interior floor band. Only source stair projections and
 -- diagonal edge shadows use the same-row unobstructed native floor donor.
 for y=2,H-3 do for x=1,W-2 do
  local a,b,c,d=math.max(x,x0),math.max(y,z0),math.min(x+1,x1),math.min(y+1,z1)
  if c>a and d>b then
   local sx=x
   if x<=2 then sx=3 elseif x>=W-3 then sx=W-4 end
   if W==8 then sx=3 end
   local donor=ctx:at(sx,y);local r=ctx.env.underRect(donor.mid)
   -- Last native floor row is unobstructed at column3 in either tunnel.
   local tex={{r[1]+(r[3]-r[1])*(a-x),r[2]+(r[4]-r[2])*(b-y)},{r[1]+(r[3]-r[1])*(c-x),r[2]+(r[4]-r[2])*(b-y)},{r[1]+(r[3]-r[1])*(c-x),r[2]+(r[4]-r[2])*(d-y)},{r[1]+(r[3]-r[1])*(a-x),r[2]+(r[4]-r[2])*(d-y)}}
   quad({{a,g,b},{c,g,b},{c,g,d},{a,g,d}},tex,{0,1,0})
  end
 end end
 local function wall(ax,az,bx,bz,nx,nz)
  local save=L;L=ctx:group('wall',{nx=nx,nz=nz,d=-(nx*ax+nz*az)},'UndergroundTunnel').list
  local len=math.sqrt((bx-ax)^2+(bz-az)^2);local count=math.ceil(len)
  for i=0,count-1 do local a,b=i/count,(i+1)/count
   art(64,15,80,36,function(u,v)local s=a+(b-a)*(u-64)/16;return{ax+(bx-ax)*s,g+ctx.WH*(36-v)/21,az+(bz-az)*s}end,{nx,0,nz})
  end
  local t=.10
  quad({{ax,top,az},{bx,top,bz},{bx-nx*t,top,bz-nz*t},{ax-nx*t,top,az-nz*t}},cap,{0,1,0})
  quad({{bx-nx*t,g,bz-nz*t},{ax-nx*t,g,az-nz*t},{ax-nx*t,top,az-nz*t},{bx-nx*t,top,bz-nz*t}},grey,{-nx,0,-nz})
  L=save
 end
 wall(x0,z0,x1,z0,0,1);wall(x1,z1,x0,z1,0,-1);wall(x0,z1,x0,z0,1,0);wall(x1,z0,x1,z1,-1,0)
 -- Native yellow wall fixtures have their own shallow casing; the painted
 -- halo is not another lamp or a physical protrusion.
 local lamps=0
 for x=1,W-2 do local c=ctx:at(x,1)
  if c and (c.mid==669 or c.mid==686) then
   local a=x+.125;local b=x+.875;local lo,hi=g+1.18,g+1.6175;local z=z0+.09
   quad({{a,hi,z},{b,hi,z},{b,lo,z},{a,lo,z}},pigment(x*16+4,19),{0,0,1})
   art(x*16+2,16,x*16+14,23,function(u,v)return{a+(b-a)*(u-x*16-2)/12,hi-(hi-lo)*(v-16)/7,z+.006}end,{0,0,1})
   quad({{a,hi,z0},{b,hi,z0},{b,hi,z},{a,hi,z}},dark,{0,1,0})
   quad({{a,lo,z0},{a,hi,z0},{a,hi,z},{a,lo,z}},dark,{-1,0,0})
   quad({{b,hi,z0},{b,lo,z0},{b,lo,z},{b,hi,z}},dark,{1,0,0});lamps=lamps+1
  end
 end
 -- Eight ascending treads; native columns depict depth-offset rails, not
 -- tall fences. Grey risers, olive caps and dark separators stay distinct.
 local function stair(a,b,za,zb,east)
  local rise=1.25;local rail=.48;local n=8
  local function h(t)return g+rise*(east and t or 1-t)end
  local function ry(t)return h(t)+rail end
  for i=0,n-1 do
   local t,T=i/n,(i+1)/n;local x,X=a+(b-a)*t,a+(b-a)*T;local lo,hi=math.min(h(t),h(T)),math.max(h(t),h(T))
   quad({{x,hi,za},{X,hi,za},{X,hi,zb},{x,hi,zb}},cap,{0,1,0})
   local edge=east and x or X
   quad({{edge,lo,za},{edge,lo,zb},{edge,hi,zb},{edge,hi,za}},grey,{east and -1 or 1,0,0})
   for _,q in ipairs{{za,-1},{zb,1}}do local z,nz=q[1],q[2]
    quad({{x,g,z},{X,g,z},{X,hi,z},{x,hi,z}},grey,{0,0,nz})
    -- Narrow upper handrail with complete inner/outer/down faces.
    local r=.035;local y,Y=ry(t),ry(T);local railTex=pigment(W*16-23,28)
    quad({{x,y,z-r},{X,Y,z-r},{X,Y,z+r},{x,y,z+r}},railTex,{0,1,0})
    quad({{x,y,z+r},{X,Y,z+r},{X,Y-.06,z+r},{x,y-.06,z+r}},railTex,{0,0,1})
    quad({{X,Y,z-r},{x,y,z-r},{x,y-.06,z-r},{X,Y-.06,z-r}},railTex,{0,0,-1})
    quad({{x,y-.06,z-r},{X,Y-.06,z-r},{X,Y-.06,z+r},{x,y-.06,z+r}},dark,{0,-1,0})
    if i%2==0 then
     local p=x+.04;local ph=hi;local rh=ry(t+.04/(b-a))-.06
     quad({{p-.025,ph,z+r},{p+.025,ph,z+r},{p+.025,rh,z+r},{p-.025,rh,z+r}},dark,{0,0,1})
     quad({{p+.025,ph,z-r},{p-.025,ph,z-r},{p-.025,rh,z-r},{p+.025,rh,z-r}},dark,{0,0,-1})
     quad({{p-.025,ph,z-r},{p-.025,ph,z+r},{p-.025,rh,z+r},{p-.025,rh,z-r}},grey,{-1,0,0})
     quad({{p+.025,ph,z+r},{p+.025,ph,z-r},{p+.025,rh,z-r},{p+.025,rh,z+r}},grey,{1,0,0})
    end
   end
  end
  -- Close both rail tips and support the high end, without a flat landing kink.
  for _,z in ipairs{za,zb}do
   for _,t in ipairs{0,1}do
    local x=a+(b-a)*t;local y=ry(t);local r=.035
    quad({{x,y,z-r},{x,y,z+r},{x,y-.06,z+r},{x,y-.06,z-r}},dark,{t==0 and -1 or 1,0,0})
   end
   local t=east and .98 or .02;local x=a+(b-a)*t;local y=ry(t)-.06;local btm=g+rise
   quad({{x-.025,btm,z+.035},{x+.025,btm,z+.035},{x+.025,y,z+.035},{x-.025,y,z+.035}},dark,{0,0,1})
   quad({{x+.025,btm,z-.035},{x-.025,btm,z-.035},{x-.025,y,z-.035},{x+.025,y,z-.035}},dark,{0,0,-1})
   quad({{x-.025,btm,z-.035},{x-.025,btm,z+.035},{x-.025,y,z+.035},{x-.025,y,z-.035}},grey,{-1,0,0})
   quad({{x+.025,btm,z+.035},{x+.025,btm,z-.035},{x+.025,y,z-.035},{x+.025,y,z+.035}},grey,{1,0,0})
  end
  local x=east and b or a
  quad({{x,g,za},{x,g,zb},{x,g+rise,zb},{x,g+rise,za}},grey,{east and 1 or -1,0,0})
 end
 stair(W-3,x1,3,4.4,true);stair(x0,3,H-4,H-2.6,false)
 -- Continuous ceiling uses the native muted cap pigment, not default white.
 local save=L;L=ctx:group('ceiling',{y0=top},'UndergroundTunnel').list
 quad({{x0,top,z0},{x1,top,z0},{x1,top,z1},{x0,top,z1}},cap,{0,-1,0});L=save
 ctx.ceilY={};for y=0,H-1 do for x=0,W-1 do ctx.ceilY[y*W+x+1]=top end end
 ctx.stats.undergroundTunnel={width=W,height=H,stairs=2,steps=16,wallLamps=lamps,wallFaceRows={15,36},capRows={8,15},floorHeight=g,ceiling=top,collisionChanged=false,warpsChanged=false}
end
return M
