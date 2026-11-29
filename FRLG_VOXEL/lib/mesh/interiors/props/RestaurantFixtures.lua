-- Restaurant-only native surface ownership; physical hidden depth is reconstructed.
local M={}
function M.classify(ctx)
 if ctx.mapId~='FR_CELADON_CITY_RESTAURANT'or ctx.pair~='building__rom_082d4f44'or not ctx.env.require('data/InteriorWallProfile').forEnv(ctx.env)then return end
 local owned={}
 for y=1,8 do owned[#owned+1]={10,y}end
 for x=11,14 do for _,y in ipairs{1,2,7,8}do owned[#owned+1]={x,y}end end
 for _,q in ipairs(owned)do
  local c=assert(ctx:at(q[1],q[2]));local ground=c.x==10 and 724 or(c.y<3 and 719 or 724)
  if c.walkable then ctx:set(c,'groundMid',ground)
  elseif c.role=='wall'then ctx:unwall(c.x,c.y,c.y,{as='claim',groundMid=ground,h=.65,allowInWall=true})
  else ctx:claim(c.x,c.y,ground,.65)end
  ctx:set(c,'suppressDecal',true);ctx:set(c,'restaurantFixture',true)
 end
 return {ground=.75}
end
function M.emit(ctx,state)
 local L=ctx:buffer('opaque');local nv=ctx:newVfn();local g=state.ground
 local function donor(x,y)
  local c=assert(ctx:at(math.floor(x/16),math.floor(y/16)));local r=ctx.env.underRect(c.mid)
  return {r[1]+(x%16+.5)/16*(r[3]-r[1]),r[2]+(y%16+.5)/16*(r[4]-r[2])}
 end
 local function face(p,n,uv)
  local a,b,c=p[1],p[2],p[3];local u,v,w=b[1]-a[1],b[2]-a[2],b[3]-a[3];local U,V,W=c[1]-a[1],c[2]-a[2],c[3]-a[3]
  if (v*W-w*V)*n[1]+(w*U-u*W)*n[2]+(u*V-v*U)*n[3]<0 then p={p[1],p[4],p[3],p[2]}end
  for _,i in ipairs{1,2,3,1,3,4}do local q=p[i];L[#L+1]=nv(q[1],q[2],q[3],uv[1],uv[2],n[1],n[2],n[3])end
 end
 local function mapped(rect,point,n,patch)
  for y=rect[2],rect[4]-1 do for x=rect[1],rect[3]-1 do
   local u,v=(x-rect[1])/(rect[3]-rect[1]),(y-rect[2])/(rect[4]-rect[2]);local U,V=u+1/(rect[3]-rect[1]),v+1/(rect[4]-rect[2])
   face({point(u,v),point(U,v),point(U,V),point(u,V)},n,patch and patch(x,y)or donor(x,y))
  end end
 end
 local panel=donor(196,141);local edge=donor(196,137);local cap=donor(168,50);local trim=donor(161,50)
 local function box(x,z,X,Z,lo,hi,c,t)
  face({{x,hi,z},{X,hi,z},{X,hi,Z},{x,hi,Z}},{0,1,0},t or c)
  face({{x,lo,z},{X,lo,z},{X,hi,z},{x,hi,z}},{0,0,-1},c)
  face({{x,lo,Z},{X,lo,Z},{X,hi,Z},{x,hi,Z}},{0,0,1},c)
  face({{x,lo,z},{x,lo,Z},{x,hi,Z},{x,hi,z}},{-1,0,0},c)
  face({{X,lo,z},{X,lo,Z},{X,hi,Z},{X,hi,z}},{1,0,0},c)
  face({{x,lo,z},{X,lo,z},{X,lo,Z},{x,lo,Z}},{0,-1,0},c)
 end
 -- L-counter: continuous blue horizontal surface, native grey apron on returns.
 local h=g+.65
 box(10,2,11,8,g,h-.07,panel);box(11,7.2,15,8,g,h-.07,panel)
 box(10,2,11,8,h-.07,h,edge,cap);box(11,7.2,15,8,h-.07,h,edge,cap)
 for _,s in ipairs{{10,2,10,8},{11,7.2,11,2},{10,8,15,8},{15,7.2,11,7.2},{15,8,15,7.2},{11,2,10,2}}do
  local len=math.sqrt((s[3]-s[1])^2+(s[4]-s[2])^2)
  for i=0,math.ceil(len)-1 do local a,b=i/len,math.min(1,(i+1)/len)
   mapped({192,136,208,144},function(u,v)local q=a+(b-a)*u;return{s[1]+(s[3]-s[1])*q-(s[4]-s[2])/len*.002,h-.07-v*.58,s[2]+(s[4]-s[2])*q-(s[1]-s[3])/len*.002}end,{s[2]-s[4],0,s[3]-s[1]})
  end
 end
 -- Native light perimeter is thin and follows both inside and outside corners.
 for _,s in ipairs{{10,2,10.04,8},{10.96,2,11,7.2},{11,7.2,15,7.24},{10,7.96,15,8},{14.96,7.2,15,8},{10,2,11,2.04}}do box(s[1],s[2],s[3],s[4],h,h+.012,trim)end
 -- Plate rim is a separate thin dish. Exclude countertop and painted floor shadow.
 local plateWhite=donor(162,75);local plateEdge=donor(165,77)
 local function ring(rx,rz,RX,RZ,lo,hi,c)
  for i=0,15 do
   local a,b=i*math.pi/8,(i+1)*math.pi/8
   local function pt(t,x,z,y)return{10.5+math.cos(t)*x,h+y,4.4+math.sin(t)*z}end
   face({pt(a,rx,rz,lo),pt(b,rx,rz,lo),pt(b,RX,RZ,hi),pt(a,RX,RZ,hi)},{0,1,0},c)
  end
 end
 ring(.35,.28,.40,.32,.012,.035,plateEdge)
 ring(.40,.32,.34,.265,.035,.065,plateWhite)
 ring(.34,.265,0,0,.065,.035,plateWhite)
 local foodColours={[0xffff94]=.065,[0xffce63]=.075,[0xce6b5a]=.10,[0x6bc56b]=.06}
 local pixels=ctx.env.atlas.texels(743,'under')
 for y=2,10 do for x=2,11 do
  local rise=foodColours[pixels[y*16+x+1]]
  if rise then
   local x0=10.5+(x-7)*.055;local z0=4.4+(y-7)*.045
   box(x0,z0,x0+.055,z0+.045,h+.035,h+rise,donor(160+x,64+y))
  end
 end end
 -- Sink/stove cap rows and blue front drawers are distinct source regions.
 local metal=donor(178,28);local dark=donor(178,26)
 box(11,2,13,2.95,g,h,metal)
 mapped({176,25,208,39},function(u,v)return{11+u*2,h+.002,2+v*.95}end,{0,1,0},function(x,y)
  if x>=183 and x<191 and y<32 then return metal end
  return donor(x,y)
 end)
 mapped({176,39,208,47},function(u,v)return{11+u*2,h-v*.65,2.952}end,{0,0,1})
 -- The faucet's projected vertical pixels become an upright spout.
 local faucetEdge=donor(186,24);local faucetFace=donor(186,25)
 box(11.53,2.10,11.68,2.25,h,h+.27,faucetEdge)
 box(11.565,2.252,11.645,2.257,h+.035,h+.235,faucetFace)
 box(11.53,2.10,11.68,2.41,h+.21,h+.27,faucetEdge)
 box(11.565,2.13,11.645,2.38,h+.27,h+.275,faucetFace)
 box(11.53,2.34,11.68,2.41,h+.155,h+.27,faucetEdge)
 box(11.565,2.412,11.645,2.417,h+.18,h+.235,faucetFace)
 box(11.39,2.12,11.51,2.23,h,h+.06,faucetEdge,donor(183,26))
 box(11.70,2.12,11.82,2.23,h,h+.06,faucetEdge,donor(189,26))
 -- Cabinet: complete pale cap, glass doors only on front, native frame on sides.
 local wood=donor(216,43);local frame=donor(209,34);local roof=donor(217,23);local H=g+1.1
 box(13,2,14.5,2.95,g,H,wood,roof)
 mapped({208,20,232,32},function(u,v)return{13+u*1.5,H+.002,2+v*.95}end,{0,1,0})
 mapped({208,32,232,47},function(u,v)return{13+u*1.5,H-v*1.1,2.952}end,{0,0,1})
 for _,x in ipairs{13,14.45}do
  box(x,2,x+.05,2.95,g,g+.045,frame);box(x,2,x+.05,2.95,H-.045,H,frame)
  box(x,2,x+.05,2.045,g,H,frame);box(x,2.905,x+.05,2.95,g,H,frame)
 end
end
return M
