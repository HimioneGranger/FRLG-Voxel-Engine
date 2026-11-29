-- Freestanding Silph storage PC placement.
local M={}
local recipes -- generated hash-bound recipe module
function M.admitted(ctx)
 return ctx.pair=='oak_lab'and ctx.mapId:match('^FR_CINNABAR_ISLAND_POKEMON_LAB_')and ctx.env.require('data/InteriorWallProfile').forEnv(ctx.env)~=nil
end
function M.classify(ctx)
 if not M.admitted(ctx)then return end
 recipes=ctx.env.require('mesh/interiors/props/CinnabarLabRecipes')
 local items=recipes[ctx.mapId];assert(items)
 for _,p in ipairs(items)do
  local r=p.crop
  for y=math.floor(r[2]/16),math.ceil((r[4]+(p.kind=='table'and 8 or 0))/16)-1 do for x=math.floor(r[1]/16),math.ceil(r[3]/16)-1 do
   local c=ctx:at(x,y)
   if c then
    local donor=129
    if ctx.mapId:match('LOUNGE$')and x>=4 and x<=10 and y>=3 and y<=7 then donor=759 end
    if c.role=='wall'then ctx:unwall(x,y,y,{as='claim',groundMid=donor,h=1,allowInWall=true})else ctx:claim(x,y,donor,1)end
    ctx:set(c,'suppressDecal',true);ctx:set(c,'cinnabarFixture',true)
   end
  end end
 end
 return items
