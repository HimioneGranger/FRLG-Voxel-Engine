-- Freestanding Silph storage PC placement.
-- Native face/top ownership; exact room profile admission. Hidden depth authored.
local M={}
function M.admitted(ctx)
 return(ctx.mapId=='FR_CELADON_CITY_GAME_CORNER'or ctx.mapId=='FR_CELADON_CITY_GAME_CORNER_PRIZE_ROOM'or ctx.mapId=='FR_TWO_ISLAND_JOYFUL_GAME_CORNER')and ctx.pair=='building__rom_082d4cec'and ctx.env.require('data/InteriorWallProfile').forEnv(ctx.env)~=nil
end
function M.classify(ctx)
 if not M.admitted(ctx)then return end
 if ctx.mapId=='FR_TWO_ISLAND_JOYFUL_GAME_CORNER'then
  local c=ctx:at(11,2);if c.role=='wall'then ctx:unwall(11,2,2,{as='claim',groundMid=736,h=1,allowInWall=true})end
  ctx:set(c,'suppressDecal',true)
  for y=0,2 do local c=ctx:at(10,y);if c.role=='wall'then ctx:unwall(10,y,y,{as='claim',groundMid=736,h=1.3,allowInWall=true})else ctx:claim(10,y,736,1.3)end;ctx:set(c,'suppressDecal',true)end
  return{joy=true}
 end
 ctx.env.require('mesh/interiors/props/GameCornerStools').classify(ctx)
 local prize=ctx.mapId=='FR_CELADON_CITY_GAME_CORNER_PRIZE_ROOM'
 local shelves=prize and{{1,0},{6,0},{0,5},{7,5}}or{{2,0},{7,0}}
 local function own(x,y,claim)
  local c=ctx:at(x,y);if not c then return end
  if claim then
   if c.role=='wall'then ctx:unwall(x,y,y,{as='claim',groundMid=657,h=1.2,allowInWall=true})else ctx:claim(x,y,657,1.2)end
  else ctx:set(c,'groundMid',657)end
  ctx:set(c,'suppressDecal',true);ctx:set(c,'gameCornerFixture',true)
 end
 for _,s in ipairs(shelves)do for x=s[1],s[1]+1 do for y=s[2],s[2]+2 do own(x,y,y>0)end end end
 if not prize then
  for _,x in ipairs{0,5,6,11,12,17}do
   for y=6,10 do own(x,y,true)end;own(x,5,false);own(x,11,false)
  end
 end
 if not prize then for x=14,17 do own(x,3,true);own(x,4,true)end end
 local off=prize and 0 or 1
 for y=1,3 do own(off,y,true);own(off+8,y,true)end
 for x=off+1,off+7 do own(x,2,true);own(x,3,true)end
 return{prize=prize,shelves=shelves,offset=off}
end
function M.emit(ctx,st)
 local L=ctx:buffer('opaque');local O=ctx:buffer('over');local nv=ctx:newVfn();local g=.75
 local function donor(x,y)
  local c=assert(ctx:at(math.floor(x/16),math.floor(y/16)));local i=(y%16)*16+x%16+1
  local over=ctx.env.atlas.texels(c.mid,'over');local isOver=over and over[i]and over[i]>=0;local r=isOver and ctx.env.overRect(c.mid)or ctx.env.underRect(c.mid)
  return{r[1]+(x%16+.5)/16*(r[3]-r[1]),r[2]+(y%16+.5)/16*(r[4]-r[2]),isOver}
 end
 local function face(p,n,uv)
  local L=uv[3]and O or L
  local a,b,c=p[1],p[2],p[3];local u,v,w=b[1]-a[1],b[2]-a[2],b[3]-a[3];local U,V,W=c[1]-a[1],c[2]-a[2],c[3]-a[3]
  if(v*W-w*V)*n[1]+(w*U-u*W)*n[2]+(u*V-v*U)*n[3]<0 then p={p[1],p[4],p[3],p[2]}end
  for _,i in ipairs{1,2,3,1,3,4}do local q=p[i];L[#L+1]=nv(q[1],q[2],q[3],uv[1],uv[2],n[1],n[2],n[3])end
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
 if not st.joy then ctx.env.require('mesh/interiors/props/GameCornerStools').emit(ctx,{face=face,box=box,donor=donor,g=g})end
 if st.joy then
  for _,q in ipairs({{183,116},{184,116},{183,117},{184,117},{178,118},{179,118},{180,118},{182,118},{183,118},{184,118},{185,118},{187,118},{188,118},{179,119},{180,119},{182,119},{183,119},{184,119},{185,119},{187,119},{188,119},{179,120},{180,120},{181,120},{182,120},{183,120},{184,120},{185,120},{186,120},{187,120},{188,120},{178,121},{179,121},{180,121},{181,121},{183,121},{184,121},{186,121},{187,121},{188,121},{189,121},{178,122},{179,122},{180,122},{181,122},{182,122},{183,122},{184,122},{185,122},{186,122},{187,122},{188,122},{189,122},{177,123},{178,123},{179,123},{180,123},{181,123},{182,123},{183,123},{184,123},{185,123},{186,123},{187,123},{188,123},{189,123},{190,123},{176,124},{177,124},{178,124},{179,124},{180,124},{181,124},{182,124},{183,124},{184,124},{185,124},{186,124},{187,124},{188,124},{189,124},{190,124},{191,124},{178,125},{179,125},{180,125},{181,125},{182,125},{183,125},{184,125},{185,125},{186,125},{187,125},{188,125},{189,125},{179,126},{180,126},{181,126},{182,126},{183,126},{184,126},{185,126},{186,126},{187,126},{188,126},{178,127},{179,127},{180,127},{181,127},{182,127},{183,127},{184,127},{185,127},{186,127},{187,127},{188,127},{189,127},{177,128},{178,128},{179,128},{180,128},{181,128},{182,128},{183,128},{184,128},{185,128},{186,128},{187,128},{188,128},{189,128},{190,128},{177,129},{178,129},{179,129},{180,129},{181,129},{182,129},{183,129},{184,129},{185,129},{186,129},{187,129},{188,129},{189,129},{190,129},{180,130},{181,130},{182,130},{183,130},{184,130},{185,130},{186,130},{187,130},{181,131},{182,131},{183,131},{184,131},{185,131},{186,131},{180,132},{181,132},{182,132},{185,132},{186,132},{187,132},{179,133},{180,133},{181,133},{182,133},{183,133},{184,133},{185,133},{186,133},{187,133},{188,133},{179,134},{180,134},{181,134},{182,134},{185,134},{186,134},{187,134},{188,134},{179,135},{180,135},{181,135},{182,135},{183,135},{184,135},{185,135},{186,135},{187,135},{188,135},{179,136},{180,136},{181,136},{182,136},{183,136},{184,136},{185,136},{186,136},{187,136},{188,136},{179,137},{180,137},{181,137},{182,137},{183,137},{184,137},{185,137},{186,137},{187,137},{188,137},{180,138},{181,138},{182,138},{183,138},{184,138},{185,138},{186,138},{187,138},{180,139},{181,139},{182,139},{183,139},{184,139},{185,139},{186,139},{187,139},{180,140},{181,140},{182,140},{183,140},{184,140},{185,140},{186,140},{187,140},{181,141},{182,141},{183,141},{184,141},{185,141},{186,141},{182,142},{183,142},{184,142},{185,142}})do local x,y=q[1],q[2];local a,b=11+(x-176)/16,11+(x-175)/16;local hi,lo=g+(144-y)/24,g+(143-y)/24;local uv=donor(x,y)
   face({{a,lo,2.7},{b,lo,2.7},{b,hi,2.7},{a,hi,2.7}},{0,0,1},uv)
   face({{b,lo,2.7},{a,lo,2.7},{a,hi,2.7},{b,hi,2.7}},{0,0,-1},uv)
   local z,Z=2.2+(x-176)/16,2.2+(x-175)/16
   face({{11.5,lo,z},{11.5,lo,Z},{11.5,hi,Z},{11.5,hi,z}},{1,0,0},uv)
   face({{11.5,lo,Z},{11.5,lo,z},{11.5,hi,z},{11.5,hi,Z}},{-1,0,0},uv)
  end
  if ctx.env.require("mesh/interiors/StandardPCReplacement").at(ctx,10,1) then return end
  local rim=donor(162,20);local casing=donor(163,12)
  box(10.03,2.02,10.97,2.64,g,g+1.30,rim)
  box(10.025,2.06,10.975,2.60,g+.04,g+1.26,casing)
  mapped({160,8,176,18},function(u,v)return{10+u,g+1.302,2+v*.65}end,{0,1,0})
  mapped({160,18,176,28},function(u,v)return{10+u,g+1.3-v*.70,2.652}end,{0,0,1})
  box(10,2.60,11,2.83,g+.50,g+.60,rim)
  mapped({160,28,176,33},function(u,v)return{10+u,g+.602,2.60+v*.23}end,{0,1,0})
  mapped({160,33,176,39},function(u,v)return{10+u,g+.50-v*.50,2.652}end,{0,0,1})
  return
 end
 -- Stair divider: native cap52..62; decorated standing face62..77.
 if not st.prize then
  local x,X,z,Z,lo,hi=14,18,4.50,4.90,g,g+.85
  mapped({224,52,288,62},function(u,v)return{x+u*4,hi,z+v*(Z-z)}end,{0,1,0})
  mapped({224,62,288,77},function(u,v)return{x+u*4,hi-v*.85,Z}end,{0,0,1})
  mapped({224,62,288,77},function(u,v)return{X-u*4,hi-v*.85,z}end,{0,0,-1})
  -- Side continuation uses a clean native front column; no stretched full panel.
  mapped({226,62,227,77},function(u,v)return{x,hi-v*.85,z+u*(Z-z)}end,{-1,0,0})
  mapped({226,62,227,77},function(u,v)return{X,hi-v*.85,Z-u*(Z-z)}end,{1,0,0})
  face({{x,lo,z},{X,lo,z},{X,lo,Z},{x,lo,Z}},{0,-1,0},donor(225,76))
  -- Preserve the surviving native stair pixels north of the cap boundary.
  mapped({224,48,288,51},function(u,v)return{14+u*4,g+.002,3+v*3/16}end,{0,1,0})

 end
 -- One native cap per U section; the front artwork is never repeated on lids.
 local off=st.offset;local sx=off*16;local h=g+.65
 local outline={{off,2},{off+1,2},{off+1,3.1},{off+8,3.1},{off+8,2},{off+9,2},{off+9,3.85},{off+8.85,4},{off+.15,4},{off,3.85}}
 for i,a in ipairs(outline)do local b=outline[i%#outline+1];local dx,dz=b[1]-a[1],b[2]-a[2];local len=math.sqrt(dx*dx+dz*dz)
  mapped({sx+16,55,sx+32,64},function(u,v)return{a[1]+dx*u,h-v*.65,a[2]+dz*u}end,{dz,0,-dx})
 end
 mapped({sx,24,sx+16,44},function(u,v)return{off+u,h,2+v*1.1}end,{0,1,0})
 mapped({sx+128,24,sx+144,44},function(u,v)return{off+8+u,h,2+v*1.1}end,{0,1,0})
 mapped({sx,44,sx+144,55},function(u,v)local cut=math.max(0,(v-.8333333)*.9);return{off+cut+u*(9-2*cut),h,3.1+v*.9}end,{0,1,0})
 if not st.prize then mapped({64,55,112,64},function(u,v)return{4+u*3,h-v*.65,4.002}end,{0,0,1})end
 for _,s in ipairs(st.shelves)do
  local x,y=s[1],s[2];local sx,sy=x*16,y*16;local z=y==0 and 2 or y+.65
  local rear=y==0
  local dark=donor(sx+4,sy+20);local pale=donor(sx+2,sy+22)
  -- Open shelf anatomy: lower cabinet, two shelves, independent stock, rear panel.
  local depth=.58;local front=z+depth;local upper=.82;local lower=.40
  box(x,z,x+2,z+.055,g,g+1.20,dark)
  box(x+.035,z-.001,x+1.965,z+.056,g+.035,g+1.165,pale)
  -- Two recessed native glass panels, separate frame, center join and plinth.
  box(x,z,x+2,front,g,g+.065,dark)
  box(x,z,x+2,front,g+.33,g+.36,pale)
  for _,dx in ipairs{0,1.94}do
   box(x+dx,z,x+dx+.06,front,g+.065,g+.33,dark)
   box(x+dx-.001,z+.025,x+dx+.061,front-.025,g+.09,g+.305,pale)
  end
  box(x+.975,front-.045,x+1.025,front,g+.065,g+.33,pale)
  for i=0,1 do
   local left=x+(i==0 and .06 or 1.025);local right=x+(i==0 and .975 or 1.94)
   local lo,hi=g+.065,g+.33;local back=front-.025
   local sourceLeft=i==0 and 2 or 16;local sourceRight=i==0 and 15 or 29
   mapped({sx+sourceLeft,sy+32,sx+sourceRight,sy+37},function(u,v)return{left+u*(right-left),hi-v*(hi-lo),back}end,{0,0,1})
   -- Closed reveal joins glass to frame: no gaps at outer edge or center mullion.
   face({{left,lo,front},{left,lo,back},{left,hi,back},{left,hi,front}},{1,0,0},dark)
   face({{right,lo,back},{right,lo,front},{right,hi,front},{right,hi,back}},{-1,0,0},dark)
   face({{left,hi,back},{right,hi,back},{right,hi,front},{left,hi,front}},{0,-1,0},pale)
   face({{left,lo,front},{right,lo,front},{right,lo,back},{left,lo,back}},{0,1,0},dark)
  end
  -- Exclude native east-side return and floor column from the front plinth.
  mapped({sx+1,sy+37,sx+30,sy+39},function(u,v)return{x+.06+u*1.88,g+.065-v*.065,front+.002}end,{0,0,1})
  for _,q in ipairs{{lower,29,31},{upper,21,23}}do
   local hh,r,R=q[1],q[2],q[3]
   box(x,z,x+2,front,g+hh-.055,g+hh,dark)
   -- Neutral native frame donors only: source ends overlap glass/floor pixels.
   face({{x,g+hh+.002,z},{x+2,g+hh+.002,z},{x+2,g+hh+.002,front},{x,g+hh+.002,front}},{0,1,0},donor(sx+3,sy+21))
   face({{x,g+hh-.055,front+.002},{x+2,g+hh-.055,front+.002},{x+2,g+hh,front+.002},{x,g+hh,front+.002}},{0,0,1},pale)
  end
  -- Narrow upright ends; top is open, not a giant solid lid hiding the stock.
  for _,dx in ipairs{0,1.91}do
   box(x+dx,z,x+dx+.09,front,g+.36,g+1.17,dark)
   box(x+dx-.001,z+.04,x+dx+.091,front-.04,g+.40,g+1.13,pale)
  end
  local function item(column,l,r,top,bottom,base,height)
   -- One common product envelope: aligned columns, identical depth/rim treatment.
   local X=x+.30+(column-1)*.50;local XX=X+.40;local zz,ZZ=z+.15,z+.45
   local lo,hi=g+base,g+base+height;local rim=.015
   box(X,zz,XX,ZZ,lo,hi,dark)
   local colorRow=top+(top==23 and 2 or 1)
   local capUV=donor(sx+l+1,sy+colorRow)
   if top~=23 then capUV=donor(sx+l+2,sy+colorRow)end
   face({{X+rim,hi+.002,zz+rim},{XX-rim,hi+.002,zz+rim},{XX-rim,hi+.002,ZZ-rim},{X+rim,hi+.002,ZZ-rim}},{0,1,0},capUV)
   -- Complete native front bands, bounded by the same slim frame on every package.
   mapped({sx+l+1,sy+top+1,sx+r-1,sy+bottom},function(u,v)return{X+rim+u*(XX-X-2*rim),hi-rim-v*(height-2*rim),ZZ+.002}end,{0,0,1})
   for yy=top+1,bottom-1 do
    local a=(yy-top-1)/(bottom-top-1);local B=(yy-top)/(bottom-top-1)
    local H=hi-rim-a*(height-2*rim);local L=hi-rim-B*(height-2*rim)
    local sample=yy<top+3 and l+2 or l+1;local uv=donor(sx+sample,sy+yy)
    for _,xx in ipairs{X-.002,XX+.002}do
     face({{xx,L,zz+rim},{xx,L,ZZ-rim},{xx,H,ZZ-rim},{xx,H,zz+rim}},{xx<X and -1 or 1,0,0},uv)
    end
    face({{X+rim,L,zz-.002},{XX-rim,L,zz-.002},{XX-rim,H,zz-.002},{X+rim,H,zz-.002}},{0,0,-1},uv)
   end
  end
  for i,l in ipairs{4,12,20}do
   local top=rear and 10 or(i==2 and 6 or 2)
   item(i,l,l+7,top,21,upper,.50)
  end
  for i,l in ipairs{5,13,21}do item(i,l,l+6,23,29,lower,.24)end

 end
 if not st.prize then
  for _,x in ipairs{0,5,6,11,12,17}do for y=6,10 do
   local west=x==5 or x==11 or x==17;local sx,sy=x*16,y*16
   local dark=donor(95,97);local edge=donor(89,84);local body=donor(89,90)
   -- d runs from back seam toward the seat; cap, sloped face and control ledge are separate.
   local function pos(d,h,v)return{west and x+1-d or x+d,g+h,y+.035+v*.93}end
   local profile={{0,.08},{.94,.08},{.94,.52},{.77,.64},{.53,1.15},{0,1.15}}
   -- Contextual orange end panels follow the complete cabinet profile, not a rectangular block.
   for _,v in ipairs{0,1}do
    local n={0,0,v==0 and -1 or 1};local center=pos(.43,.56,v)
    for i,a in ipairs(profile)do local b=profile[i%#profile+1];face({center,pos(a[1],a[2],v),pos(b[1],b[2],v),center},n,edge)end
    local inset={{.035,.12},{.90,.12},{.90,.49},{.735,.61},{.50,1.11},{.035,1.11}}
    local vv=v==0 and -.001 or 1.001;local c=pos(.43,.56,vv)
    for i,a in ipairs(inset)do local b=inset[i%#inset+1];face({c,pos(a[1],a[2],vv),pos(b[1],b[2],vv),c},n,body)end
   end
   local function surface(d,D,lo,hi,uv)
    face({pos(d,lo,0),pos(D,hi,0),pos(D,hi,1),pos(d,lo,1)},{west and -(lo-hi)or lo-hi,D-d,0},uv)
   end
   surface(0,0,.08,1.15,edge)
   surface(.94,.94,.08,.52,edge)
   -- Native source extends fourteen pixels north of its behavior cell.
   local l,r=west and 9 or 0,west and 16 or 7
   mapped({sx+l,sy-14,sx+r,sy+2},function(u,v)return pos(west and(1-u)*.53 or u*.53,1.15,v)end,{0,1,0})
   -- Native green face and three control buttons: each keeps a separate surface.
   local function panel(d,D,h,H,v,V,uv,n)
    face({pos(d,h,v),pos(D,H,v),pos(D,H,V),pos(d,h,V)},n,uv)
   end
   local sn={west and -.51 or .51,.24,0}
   local function screen(t,T,v,V,uv)panel(.53+t*.24,.53+T*.24,1.15-t*.51,1.15-T*.51,v,V,uv,sn)end
   screen(0,.06,0,1,edge);screen(.94,1,0,1,edge)
   screen(.06,.94,0,.045,edge);screen(.06,.94,.955,1,edge)
   screen(.06,.94,.045,.955,donor(86,94))
   -- Full cream key deck, native three white/grey/coral button stacks at y92,96,100.
   panel(.77,.94,.64,.52,0,1,donor(83,95),{west and -.12 or .12,.17,0})
   for _,v in ipairs{.20,.50,.80}do
    local a=pos(.81,.625,v-.065);local b=pos(.88,.625,v+.065)
    box(math.min(a[1],b[1]),a[3],math.max(a[1],b[1]),b[3],g+.60,g+.655,donor(84,93))
    face({pos(.81,.657,v-.065),pos(.88,.657,v-.065),pos(.88,.657,v+.065),pos(.81,.657,v+.065)},{0,1,0},donor(84,92))
   end
   -- Lower white-framed dark return is below the buttons, not painted on the lid.
   panel(.941,.941,.47,.31,.12,.88,donor(81,94),{west and -1 or 1,0,0})
   panel(.942,.942,.44,.34,.17,.83,donor(82,96),{west and -1 or 1,0,0})
   surface(0,.94,.08,.08,dark)
  end end
 end
end
return M