end
-- The experiment room has a control bank, small loose bench pieces, and one
-- crate embedded in the fossil machine's original furniture group.
local function experimentEquipment(api,p)
 local face,box,donor,mapped=api.face,api.box,api.donor,api.mapped
 local b,r=p.bounds,p.crop
 local x,X,z,Z=b[1],b[2],b[3],b[4]
 local g=api.g
 local function cap(x0,x1,z0,z1,h,uv)
  face({{x0,h,z0},{x1,h,z0},{x1,h,z1},{x0,h,z1}},{0,1,0},uv)
 end
 if p.kind=='instrument' then
  -- The six alternating faces are split by the artwork's vertical mullions.
  -- Glass starts at source row 14 and the cabinet door below starts at 29.
  local hi=g+p.height
  for left=r[1],r[3]-1,16 do
   local width=16
   local u0,u1=x+(left-r[1])/16,x+(left+width-r[1])/16
   local isGlass=(left-48)%48==32
   local front=isGlass and Z-.065 or Z
   local start=isGlass and 13 or 14
   local top=isGlass and hi-.07 or hi
   local casing=donor(isGlass and left+3 or 49,isGlass and 31 or 21)
   face({{u0,g,z},{u1,g,z},{u1,top,z},{u0,top,z}},{0,0,-1},casing)
   for _,side in ipairs{{u0,-1,left-16},{u1,1,left+16}}do
    local at=side[1]
    local neighbor=side[3]
    if neighbor<48 or neighbor>=176 then
     face({{at,g,z},{at,g,front},{at,top,front},{at,top,z}},{side[2],0,0},casing)
    elseif (neighbor-48)%48==32 and not isGlass then
     local glassFront,glassTop=Z-.065,hi-.07
     face({{at,g,glassFront},{at,g,front},{at,top,front},{at,top,glassFront}},{side[2],0,0},casing)
     face({{at,glassTop,z},{at,glassTop,glassFront},{at,top,glassFront},{at,top,z}},{side[2],0,0},casing)
    end
   end
   -- Continue cabinet casing on top. The vertical screen, vent stripes and
   -- buttons belong on the instrument front, never across this surface.
   cap(u0,u1,z,front,top,donor(51,16))
   cap(u0,u1,z,z+.03,top+.001,donor(49,12))
   cap(u0,u1,front-.035,front,top+.001,donor(left+2,start))
   local frontCrop={left,start,left+width,isGlass and 39 or 40}
   mapped(frontCrop,function(u,v)return{u0+u*(u1-u0),top-v*(top-g),front}end,{0,0,1})
  end
 elseif p.id=='upright-terminal' then
  -- The narrow rear outline of the cap expands to full width by row 12.
  -- Return faces use the grey chassis witnessed below its white cap.
  local top=g+p.height
  local edge,body,baseTrim=donor(20,8),donor(17,23),donor(17,27)
  local function housingWall(x0,z0,x1,z1,n)
   for _,band in ipairs{{g,g+.045,edge},{g+.045,g+.13,baseTrim},{g+.13,top-.045,body},{top-.045,top,edge}}do
    face({{x0,band[1],z0},{x1,band[1],z1},{x1,band[2],z1},{x0,band[2],z0}},n,band[3])
   end
  end
  for row=8,17 do
   local inset=math.max(0,12-row)
   local left,right=x+inset/16,X-inset/16
   local back,front=z+(row-8)*(Z-z)/10,z+(row-7)*(Z-z)/10
   mapped({r[1]+inset,row,r[3]-inset,row+1},function(u,v)return{left+u*(right-left),top,back+v*(front-back)}end,{0,1,0})
   housingWall(left,back,left,front,{-1,0,0})
   housingWall(right,back,right,front,{1,0,0})
   if row==8 then housingWall(left,back,right,back,{0,0,-1})
   elseif row<=12 then
    housingWall(left,back,left+1/16,back,{0,0,-1})
    housingWall(right-1/16,back,right,back,{0,0,-1})
   end
  end
  mapped({r[1],18,r[3],39},function(u,v)return{x+u*(X-x),top-v*(top-g-.035),Z}end,{0,0,1})
  face({{x,g,Z},{X,g,Z},{X,g+.035,Z},{x,g+.035,Z}},{0,0,1},edge)
 elseif p.kind=='lab-crate' then
  -- Match the other three native Crate instances (9 lid rows, 7 front
  -- rows, .60 high). The plain side panel has no front-facing tape stripe.
  local hi=g+p.height
  mapped({r[1],r[2],r[3],p.split},function(u,v)return{x+u*(X-x),hi,z+v*(Z-z)}end,{0,1,0})
  mapped({r[1],p.split,r[3],r[4]},function(u,v)return{x+u*(X-x),hi-v*(hi-g),Z}end,{0,0,1})
  mapped({r[1],p.split,r[3],r[4]},function(u,v)return{X-u*(X-x),hi-v*(hi-g),z}end,{0,0,-1})
  for _,side in ipairs{{x,-1},{X,1}}do
   local at=side[1]
   for _,band in ipairs{{g,g+.045,donor(r[1],r[2]+15)},{g+.045,hi-.045,donor(r[1]+3,r[2]+14)},{hi-.045,hi,donor(r[1]+3,p.split)}}do
    face({{at,band[1],z},{at,band[1],Z},{at,band[2],Z},{at,band[2],z}},{side[2],0,0},band[3])
   end
  end
 elseif p.kind=='bench-instrument' then
  local base=g+.65
  local function pt(px,py,h)return{x+(px-r[1])/16,h,z+(py-r[2])*(Z-z)/(r[4]-r[2])}end
  -- Blue mat, then the raised pale rectangular piece with its short right
  -- lead. The two visible checkerboard pigments belong to the table.
  local mat=donor(114,94)
  box(x,z,X-3/16,Z,base,base+.017,mat)
  local rim=donor(115,90)
  local a,d=pt(115,88,base+.017),pt(122,93,base+.16)
  box(a[1],a[3],d[1],d[3],a[2],d[2],rim)
  -- The rear two corners at (115,88) and (121,88) are blue mat
  -- pixels outside the pale outline. Continue the grey rim across them.
  local rear=a[3]+(d[3]-a[3])*.25
  cap(a[1],d[1],a[3],rear,d[2]+.001,donor(116,88))
  mapped({115,89,122,92},function(u,v)return{a[1]+u*(d[1]-a[1]),d[2]+.001,rear+v*(d[3]-rear)}end,{0,1,0})
  mapped({115,92,122,94},function(u,v)return{a[1]+u*(d[1]-a[1]),d[2]-v*(d[2]-a[2]),d[3]+.001}end,{0,0,1})
  for _,wire in ipairs{{122,90,124,91},{123,89,124,90},{124,88,125,89}}do
   local a,b=pt(wire[1],wire[2],base+.018),pt(wire[3],wire[4],base+.035)
   box(a[1],a[3],b[1],b[3],a[2],b[2],rim)
  end
 elseif p.kind=='bench-cup' then
  local base=g+.65
  local cx,cz=(x+X)/2,(z+Z)/2
  local pale,shade,ink=donor(119,100),donor(118,105),donor(119,103)
  local segments=8
  local function vertex(i,scale,h)
   local angle=2*math.pi*(i+.5)/segments
   return{cx+(X-x)*.5*scale*math.cos(angle),h,cz+(Z-z)*.5*scale*math.sin(angle)}
  end
  for i=0,segments-1 do
   local j=i+1
   local angle=2*math.pi*j/segments
   local n={math.cos(angle),0,math.sin(angle)}
   face({vertex(i,.79,base),vertex(j,.79,base),vertex(j,.83,base+.027),vertex(i,.83,base+.027)},n,ink)
   face({vertex(i,.83,base+.027),vertex(j,.83,base+.027),vertex(j,1,base+p.height),vertex(i,1,base+p.height)},n,shade)
   face({vertex(i,1,base+p.height),vertex(j,1,base+p.height),vertex(j,.58,base+p.height),vertex(i,.58,base+p.height)},{0,1,0},pale)
   face({vertex(i,.58,base+p.height),vertex(j,.58,base+p.height),vertex(j,.50,base+.10),vertex(i,.50,base+.10)},{-n[1],0,-n[3]},shade)
  end
  for _,indices in ipairs{{0,1,2,3},{0,3,4,5},{0,5,6,7}}do
   local floor={}
   for _,i in ipairs(indices)do floor[#floor+1]=vertex(i,.5,base+.10)end
   face(floor,{0,1,0},ink)
  end
  -- Loop joins the cup at two heights and leaves a genuine opening.
  local edge=X-.02
  box(edge-.025,cz-.031,edge+.13,cz+.031,base+.138,base+.188,pale)
  box(edge+.08,cz-.031,edge+.13,cz+.031,base+.062,base+.138,shade)
  box(edge-.045,cz-.031,edge+.13,cz+.031,base+.035,base+.077,shade)
 else return false end
 return true
end
-- Both research stations repeat the experiment station's complete native
-- 32x56 crop. Reuse its individual desks, computers and loose accessories.
local function researchBenches(ctx,items)
 local family=ctx.env.require('mesh/interiors/props/CinnabarLabRecipes').FR_CINNABAR_ISLAND_POKEMON_LAB_EXPERIMENT_ROOM
 local station,remaining={},{}
 for _,p in ipairs(family)do
  if p.id=='workbench-0' or p.kind=='computer' or p.kind=='bench-instrument' or p.kind=='bench-cup' then
   station[#station+1]=p
  end
 end
 for _,p in ipairs(items)do
  if p.id:match('^low%-storage') or p.id=='rear-storage-0' then
   -- Replace the generic furniture box with the shelf assembly only at emit time.
   remaining[#remaining+1]=setmetatable({owner='appliance'},{__index=p})
  elseif not p.id:match('^workbench%-') and p.kind~='computer' then remaining[#remaining+1]=p end
 end
 -- The original station uses the front-view CRT and table edge as pigment
 -- donors. Their three atlas tiles are shared by this room's oak_lab tileset.
 local sourceTiles={[3]={[2]=773,[3]=774},[4]={[2]=781,[3]=782},[5]={[3]=784}}
 local vertex=ctx:newVfn()
 for _,dx in ipairs{-5,0}do
  local stationCtx=setmetatable({mapId='FR_CINNABAR_ISLAND_POKEMON_LAB_EXPERIMENT_ROOM',outwardScreens=true},{__index=ctx})
  function stationCtx:at(x,y)
   local mid=sourceTiles[y] and sourceTiles[y][x]
   if mid then return {mid=mid} end
   return ctx:at(x,y)
  end
  function stationCtx:newVfn()
   return function(x,y,z,...)return vertex(x+dx,y,z,...)end
  end
  M.emit(stationCtx,station)
 end
 return remaining
end
local function researchStorage(a,p)
 local island=p.id:match('^low%-storage')~=nil
 local r,b=p.crop,p.bounds
 local x,X,z,Z=b[1],b[2],b[3],b[4]
 local top=a.g+p.height
 local split=island and 116 or 20
 local function sides(left,right,back,front,bottom,upper,pigment)
  for _,v in ipairs{{left,-1},{right,1}}do
   a.face({{v[1],bottom,back},{v[1],bottom,front},{v[1],upper,front},{v[1],upper,back}},{v[2],0,0},pigment)
  end
 end
 local function horizontal(left,right,back,front,h,color)
  a.face({{left,h,back},{right,h,back},{right,h,front},{left,h,front}},{0,1,0},color)
 end
 local rim=a.donor(144,22)
 local panel=a.donor(145,34)
 for _,v in ipairs{{a.g,a.g+.08,rim},{a.g+.08,top-.09,panel},{top-.09,top-.045,rim},{top-.045,top,a.donor(147,18)}}do
  sides(x,X,z,Z,v[1],v[2],v[3])
 end
 for _,s in ipairs{{Z,1},{z,-1}}do
  a.mapped({r[1],split,r[3],r[4]},function(u,v)return{s[2]==1 and x+u*(X-x) or X-u*(X-x),top-v*p.height,s[1]}end,{0,0,s[2]})
 end
 for px=r[1],r[3]-1 do for py=r[2],split-1 do
  local col=px-r[1]
  local donorX=island and col>=8 and col<24 and r[1]+4 or px
  local dz=(Z-z)/(split-r[2])
  horizontal(x+col/16,x+(col+1)/16,z+(py-r[2])*dz,z+(py-r[2]+1)*dz,top,a.donor(donorX,py))
 end end
 if island then
  local l,R=x+.5,x+1.5
  local back,front=(z+Z)/2-.30,(z+Z)/2+.30
  local cap=top+7/16
  local left=r[1]+8
  a.mapped({left,96,left+16,105},function(u,v)return{l+u,cap,back+v*(front-back)}end,{0,1,0})
  for _,s in ipairs{{front,1},{back,-1}}do
   a.mapped({left,105,left+16,112},function(u,v)return{s[2]==1 and l+u or R-u,cap-v*(cap-top),s[1]}end,{0,0,s[2]})
  end
  for _,v in ipairs{{top,top+.05,rim},{top+.05,cap-.045,a.donor(left+3,108)},{cap-.045,cap,a.donor(left+3,105)}}do
   sides(l,R,back,front,v[1],v[2],v[3])
  end
 end
end
function M.emit(ctx,items)
 if ctx.mapId=='FR_CINNABAR_ISLAND_POKEMON_LAB_RESEARCH_ROOM' then items=researchBenches(ctx,items) end
 local L=ctx:buffer('opaque');local O=ctx:buffer('over');local nv=ctx:newVfn();local g=.75
 local function donor(x,y)
  x,y=math.floor(x),math.floor(y);local c=assert(ctx:at(math.floor(x/16),math.floor(y/16)))
  local i=(y%16)*16+x%16+1;local over=ctx.env.atlas.texels(c.mid,'over');local use=over and over[i]and over[i]>=0
  local r=(use and ctx.env.overRect or ctx.env.underRect)(c.mid)
  return{r[1]+(x%16+.5)/16*(r[3]-r[1]),r[2]+(y%16+.5)/16*(r[4]-r[2]),use}
 end
 local function face(p,n,uv)
  local out=uv[3]and O or L;local a,b,c=p[1],p[2],p[3]
  local u,v,w=b[1]-a[1],b[2]-a[2],b[3]-a[3];local U,V,W=c[1]-a[1],c[2]-a[2],c[3]-a[3]
  if(v*W-w*V)*n[1]+(w*U-u*W)*n[2]+(u*V-v*U)*n[3]<0 then p={p[1],p[4],p[3],p[2]}end
  for _,i in ipairs{1,2,3,1,3,4}do local q=p[i];out[#out+1]=nv(q[1],q[2],q[3],uv[1],uv[2],n[1],n[2],n[3])end
 end
 local function mapped(r,point,n)
  for y=r[2],r[4]-1 do for x=r[1],r[3]-1 do local u,v=(x-r[1])/(r[3]-r[1]),(y-r[2])/(r[4]-r[2]);local U,V=u+1/(r[3]-r[1]),v+1/(r[4]-r[2]);face({point(u,v),point(U,v),point(U,V),point(u,V)},n,donor(x,y))end end
 end
 local function box(x,z,X,Z,lo,hi,uv)
  face({{x,hi,z},{X,hi,z},{X,hi,Z},{x,hi,Z}},{0,1,0},uv)
  face({{x,lo,z},{X,lo,z},{X,hi,z},{x,hi,z}},{0,0,-1},uv)
  face({{x,lo,Z},{X,lo,Z},{X,hi,Z},{x,hi,Z}},{0,0,1},uv)
  face({{x,lo,z},{x,lo,Z},{x,hi,Z},{x,hi,z}},{-1,0,0},uv)
  face({{X,lo,z},{X,lo,Z},{X,hi,Z},{X,hi,z}},{1,0,0},uv)
  face({{x,lo,z},{X,lo,z},{X,lo,Z},{x,lo,Z}},{0,-1,0},uv)
 end
 local api={donor=donor,face=face,mapped=mapped,box=box,g=g}
 if ctx.mapId:match('LOUNGE$')then
  -- Clean only the carpet interior; retain all four native border strips.
  face({{4,g+.003,3},{11,g+.003,3},{11,g+.003,8},{4,g+.003,8}},{0,1,0},donor(85,60))
  for _,r in ipairs{{64,48,176,58},{64,118,176,128},{64,58,74,118},{166,58,176,118}}do
   mapped(r,function(u,v)return{(r[1]+u*(r[3]-r[1]))/16,g+.004,(r[2]+v*(r[4]-r[2]))/16}end,{0,1,0})
  end
 end
 ctx.env.require('mesh/interiors/props/CinnabarLabFurniture').emit(ctx,items,api)
 for _,p in ipairs(items)do if p.owner=='appliance' and not (p.id=='upright-terminal' and ctx.env.require("mesh/interiors/StandardPCReplacement").at(ctx,1,1)) then
  local r,b=p.crop,p.bounds;local x,X,z,Z=b[1],b[2],b[3],b[4];local lo=g
  if p.kind=='computer'or p.kind=='monitor'or p.kind=='tower'then lo=g+.65 end
  local hi=lo+p.height;local rim=donor(r[1]+1,p.split+1);local pale=donor(r[1]+3,p.split-2)
  local research=ctx.mapId:match('RESEARCH_ROOM$')
  if research and (p.id:match('^low%-storage') or p.id=='rear-storage-0')then
   researchStorage(api,p)
  elseif research and (p.id=='rear-monitor' or p.id=='rear-tower')then
   local monitor=p.id=='rear-monitor'
   local left=monitor and 48 or 64
   local width=monitor and 15 or 8
   local start=monitor and 17 or 14
   local split=monitor and 20 or 22
   local low=monitor and lo+.10 or lo
   X=x+width/16
   local ink,grey=donor(49,28),donor(50,20)
   box(x,z,X,Z,low,hi,ink)
   for _,s in ipairs{{x-.001,-1},{X+.001,1}}do
    face({{s[1],low+.045,z+.035},{s[1],low+.045,Z-.035},{s[1],hi-.045,Z-.035},{s[1],hi-.045,z+.035}},{s[2],0,0},grey)
   end
   mapped({left,start,left+width,split},function(u,v)return{x+u*(X-x),hi+.002,z+v*(Z-z)}end,{0,1,0})
   mapped({left,split,left+width,monitor and 29 or 32},function(u,v)return{x+u*(X-x),hi-v*(hi-low),Z+.002}end,{0,0,1})
   if monitor then box(x+.18,z+.05,X-.18,Z+.035,lo,low,grey)end
  elseif (ctx.mapId:match('EXPERIMENT_ROOM$') or research and p.id=='upright-terminal')and experimentEquipment(api,p)then
   -- Drawn using the room's source-bound surface splits.
  elseif (p.kind=='monitor'or p.kind=='tower'or p.kind=='computer')and ctx.mapId:match('EXPERIMENT_ROOM$')then
   -- Native white cap rows are horizontal; grey casing rows stand upright.
   local outline=donor(40,59);local casing=donor(42,60);local white=donor(42,58)
   local low=lo+(p.kind=='monitor'and .12 or 0);local top=hi
   box(x,z,X,Z,low,top,outline)
   for _,xx in ipairs{x-.002,X+.002}do face({{xx,low+.025,z+.025},{xx,low+.025,Z-.025},{xx,top-.025,Z-.025},{xx,top-.025,z+.025}},{xx<x and -1 or 1,0,0},casing)end
   for _,zz in ipairs{z-.002,Z+.002}do face({{x+.025,low+.025,zz},{X-.025,low+.025,zz},{X-.025,top-.025,zz},{x+.025,top-.025,zz}},{0,0,zz<z and -1 or 1},casing)end
   face({{x+.025,top+.001,z+.025},{X-.025,top+.001,z+.025},{X-.025,top+.001,Z-.025},{x+.025,top+.001,Z-.025}},{0,1,0},white)
   for _,q in ipairs(p.capPixels or{})do
    local u,v=(q[1]-r[1])/(r[3]-r[1]),(q[2]-r[2])/(p.split-r[2]);local du,dv=1/(r[3]-r[1]),1/(p.split-r[2])
    face({{x+u*(X-x),top+.003,z+v*(Z-z)},{x+(u+du)*(X-x),top+.003,z+v*(Z-z)},{x+(u+du)*(X-x),top+.003,z+(v+dv)*(Z-z)},{x+u*(X-x),top+.003,z+(v+dv)*(Z-z)}},{0,1,0},donor(q[1],q[2]))
   end
   if p.kind~='computer'then
    mapped({r[1],p.split,r[3],r[4]},function(u,v)return{x+u*(X-x),top-v*(top-low),Z+.004}end,{0,0,1})
   else
    -- The source's projected lower base is not a drive panel on a side wall.
    -- Continue the native casing and one base seam around the housing instead.
    local seam=low+.12
    for _,zz in ipairs{z-.004,Z+.004}do face({{x+.025,seam,zz},{X-.025,seam,zz},{X-.025,seam+.018,zz},{x+.025,seam+.018,zz}},{0,0,zz<z and -1 or 1},outline)end
    for _,xx in ipairs{x-.004,X+.004}do face({{xx,seam,z+.025},{xx,seam,Z-.025},{xx,seam+.018,Z-.025},{xx,seam+.018,z+.025}},{xx<x and -1 or 1,0,0},outline)end
   end
   if p.kind=='monitor'then
    box(x+.32,z+.06,X-.32,Z-.03,lo,low,outline)
    box(x+.18,Z-.14,X-.18,Z+.10,lo,lo+.035,casing)
   elseif p.kind=='computer'then
    local east=p.id:match('north')~=nil
    if ctx.outwardScreens then east=not east end
    local sx=east and X+.005 or x-.005
    mapped({40,60,56,69},function(u,v)return{sx,top-.04-v*(top-low-.12),east and Z-u*(Z-z)or z+u*(Z-z)}end,{east and 1 or -1,0,0})
    local k,K=east and X or x-.16,east and X+.16 or x
    box(k,z+.06,K,Z-.06,lo,lo+.035,outline)
    face({{k+.015,lo+.037,z+.08},{K-.015,lo+.037,z+.08},{K-.015,lo+.037,Z-.08},{k+.015,lo+.037,Z-.08}},{0,1,0},casing)
   end
  elseif p.kind=='magazines'then
   local tableRecipe
   for _,item in ipairs(items)do if item.id==p.support then tableRecipe=item;break end end
   assert(tableRecipe,'magazines require the matching native table')
   local base=g+tableRecipe.height
   local tableZ,tableEnd=tableRecipe.bounds[3],tableRecipe.bounds[4]
   local function pt(px,py,height)
    return{x+(px-r[1])/(r[3]-r[1])*(X-x),base+height,tableZ+(py-p.supportRows[1])/(p.supportRows[2]-p.supportRows[1])*(tableEnd-tableZ)}
   end
   for _,sheet in ipairs(p.sheets)do
    local function covers(px,py)
     local span=sheet.rows[py-sheet.y+1]
     return span and px>=span[1] and px<span[2]
    end
    local bottom,top=sheet.bottom,sheet.top
    local page,edge=donor(sheet.page[1],sheet.page[2]),donor(sheet.ink[1],sheet.ink[2])
    local remap={}
    for _,q in ipairs(sheet.remap or {})do remap[q[2]*256+q[1]]=donor(q[3],q[4])end
    local function edgeFace(ax,ay,bx,by,n,colour)
     local seam=top-math.min(.004,(top-bottom)*.35)
     face({pt(ax,ay,bottom),pt(bx,by,bottom),pt(bx,by,seam),pt(ax,ay,seam)},n,colour)
     face({pt(ax,ay,seam),pt(bx,by,seam),pt(bx,by,top),pt(ax,ay,top)},n,edge)
    end
    for row,span in ipairs(sheet.rows)do
     local yy=sheet.y+row-1
     -- The full paper or cover lies in one plane. Only its actual exterior
     -- perimeter exposes a page edge; print and highlights add no thickness.
     for xx=span[1],span[2]-1 do
      local colour=remap[yy*256+xx] or donor(xx,yy)
      face({pt(xx,yy,top),pt(xx+1,yy,top),pt(xx+1,yy+1,top),pt(xx,yy+1,top)},{0,1,0},colour)
      if not covers(xx,yy-1)then edgeFace(xx,yy,xx+1,yy,{0,0,-1},page)end
      if not covers(xx,yy+1)then
       local front=sheet.front and donor(xx,sheet.front)or page
       edgeFace(xx+1,yy+1,xx,yy+1,{0,0,1},front)
      end
     end
     edgeFace(span[1],yy+1,span[1],yy,{-1,0,0},page)
     edgeFace(span[2],yy,span[2],yy+1,{1,0,0},page)
     if bottom>0 then
      face({pt(span[1],yy,bottom),pt(span[2],yy,bottom),pt(span[2],yy+1,bottom),pt(span[1],yy+1,bottom)},{0,-1,0},page)
     end
    end
   end
  elseif p.kind=='plant'then
   for _,pixel in ipairs(p.mask)do local px,py=pixel[1],pixel[2];local ax=x+(px-r[1])/16;local bx=ax+1/16;local top=hi-(py-r[2])/28*p.height;local bottom=top-p.height/28
    local uv=donor(px,py)
    face({{ax,bottom,Z},{bx,bottom,Z},{bx,top,Z},{ax,top,Z}},{0,0,1},uv)
    face({{bx,bottom,Z},{ax,bottom,Z},{ax,top,Z},{bx,top,Z}},{0,0,-1},uv)
   end
  elseif p.kind=='door'then
   mapped(r,function(u,v)return{x+u*(X-x),hi-v*p.height,Z}end,{0,0,1})
  elseif p.kind=='round'then
   -- Reuse accepted Oak apparatus anatomy and complete native source through a translated context.
   local proxy={env=ctx.env};setmetatable(proxy,{__index=ctx})
   proxy.at=function(_,xx,yy)return ctx:at(xx,yy)end
   proxy.newVfn=function()return function(xx,yy,zz,...)return nv(xx+11,yy,zz-3,...)end end
   ctx.env.require('mesh/interiors/props/InteriorApplianceProfile').oakRound(proxy,{under=L,over=O,sourceX=12,sourceY=1,g=g,h=p.height})
  else
   box(x,z,X,Z,lo,hi,rim)
   -- Side/rear casing is native casing pigment, framed; controls never repeat.
   box(x-.001,z+.025,X+.001,Z-.025,lo+.025,hi-.025,pale)
   mapped({r[1],r[2],r[3],p.split},function(u,v)return{x+u*(X-x),hi+.002,z+v*(Z-z)}end,{0,1,0})
   mapped({r[1],p.split,r[3],r[4]},function(u,v)return{x+u*(X-x),hi-v*p.height,Z+.003}end,{0,0,1})
   if p.kind=='monitor'or p.kind=='computer'then
    box(x+.08,Z,X-.08,Z+.20,lo,lo+.035,rim)
    local key=donor(r[1]+4,r[4]-2)
    box(x+.12,Z+.02,X-.12,Z+.18,lo+.035,lo+.04,key)
   end
  end
 end end
end
return M
