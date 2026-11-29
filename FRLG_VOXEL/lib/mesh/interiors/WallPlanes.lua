local V=...
local Admission=V.require("data/InteriorWallProfile")
local HouseNativePlants=V.require("mesh/interiors/HouseNativePlants")
local HouseRearPassage=V.require("mesh/interiors/HouseRearPassage")
local HouseDamagedWall=V.require("mesh/interiors/HouseDamagedWall")
local HouseDamagedPlants=V.require("mesh/interiors/HouseDamagedPlants")
local BikeShopWall=V.require("mesh/interiors/BikeShopWall")
local CeruleanGymWall=V.require("mesh/interiors/CeruleanGymWall")
local SeaCottageWall=V.require("mesh/interiors/SeaCottageWall")
local ProjectedWallpaper=V.require("mesh/interiors/ProjectedWallpaper")
local GatePassageWall=V.require("mesh/interiors/GatePassageWall")
local UndergroundNativePlants=V.require("mesh/interiors/UndergroundNativePlants")
local dayCareFixtures,undergroundEntranceFixtures
local Tunnel=V.require("mesh/interiors/UndergroundTunnel")
local ShipKitchen=V.require("mesh/interiors/ShipKitchen")
local ShipCabin=V.require("mesh/interiors/ShipCabin")
local Route11NativePlants=V.require("mesh/interiors/Route11NativePlants")
local SchoolPlants=V.require("mesh/interiors/SchoolNativePlants")
local DepartmentWall=V.require("mesh/interiors/DepartmentWall")
local CinnabarLabWall=V.require("mesh/interiors/CinnabarLabWall")
local GameCornerWall=V.require("mesh/interiors/GameCornerWall")
local HospitalityWall=V.require("mesh/interiors/HospitalityWall")
local CondoWall=V.require("mesh/interiors/CondoWall")
local SafariServiceWall=V.require("mesh/interiors/SafariServiceWall")
local LinkRoomWall=V.require("mesh/interiors/LinkRoomWall")
local ColosseumWall=V.require("mesh/interiors/ColosseumWall")
local ElevatorWall=V.require("mesh/interiors/ElevatorWall")
local Route2Gate=V.require("mesh/interiors/Route2Gate")
local Route11Doors=V.require("mesh/interiors/Route11Doors")
local Route12Gate=V.require("mesh/interiors/Route12Gate")
local M={}
function M.completeRoom(ctx)local p=M.profile(ctx);return p and p.tunnelShell or false end
function M.profile(ctx)
 return Admission.forEnv(ctx.env)
end
function M.shipCabin(ctx)
 local admitted={FR_SSANNE_1F_ROOM1=true,FR_SSANNE_1F_ROOM2=true,FR_SSANNE_1F_ROOM3=true,FR_SSANNE_1F_ROOM4=true,FR_SSANNE_1F_ROOM5=true,FR_SSANNE_1F_ROOM6=true,FR_SSANNE_1F_ROOM7=true}
 return admitted[ctx.env.mapId]and M.profile(ctx)~=nil
end
function M.shipRoom(ctx)
 local rooms={FR_SSANNE_2F_ROOM1=true,FR_SSANNE_2F_ROOM2=true,FR_SSANNE_2F_ROOM3=true,FR_SSANNE_2F_ROOM4=true,FR_SSANNE_2F_ROOM5=true,FR_SSANNE_2F_ROOM6=true,FR_SSANNE_B1F_ROOM1=true,FR_SSANNE_B1F_ROOM2=true,FR_SSANNE_B1F_ROOM3=true,FR_SSANNE_B1F_ROOM4=true,FR_SSANNE_B1F_ROOM5=true,FR_SSANNE_2F_CORRIDOR=true,FR_SSANNE_3F_CORRIDOR=true,FR_SSANNE_B1F_CORRIDOR=true,FR_SSANNE_CAPTAINS_OFFICE=true,FR_SSANNE_KITCHEN=true,FR_SSANNE_1F_CORRIDOR=true}
 return rooms[ctx.env.mapId]and M.profile(ctx)~=nil
end
function M.shipUpperCabin(ctx)
 local rooms={FR_SSANNE_2F_ROOM1=true,FR_SSANNE_2F_ROOM2=true,FR_SSANNE_2F_ROOM3=true,FR_SSANNE_2F_ROOM4=true,FR_SSANNE_2F_ROOM5=true,FR_SSANNE_2F_ROOM6=true,FR_SSANNE_B1F_ROOM1=true,FR_SSANNE_B1F_ROOM2=true,FR_SSANNE_B1F_ROOM3=true,FR_SSANNE_B1F_ROOM4=true,FR_SSANNE_B1F_ROOM5=true}
 return rooms[ctx.env.mapId]and M.profile(ctx)~=nil
end
-- Ship scene-border pixels are not standing wallpaper. This exact room's
-- upper652 is projected border/cap; lower660/642 owns the full standing face.
function M.shipBands(ctx,L,ax,az,bx,bz,g,y0,y1,rL,nx,ny,nz)
 if not M.shipRoom(ctx)and not M.shipCabin(ctx)then return false end
 local cabin=M.shipCabin(ctx)or M.shipUpperCabin(ctx)
 if cabin then
  local dx,dz=bx-ax,bz-az;local len=math.sqrt(dx*dx+dz*dz)
  if len>1.000001 then
   for k=0,math.ceil(len)-1 do local a,b=k/len,math.min(k+1,len)/len
    M.shipBands(ctx,L,ax+dx*a,az+dz*a,ax+dx*b,az+dz*b,g,y0,y1,rL,nx,ny,nz)
   end
   return true
  end
 end
 local lower=ctx.env.underRect(M.shipUpperCabin(ctx)and 658 or(M.shipCabin(ctx)and 657 or(ctx.env.mapId=='FR_SSANNE_CAPTAINS_OFFICE'and 763 or 660)))
 -- Preserve the actual native porthole faces, not the surrounding void caps.
 for _,mid in ipairs(M.shipUpperCabin(ctx)and {658,827}or(cabin and {657,826}or{642,660,763,755,756}))do
  local q=ctx.env.underRect(mid)
  if rL and math.abs(rL[2]-q[2])<1e-7 and math.abs(rL[4]-q[4])<1e-7 and rL[1]>=q[1]-1e-7 and rL[3]<=q[3]+1e-7 then lower=rL end
 end
 local port=ctx.env.underRect(642)
 local isPort=not cabin and rL and math.abs(rL[1]-port[1])<1e-7 and math.abs(rL[2]-port[2])<1e-7 and math.abs(rL[3]-port[3])<1e-7
 if isPort then lower=ctx.env.underRect(660)end
 for _,b in ipairs{{lower,g,g+ctx.WH,0,1}}do
  local lo,hi=math.max(y0,b[2]),math.min(y1,b[3])
  if hi>lo then
   local r=b[1];local va=b[4]+(b[3]-hi)/(b[3]-b[2])*(b[5]-b[4]);local vb=b[4]+(b[3]-lo)/(b[3]-b[2])*(b[5]-b[4])
   ctx:vquad(L,ax,az,bx,bz,lo,hi,r[1],r[3],r[2]+(r[4]-r[2])*va,r[2]+(r[4]-r[2])*vb,nx,ny,nz)
  end
 end
 if isPort then
  local dx,dz=bx-ax,bz-az;local len=math.sqrt(dx*dx+dz*dz)
  if len>.01 then
   local inset=(len-.6)/2/len;local lo,hi=math.max(y0,g+.7),math.min(y1,g+1.3)
   if hi>lo then local r=ctx.env.subRect(port,4/16,3/16,12/16,13/16)
    ctx:vquad(L,ax+dx*inset+nx*.002,az+dz*inset+nz*.002,bx-dx*inset+nx*.002,bz-dz*inset+nz*.002,lo,hi,r[1],r[3],r[2],r[4],nx,ny,nz)
   end
  end
 end
 return true
end
function M.cap(ctx)
 local p=M.profile(ctx);local q=p and p.capTexel
 if not q then return nil end
 local r=ctx.env.underRect(q[1]);if not r then return nil end
 local u=(q[2]+.5)/16;local v=(q[3]+.5)/16
 return ctx.env.subRect(r,u,v,u,v)
end
-- A ceiling pigment does not recolor the wall cap, wallpaper or fixtures.
function M.ceiling(ctx)
 local p=M.profile(ctx);local q=p and p.ceilingTexel
 if not q then return nil end
 local r=ctx.env.underRect(q[1]);local pixels=ctx:tex(q[1])
 if not r or not pixels then return nil end
 local u=(q[2]+.5)/16;local v=(q[3]+.5)/16
 return {uv=ctx.env.subRect(r,u,v,u,v),rgb=pixels[q[3]*16+q[2]+1],from='native-profile-ceiling'}
end
function M.lamp(ctx)
 local p=M.profile(ctx);local q=p and p.lampTexels
 if not q then return nil end
 local r=ctx.env.underRect(q[1]);local pixels=ctx:tex(q[1])
 if not r or not pixels then return nil end
 local function uv(x,y)local u=(x+.5)/16;local v=(y+.5)/16;return ctx.env.subRect(r,u,v,u,v)end
 return {uv=uv(q[2],q[3]),rgb=pixels[q[3]*16+q[2]+1],frameUv=uv(q[4],q[5]),from='native-profile-fixture'}
end
function M.owns(ctx,c,x,y)
 if M.profile(ctx)and DepartmentWall.admitted(ctx)then return DepartmentWall.owns(ctx,c,x,y)end
 if M.completeRoom(ctx)then return true end
 local p=M.profile(ctx);if not p then return false end
 if UndergroundNativePlants.owns(ctx,c,x,y)or Route11NativePlants.owns(ctx,c,x,y)then return true end
 if p.rearBreach and HouseDamagedPlants.owns(ctx,c,x,y)then return true end
 -- These exact-admitted portholes/emblem have misleading water/floor attrs.
 -- Own their visual source without editing native collision or pool heights.
 if p.ceruleanGymWall and((x>=1 and x<16 and y<=2)or((x==0 or x==16)and c.role=="wall"))then return true end
 if (SchoolPlants.admit(ctx)and(c.mid==649 or c.mid==650))or CondoWall.owns(ctx,c,x,y)or SafariServiceWall.owns(ctx,c,x,y)or LinkRoomWall.owns(ctx,c,x,y)or ColosseumWall.owns(ctx,c,x,y)then return true end
 if c.role~="wall"then return false end
 for _,q in ipairs(p.ownedWallCells or{})do if x==q[1]and y==q[2]and c.mid==q[3]then return true end end
 local n=p.northBand
 if n and x>=n[1]and x<n[2]and y<=1 then return true end
 for _,k in ipairs(p.corners or{})do if x==k[1]and y<=1 then return true end end
 return false
end
function M.ceilingCell(ctx,c,x,y)
 if c.stairAssembly and c.stairAssembly.profile.ship and M.profile(ctx)then return true end
 local p=M.profile(ctx);local n=p and p.northBand
 if p and DepartmentWall.admitted(ctx)and y>=2 and DepartmentWall.owns(ctx,c,x,y)then return true end
 if p and (UndergroundNativePlants.owns(ctx,c,x,y)or Route11NativePlants.owns(ctx,c,x,y))then return true end
 if p and p.ceruleanGymWall and x>=1 and x<16 and y==2 then return true end
 -- Exact-admitted north projection strips exposed by the wall plane.
 -- These are ceiling ownership anchors, not edits to native room roles.
 for _,q in ipairs(p and p.ceilingFillCells or{})do
  if x==q[1]and y==q[2]and c.mid==q[3]then return true end
 end
 return n and not(p.corners and #p.corners>0) and y==1 and n[3]<=y and M.owns(ctx,c,x,y) or false
end
-- Visual projection repair only: raw height, elevation, collision and navigation stay native.
function M.closedDownstairs(ctx,c,x,y)
 local p=M.profile(ctx)
 -- Department lateral flights end at a side warp, not an upward ceiling
 -- shaft. Cover their exact admitted source cells, retaining the floor wells.
 if p and DepartmentWall.admitted(ctx)then
  local a=c.stairAssembly;return a and a.profile.department==true or false
 end
 if p and (ctx.mapId=='FR_SAFFRON_CITY_COPYCATS_HOUSE_1F' or ctx.mapId=='FR_SAFFRON_CITY_COPYCATS_HOUSE_2F')then
  if x==10 and y==2 and ((ctx.mapId=='FR_SAFFRON_CITY_COPYCATS_HOUSE_1F'and c.mid==242)or(ctx.mapId=='FR_SAFFRON_CITY_COPYCATS_HOUSE_2F'and c.mid==220))then return true end
  local a=c.stairAssembly;return a and a.profile.copycatRoom==ctx.mapId or false
 end
 if p and (ctx.mapId=='FR_ROUTE_11_EAST_ENTRANCE_2F' or ctx.mapId=='FR_ROUTE_12_NORTH_ENTRANCE_2F' or ctx.mapId=='FR_ROUTE_16_NORTH_ENTRANCE_2F' or ctx.mapId=='FR_ROUTE_18_EAST_ENTRANCE_2F' or ctx.mapId=='FR_ROUTE_15_WEST_ENTRANCE_2F') then
  local a=c.stairAssembly;return a and a.profile.route11==true and a.profile.down==true or false
 end
 if p and (ctx.mapId=='FR_ROUTE_11_EAST_ENTRANCE_1F' or ctx.mapId=='FR_ROUTE_18_EAST_ENTRANCE_1F' or ctx.mapId=='FR_ROUTE_15_WEST_ENTRANCE_1F' or ctx.mapId=='FR_ROUTE_16_NORTH_ENTRANCE_1F' or ctx.mapId=='FR_ROUTE_12_NORTH_ENTRANCE_1F')then
  local a=c.stairAssembly
  return a and a.profile.route11==true and a.profile.name=='route11_east_up' or false
 end
 if not p or not UndergroundNativePlants.admit(ctx)then return false end
 if x==7 and y==4 and c.mid==692 then return true end
 return c.undergroundEntranceFixture and x>=5 and x<=6 and y>=3 and y<=5 or false
end
function M.extendCeilingBoundary(ctx,rects,nr)
 local p=M.profile(ctx)
 if p and DepartmentWall.admitted(ctx)then
  local ins=ctx.ins or .06
  for i=1,nr do local r=rects[i]
   if math.abs(r[1]-ins)<1e-6 then r[1]=0 end
   if math.abs(r[3]-(13-ins))<1e-6 then r[3]=13 end
   if math.abs(r[2]-(2+ins))<1e-6 then r[2]=2 end
  end
  return true
 end
 if not p or not UndergroundNativePlants.admit(ctx)then return false end
 local changed=0;local ins=ctx.ins or .06
 -- Extend the existing roof rectangles to the authored boundary wall faces.
 -- No extra/copanar patch and no inward move into the corner plants.
 for i=1,nr do
  local r=rects[i]
  if r[2]>=2 and r[4]<=9 then
   if math.abs(r[1]-ins)<1e-6 then r[1]=0;changed=changed+1 end
   if math.abs(r[3]-(13-ins))<1e-6 then r[3]=13;changed=changed+1 end
  end
 end
 ctx.stats.undergroundCeilingBoundaryEdges=changed
 return changed>0
end
function M.ground(ctx,c,x,y)
 local p=M.profile(ctx)
 for _,q in ipairs(p and p.floorCells or{})do
  if x==q[1]and y==q[2]and c.mid==q[3]and c.hgt==q[4]then return q[5]end
 end
 return c.hgt
end
function M.groundMid(ctx,c,x,y,mid)
 local p=M.profile(ctx)
 if p and DepartmentWall.admitted(ctx)and y==5 and(c.mid==694 or c.mid==695)then return 704 end
 if p and(ctx.env.mapId=='FR_CELADON_CITY_DEPARTMENT_STORE_1F'or ctx.env.mapId=='FR_CELADON_CITY_DEPARTMENT_STORE_3F')and x==10 and y==5 and c.mid==693 then return 704 end
 if p and(ctx.env.mapId=='FR_CELADON_CITY_DEPARTMENT_STORE_3F'or ctx.env.mapId=='FR_CELADON_CITY_DEPARTMENT_STORE_5F')and(c.mid==701 or c.mid==707 or c.mid==708 or c.mid==709)then return 704 end
 if p and DepartmentWall.admitted(ctx)and c.stairAssembly and c.stairAssembly.profile.department then return 641 end
 for _,q in ipairs(p and p.floorDonors or{})do
  if x==q[1]and y==q[2]and c.mid==q[3]then return q[4]end
 end
 return mid
end
function M.behindNorth(ctx,x,y)
 if M.completeRoom(ctx)then return true end -- complete projected source ownership; floor emitted once by tunnel compiler
 local p=M.profile(ctx);local n=p and p.northBand
 return p and p.suppressBehindNorth and n and y<n[3]and x>=n[1]and x<n[2]or false
end
function M.poolProjection(ctx,x,y)
 local p=M.profile(ctx)
 return p and p.ceruleanGymWall and x>=1 and x<16 and y<2 or false
end
function M.ownsOver(ctx,c,x,y)
 if M.profile(ctx)and DepartmentWall.admitted(ctx)then
  if DepartmentWall.owns(ctx,c,x,y)or(y==5 and(c.mid==694 or c.mid==695))or((ctx.env.mapId=='FR_CELADON_CITY_DEPARTMENT_STORE_1F'or ctx.env.mapId=='FR_CELADON_CITY_DEPARTMENT_STORE_3F')and x==10 and y==5 and c.mid==693)then return true end
 end
 if M.profile(ctx)and SchoolPlants.admit(ctx)and(c.mid==649 or c.mid==650 or c.mid==641 or c.mid==642)then return true end
 if M.profile(ctx)and CondoWall.admitted(ctx)and(c.mid==720 or c.mid==721)then return true end
 if c.stairAssembly and c.stairAssembly.profile.ship and M.profile(ctx)then return true end
 if M.completeRoom(ctx)then return true end
 local p=M.profile(ctx)
 if p and (UndergroundNativePlants.owns(ctx,c,x,y)or Route11NativePlants.owns(ctx,c,x,y))then return true end
 if p and p.ceruleanGymWall and((x>=1 and x<16 and y<=2)or x==0 or x==16)then return true end
 if p and p.rearBreach and HouseDamagedPlants.owns(ctx,c,x,y)then return true end
 for _,q in ipairs(p and p.ownedOverCells or{})do if x==q[1]and y==q[2]and c.mid==q[3]then return true end end
 return false
end
function M.ownsDoor(ctx,x,y)
 local p=M.profile(ctx)
 return p and ((p.rearPassage and x==3 and y==1)or(p.rearBreach and x==4 and y==1)or(p.gatePassageWall and x>=(Route2Gate.admitted(ctx)and 6 or Route12Gate.admitted(ctx)and 4 or 3) and x<=(Route2Gate.admitted(ctx)and 8 or Route12Gate.admitted(ctx)and 6 or 5) and y==1)) or false
end
function M.buildDoor(ctx,slot,st)
 local p=M.profile(ctx)
 if p and Route12Gate.buildSlot(ctx,slot,st)then return true end
 if p and Route2Gate.buildSlot(ctx,slot,st)then return true end
 if p and Route11Doors.buildSlot(ctx,slot,st)then return true end
 return p and p.gatePassageWall and GatePassageWall.buildSlot(ctx,slot,st)or false
end
function M.groundPatch(ctx,c,x,y,g,L,hquad)
 if M.profile(ctx)and ctx.env.mapId=='FR_CELADON_CITY_HOTEL'and x<2 and y<=3 then
  if y>=2 then hquad(L,x,y,x+1,y+1,g,ctx.env.underRect(670))end
  return true
 end
 if M.profile(ctx)and DepartmentWall.admitted(ctx)then
  -- Projected staircase source rows behind the rear plane are not floor.
  if y<2 then return true end
  if ctx.env.mapId=='FR_CELADON_CITY_DEPARTMENT_STORE_1F'and y<5 then
   local a,b=math.max(x,1.75),math.min(x+1,10.25)
   if a>=b then return true end
   if a~=x or b~=x+1 then
    local r=ctx.env.underRect(M.groundMid(ctx,c,x,y,c.groundMid or c.mid))
    hquad(L,a,y,b,y+1,g,ctx.env.subRect(r,a-x,0,b-x,1));return true
   end
  end
 end
 if c.undergroundEntranceFixture then
  undergroundEntranceFixtures=undergroundEntranceFixtures or V.require("mesh/interiors/props/UndergroundEntranceFixtures")
  if undergroundEntranceFixtures.ground(ctx,c,x,y,g,L,hquad)then return true end
 end
 local p=M.profile(ctx)
 if p and ctx.env.mapId=="FR_LAVENDER_TOWN_VOLUNTEER_POKEMON_HOUSE" and V.require("mesh/interiors/props/VolunteerFixtures").ground(ctx,c,x,y,g,L,hquad) then return true end
 if p and p.wallSourceRows and ctx.env.mapId=="FR_ROUTE_5_POKEMON_DAY_CARE" then
  dayCareFixtures=dayCareFixtures or V.require("mesh/interiors/props/DayCareFixtures")
  if dayCareFixtures.ground(ctx,c,x,y,g,L,hquad)then return true end
 end
 if p and p.rearBreach and HouseDamagedPlants.groundPatch(ctx,c,x,y,g,L,hquad)then return true end
 for _,q in ipairs(p and p.floorPatches or{})do if x==q[1]and y==q[2]and c.mid==q[3]then
  local source,donor=ctx.env.underRect(q[3]),ctx.env.underRect(q[4]);if not source or not donor then return false end
  local a,b=q[5]/16,q[6]/16
  local function part(lo,hi,r)if hi>lo then hquad(L,x,y+lo,x+1,y+hi,g,ctx.env.subRect(r,0,lo,1,hi))end end
  part(0,a,source);part(a,b,donor);part(b,1,source);return true
 end end
 return false
end
function M.bind(ctx)
 local p=M.profile(ctx);if not p then return end
 if M.shipRoom(ctx)or M.shipCabin(ctx)then
  ctx.paper=function(self,L,ax,az,bx,bz,g,y0,y1,s0,nx,ny,nz)
   return M.shipBands(self,L,ax,az,bx,bz,g,y0,y1,nil,nx,ny,nz)
  end
 end
 if p.bikeShopWall then BikeShopWall.bind(ctx)end
 if p.ceruleanGymWall then CeruleanGymWall.bind(ctx)end
 if p.seaCottageWall then SeaCottageWall.bind(ctx)end
 if p.wallSourceRows then ProjectedWallpaper.bind(ctx,p)end
 ElevatorWall.bind(ctx,p)
 if p.gatePassageWall then if Route12Gate.admitted(ctx)then Route12Gate.bind(ctx)else GatePassageWall.bind(ctx)end end
 if p.paperSourceX then
  local up,lo=ctx:at(p.paperSourceX,0),ctx:at(p.paperSourceX,1)
  ctx.U,ctx.L=ctx.env.underRect(up.mid),ctx.env.underRect(lo.mid)
  ctx.wp={tier='A',up=up.mid,lo=lo.mid}
  if p.paperTexelColumn then
   local u=(p.paperTexelColumn+.5)/16
   ctx.U=ctx.env.subRect(ctx.U,u,0,u,1);ctx.L=ctx.env.subRect(ctx.L,u,0,u,1)
   ctx.wp.tier='B';ctx.wp.col=p.paperTexelColumn
  end
  if ctx.env.IN then ctx.env.IN.wallUpper,ctx.env.IN.wallLower=up.mid,lo.mid end
 end
 for _,k in ipairs(p.corners or{})do
  local c=ctx:at(k[1],2)
  if c then c.groundMid=ctx.floorMid end
 end
end
function M.side(ctx,c,x,y,g,dname)
 if M.profile(ctx)and CinnabarLabWall.admitted(ctx)then return true end
 if M.profile(ctx)and GameCornerWall.admitted(ctx)then return true end
 if M.profile(ctx)and ctx.env.mapId=='FR_CELADON_CITY_RESTAURANT'then
  local width=15
  if(dname=='left'and x==0)or(dname=='right'and x==width-1)then return true end
 end
 if M.profile(ctx)and DepartmentWall.admitted(ctx)then return DepartmentWall.owns(ctx,c,x,y)end
 if CondoWall.admitted(ctx)and((x==0 and dname=="left")or(x==14 and dname=="right"))then return true end
 if M.completeRoom(ctx)then return true end
 local p=M.profile(ctx);if not p then return false end
 if HospitalityWall.owns(ctx,c,x,y)or CondoWall.owns(ctx,c,x,y)or SafariServiceWall.owns(ctx,c,x,y)or LinkRoomWall.owns(ctx,c,x,y)or ColosseumWall.owns(ctx,c,x,y)then return true end
 local n=p.northBand
 if p.boundarySides and n and((dname=="left"and x==n[1])or(dname=="right"and x==n[2]-1))then
  g=M.ground(ctx,c,x,y) -- projected bed/floor offsets must not raise the side-wall course
  local west=dname=="left";local edge=west and x or x+1;local outer=edge+(west and -ctx.ins or ctx.ins)
  local L=ctx.env.opaque;local nx=west and 1 or -1
  local az,bz=west and y+1 or y,west and y or y+1
  local sx,sy,sz=ctx:shadeN(nx,0);ctx:paper(L,edge,az,edge,bz,g,g,g+ctx.WH,0,sx,sy,sz)
  sx,sy,sz=ctx:shadeN(-nx,0);ctx:paper(L,outer,bz,outer,az,g,g,g+ctx.WH,0,sx,sy,sz)
  local cap=ctx:capUv();if cap then ctx:hquad(L,math.min(edge,outer),y,math.max(edge,outer),y+1,g+ctx.WH,cap)end
  -- Fill the existing south-wall inset at the corner; never leave an open seam.
  local below=ctx:at(x,y+1)
  if not below or below.exitFrame then
   sx,sy,sz=ctx:shadeN(0,-1)
   ctx:paper(L,math.max(edge,edge+nx*ctx.ins),y+1-ctx.ins,math.min(edge,edge+nx*ctx.ins),y+1-ctx.ins,g,g,g+ctx.WH,0,sx,sy,sz)
   if cap then ctx:hquad(L,math.min(edge,edge+nx*ctx.ins),y+1-ctx.ins,math.max(edge,edge+nx*ctx.ins),y+1,g+ctx.WH,cap)end
  end
  return true
 end
 for _,k in ipairs(p.corners or{})do
  if x==k[1]and y==2 and dname==(k[2]==1 and "left"or"right")then
   local px=k[2]==1 and x+ctx.ins or x+1-ctx.ins
   local sx,sy,sz=ctx:shadeN(k[2],0)
   local join=(p.cornerFrontZ or 1.94)+1
   ctx:paper(ctx.env.opaque,px,join,px,3,g,g,g+ctx.WH,0,sx,sy,sz)
   local cap=ctx:capUv();if cap then ctx:hquad(ctx.env.opaque,math.min(px,x+(k[2]==1 and 0 or 1)),join,math.max(px,x+(k[2]==1 and 0 or 1)),3,g+ctx.WH,cap)end
   return true
  end
 end
 return false
end
-- The Museum pilaster occupies 38 native rows. The last six are painted into
-- the walkable floor. Split the ornament at its mouldings and raise the foot.
local function museumPilaster(ctx,list,x,z,g)
 local function course(mid,first,last,top,bottom,inset,depth)
  local base=ctx.env.underRect(mid)
  local function strip(left,right)
   return ctx.env.subRect(base,left/16,first/16,right/16,last/16)
  end
  local function face(ax,az,bx,bz,uv,nx,nz)
   ctx:vquad(list,ax,az,bx,bz,g+bottom,g+top,uv[1],uv[3],uv[2],uv[4],nx,0,nz)
  end
  local left,right,front=x+inset,x+1-inset,z+depth
  face(left,front,right,front,strip(0,16),0,1)
  face(left,z,left,front,strip(0,3),-1,0)
  face(right,front,right,z,strip(13,16),1,0)
  -- Sample only the moulding edge across the horizontal return.
  local cap=ctx.env.subRect(base,0,(first+.5)/16,1,(first+.5)/16)
  ctx:hquad(list,left,z,right,front,g+top,cap)
 end
 local h=ctx.WH
 course(701,0,8,h,h*30/38,0,.30)
 course(701,8,16,h*30/38,h*22/38,.055,.20)
 course(709,0,16,h*22/38,h*6/38,.055,.20)
 course(710,0,6,h*6/38,0,0,.31)
 -- Close the underside of the wider capital where it projects over the shaft.
 local r=ctx.env.underRect(701)
 local soffit=ctx.env.subRect(r,.25,7.5/16,.75,7.5/16)
 ctx:hquad(list,x+1,z,x,z+.30,g+h*30/38,soffit,0,-1,0)
end
-- The wide cream pieces are room dividers, not vertical wall columns.
-- Source rows8..44 are the long cap;44..60 are its standing end.
-- The complete east divider supplies the matching art hidden by the left PC.
local function centerDivider(ctx,list,x,z,g)
 local bottom,top=g,g+1.15
 local left,right,rear=x+.03125,x+.96875,z+.02
 local front=x==3 and 3.55 or 3.75
 local used=0
 for _,p in ipairs{{727,8,16},{735,0,16},{743,0,12}}do
  local rect=ctx.env.underRect(p[1]);local rows=p[3]-p[2]
  local uv=ctx.env.subRect(rect,1/16,p[2]/16,1,p[3]/16)
  ctx:hquad(list,left,rear+(front-rear)*used/36,right,rear+(front-rear)*(used+rows)/36,top,uv)
  used=used+rows
 end
 used=0
 for _,p in ipairs{{743,12,16},{751,0,12}}do
  local rect=ctx.env.underRect(p[1]);local rows=p[3]-p[2]
  local hi=top-(top-bottom)*used/16
  local lo=top-(top-bottom)*(used+rows)/16
  local function crop(a,b)return ctx.env.subRect(rect,a/16,p[2]/16,b/16,p[3]/16)end
  local function face(ax,az,bx,bz,uv,nx,nz)
   ctx:vquad(list,ax,az,bx,bz,lo,hi,uv[1],uv[3],uv[2],uv[4],nx,0,nz)
  end
  face(left,front,right,front,crop(1,16),0,1)
  -- Native central end pigment/courses reconstruct the unseen long sides.
  face(left,rear,left,front,crop(4,13),-1,0)
  face(right,front,right,rear,crop(4,13),1,0)
  face(right,rear,left,rear,crop(1,16),0,-1)
  used=used+rows
 end
 local r=ctx.env.underRect(751)
 local sole=ctx.env.subRect(r,7.5/16,4.5/16,7.5/16,4.5/16)
 ctx:hquad(list,right,rear,left,front,bottom,sole,0,-1,0)
end
-- Native school-family wall: the chalkboard section has the same 25 standing
-- source rows, offset 8px at BOTH cap and floor contact. It projects, not grows.
local function schoolNorth(ctx,p,L,cap)
 local g=.75;local top=g+ctx.WH;local rear=2-ctx.ins
 local function wallpaper(ax,az,bx,bz,nx,nz)
  ProjectedWallpaper.paper(ctx,p,L,ax,az,bx,bz,g,g,top,0,nx,0,nz)
 end
 local function front(x0,x1,z,first,last)
  local x=x0
  while x<x1-.00001 do
   local cellX=math.floor(x);local X=math.min(x1,cellX+1)
   for row=math.floor(first/16),math.floor((last-1)/16)do
    local a,b=math.max(first,row*16),math.min(last,(row+1)*16)
    local c=ctx:at(cellX,row);local r=ctx.env.underRect(c.mid)
    local uv=ctx.env.subRect(r,x-cellX,(a-row*16)/16,X-cellX,(b-row*16)/16)
    ctx:vquad(L,x,z,X,z,g+ctx.WH*(last-b)/(last-first),g+ctx.WH*(last-a)/(last-first),uv[1],uv[3],uv[2],uv[4],0,0,1)
   end
   x=X
  end
 end
 front(0,3.5,2,7,32)
 front(3.5,6.5,2.5,15,40)
 front(6.5,8,2,7,32)
 wallpaper(8,2,10,2,0,1) -- continuous backing behind the separate bookcase
 wallpaper(3.5,2,3.5,2.5,-1,0)
 wallpaper(6.5,2.5,6.5,2,1,0)
 wallpaper(10,rear,0,rear,0,-1)
 for _,q in ipairs{{0,3.5,2},{3.5,6.5,2.5},{6.5,10,2}}do
  ctx:hquad(L,q[1],rear,q[2],q[3],top,cap)
 end
 ctx.stats.schoolChalkProjection=.5
end
function M.emit(ctx)
 if M.completeRoom(ctx)then Tunnel.emit(ctx);return end
 local p=M.profile(ctx);if not p then return end
 if SchoolPlants.admit(ctx)then SchoolPlants.emit(ctx)end
 if DepartmentWall.admitted(ctx)then DepartmentWall.emit(ctx,p);return end
 if CinnabarLabWall.admitted(ctx)then CinnabarLabWall.emit(ctx,p);return end
 if GameCornerWall.admitted(ctx)then GameCornerWall.emit(ctx,p);return end
 if HospitalityWall.admitted(ctx)then HospitalityWall.emit(ctx,p);return end
 if CondoWall.admitted(ctx)then CondoWall.emit(ctx,p);return end
 if LinkRoomWall.admitted(ctx)then LinkRoomWall.emit(ctx,p);return end
 if p.gatePassageWall then if Route2Gate.admitted(ctx)then
  Route2Gate.emit(ctx,p);Route11NativePlants.emit(ctx)
  for _,x in ipairs{1,13}do local c=ctx:at(x,2);M.side(ctx,c,x,2,c.hgt,x==1 and 'left'or'right')end
 elseif Route12Gate.admitted(ctx)then Route12Gate.emit(ctx,p)else GatePassageWall.emit(ctx,p)end;return end
 if ctx.env.mapId=="FR_SSANNE_KITCHEN"then ShipKitchen.emit(ctx)end
 local L=ctx.env.opaque;local n=p.northBand;local cap=ctx:capUv();local atlas=ctx.env.atlas
 if ctx.mapId=='FR_ROUTE_16_NORTH_ENTRANCE_1F'then
  -- Keep the native partition footprint between two distinct corridors.
  -- Projected white cap rows90..100 are not standing wallpaper or floor.
  local g=.75;local back,front=6,8
  ctx:paper(L,1,front,12,front,g,g,g+ctx.WH,0,0,0,1)
  ctx:paper(L,12,back,1,back,g,g,g+ctx.WH,0,0,0,-1)
  ctx:paper(L,1,back,1,front,g,g,g+ctx.WH,0,-1,0,0)
  ctx:paper(L,12,front,12,back,g,g,g+ctx.WH,0,1,0,0)
  if cap then ctx:hquad(L,1,back,12,front,g+ctx.WH,cap)end
 -- The east window is native OVER art; its UNDER is plain wallpaper.
 -- Preserve the complete foreground on the same deprojected wall plane.
 for _,q in ipairs{{8,0,10,10,16,664,2,10},{8,0,11,10,11,664,2,10},{8,0,11,11,15,664,3,11},{8,0,11,15,16,664,0,1},{8,0,12,10,11,664,2,10},{8,0,12,11,14,664,3,11},{8,0,12,14,16,664,0,1},{8,0,13,10,11,664,2,10},{8,0,13,11,13,664,3,13},{8,0,13,13,15,664,0,1},{8,0,13,15,16,664,3,13},{8,0,14,10,11,664,2,10},{8,0,14,11,12,664,3,13},{8,0,14,12,14,664,0,1},{8,0,14,14,15,664,3,13},{8,0,14,15,16,664,10,11},{8,0,15,10,11,664,2,10},{8,0,15,11,13,664,0,1},{8,0,15,13,14,664,3,13},{8,0,15,14,15,664,10,11},{8,0,15,15,16,664,3,13},{9,0,10,0,14,664,2,10},{9,0,11,0,1,664,0,1},{9,0,11,1,2,664,3,11},{9,0,11,2,3,664,10,11},{9,0,11,3,13,664,3,11},{9,0,11,13,14,664,2,10},{9,0,12,0,1,664,3,11},{9,0,12,1,2,664,10,11},{9,0,12,2,12,664,3,11},{9,0,12,12,13,664,10,11},{9,0,12,13,14,664,2,10},{9,0,13,0,1,664,10,11},{9,0,13,1,11,664,3,13},{9,0,13,11,12,664,10,11},{9,0,13,12,13,664,0,1},{9,0,13,13,14,664,2,10},{9,0,14,0,10,664,3,13},{9,0,14,10,11,664,10,11},{9,0,14,11,13,664,0,1},{9,0,14,13,14,664,2,10},{9,0,15,0,9,664,3,13},{9,0,15,9,10,664,10,11},{9,0,15,10,12,664,0,1},{9,0,15,12,13,664,10,11},{9,0,15,13,14,664,2,10},{8,1,0,10,11,664,2,10},{8,1,0,11,12,664,0,1},{8,1,0,12,13,664,3,13},{8,1,0,13,14,664,10,11},{8,1,0,14,16,664,3,13},{8,1,1,10,11,664,2,10},{8,1,1,11,12,664,3,13},{8,1,1,12,13,664,10,11},{8,1,1,13,16,664,3,13},{8,1,2,10,11,664,2,10},{8,1,2,11,12,664,10,11},{8,1,2,12,16,664,3,13},{8,1,3,10,11,664,2,10},{8,1,3,11,16,664,3,13},{8,1,4,10,11,664,2,10},{8,1,4,11,16,664,3,11},{8,1,5,10,11,664,2,10},{8,1,5,11,16,664,0,1},{8,1,6,10,11,664,2,10},{8,1,6,11,16,664,0,1},{9,1,0,0,8,664,3,13},{9,1,0,8,9,664,10,11},{9,1,0,9,11,664,0,1},{9,1,0,11,12,664,10,11},{9,1,0,12,13,664,3,13},{9,1,0,13,14,664,2,10},{9,1,1,0,7,664,3,13},{9,1,1,7,8,664,10,11},{9,1,1,8,10,664,0,1},{9,1,1,10,11,664,10,11},{9,1,1,11,13,664,3,13},{9,1,1,13,14,664,2,10},{9,1,2,0,6,664,3,13},{9,1,2,6,7,664,10,11},{9,1,2,7,9,664,0,1},{9,1,2,9,10,664,10,11},{9,1,2,10,13,664,3,13},{9,1,2,13,14,664,2,10},{9,1,3,0,5,664,3,13},{9,1,3,5,6,664,10,11},{9,1,3,6,8,664,0,1},{9,1,3,8,9,664,10,11},{9,1,3,9,13,664,3,13},{9,1,3,13,14,664,2,10},{9,1,4,0,13,664,3,11},{9,1,4,13,14,664,2,10},{9,1,5,0,13,664,0,1},{9,1,5,13,14,664,2,10},{9,1,6,0,13,664,0,1},{9,1,6,13,14,664,2,10}}do
  local x,row,y,a,b,mid,px,py=q[1],q[2],q[3],q[4],q[5],q[6],q[7],q[8]
  local uv=ctx.env.subRect(ctx.env.underRect(mid),(px+.5)/16,(py+.5)/16,(px+.5)/16,(py+.5)/16)
  ctx:vquad(ctx.env.opaque,x+a/16,2.005,x+b/16,2.005,.75+ctx.WH*(30-row*16-y-1)/25,.75+ctx.WH*(30-row*16-y)/25,uv[1],uv[3],uv[2],uv[4],0,0,1)
 end
 end
 local function paper(ax,az,bx,bz,g,nx,nz)
  local sx,sy,sz=ctx:shadeN(nx,nz);ctx:paper(L,ax,az,bx,bz,g,g,g+ctx.WH,0,sx,sy,sz)
 end
 if n and SchoolPlants.admit(ctx)then schoolNorth(ctx,p,L,cap)end
 if n and not SchoolPlants.admit(ctx)then
  local z=n[3];local thin=p.cornerFrontZ~=nil or not(p.corners and #p.corners>0);local rear=thin and z-ctx.ins or 0 -- rectangular source projection is not physical thickness
  for x=n[1],n[2]-1 do
   if not((p.rearPassage and x>=2 and x<5)or(p.rearBreach and x>=3 and x<6))then
   local up,lo=ctx:at(x,0),ctx:at(x,1);local g=(up and up.hgt)or .75
   if ctx.mapId=='FR_FOUR_ISLAND_LORELEIS_HOUSE'and up then g=M.ground(ctx,up,x,0)end
   local plain=false;for _,column in ipairs(p.plainColumns or{})do if column==x then plain=true;break end end
   local opening;for _,q in ipairs(p.northOpenings or{})do if q[1]<x+1 and q[2]>x then opening=q;break end end
   local pilaster=false
   for _,column in ipairs(p.museumPilasters or {})do if column==x then pilaster=true;break end end
   local centerColumn=false
   for _,column in ipairs(p.centerDividers or {})do if column==x then centerColumn=true;break end end
   if M.shipUpperCabin(ctx)then
    ShipCabin.upperFront(ctx,L,x,z,g)
   elseif ctx.env.mapId=="FR_SSANNE_CAPTAINS_OFFICE"then
    ShipCabin.captainFront(ctx,L,x,z,g)
   elseif M.shipCabin(ctx)then
    ShipCabin.front(ctx,L,x,z,g)
   elseif centerColumn then
    paper(x,z,x+1,z,g,0,1)
    centerDivider(ctx,L,x,z,g)
   elseif pilaster then
    paper(x,z,x+1,z,g,0,1)
    museumPilaster(ctx,L,x,z,g)
   elseif opening then
    local a,b=math.max(x,opening[1]),math.min(x+1,opening[2])
    if a>x then paper(x,z,a,z,g,0,1)end
    if b<x+1 then paper(b,z,x+1,z,g,0,1)end
    local sx,sy,sz=ctx:shadeN(0,1)
    if opening[3]>0 then ctx:paper(L,a,z,b,z,g,g,g+opening[3],0,sx,sy,sz)end
    if opening[4]<ctx.WH then ctx:paper(L,a,z,b,z,g,g+opening[4],g+ctx.WH,0,sx,sy,sz)end
   elseif ElevatorWall.admitted(ctx)then
    ElevatorWall.paper(ctx,p,L,x,z,x+1,z,g,g,g+ctx.WH,0,0,0,1,plain and p.paperSourceX or x)
   elseif SchoolPlants.admit(ctx)and plain then
    paper(x,z,x+1,z,g,0,1)
   elseif p.wallSourceRows then
    local sx,sy,sz=ctx:shadeN(0,1)
    ProjectedWallpaper.paper(ctx,p,L,x,z,x+1,z,g,g,g+ctx.WH,0,sx,sy,sz,plain and p.paperSourceX or x)
   elseif p.seaCottageWall then
    local sx,sy,sz=ctx:shadeN(0,1)
    SeaCottageWall.paper(ctx,L,x,z,x+1,z,g,g,g+ctx.WH,0,sx,sy,sz,x)
   elseif p.ceruleanGymWall then
    local sx,sy,sz=ctx:shadeN(0,1)
    CeruleanGymWall.paper(ctx,L,x,z,x+1,z,g,g,g+ctx.WH,0,sx,sy,sz,x)
   elseif p.bikeShopWall then
    local sx,sy,sz=ctx:shadeN(0,1)
    BikeShopWall.paper(ctx,L,x,z,x+1,z,g,g,g+ctx.WH,0,sx,sy,sz,plain and 9 or x)
   elseif plain or(lo and (lo.typeOwner or lo.role=="nativeStair")) then paper(x,z,x+1,z,g,0,1)
   else
    for _,band in ipairs{{up,g+1,g+ctx.WH},{lo,g,g+1}}do
     local c=band[1]
     if c then
      local u0,v0,u1,v1=atlas.underRect(c.mid);local sx,sy,sz=ctx:shadeN(0,1)
      if ctx.env.mapId=='FR_VERMILION_CITY_GYM'and x>=4 and x<=6 and c==lo and c.mid==673+x then
       -- Native rows27..31 belong to the horizontal leader platform.
       -- Retain the upper wallpaper and crest; replace only that floor-art tail.
       ctx:vquad(L,x,z,x+1,z,g+5/16,g+1,u0,u1,v0,v0+(v1-v0)*11/16,sx,sy,sz)
       ctx:paper(L,x,z,x+1,z,g,g,g+5/16,0,sx,sy,sz)
      else ctx:vquad(L,x,z,x+1,z,band[2],band[3],u0,u1,v0,v1,sx,sy,sz)end
     end
    end
   end
   if cap then
    local wallCap=cap
    if p.museumPilasters then
     local r=ctx.env.underRect(647)
     wallCap=ctx.env.subRect(r,.5,.5/16,.5,.5/16)
    end
    ctx:hquad(L,x,rear,x+1,z,g+ctx.WH,wallCap)
   end
   if p.ceruleanGymWall then
    -- The third native wall row projects over one dry-deck row. Generic
    -- wall/furniture ground is hidden, so emit its clean continuation once.
    ctx:hquad(L,x,2,x+1,3,g,ctx.env.underRect(670))
   end
   if lo and lo.role=="wall"and z<2 then
    local mid=p.wallSourceRows and M.groundMid(ctx,lo,x,1,ctx.floorMid)or ctx.floorMid
    local u,v,U,V=atlas.underRect(mid);ctx:hquad(L,x,z,x+1,2,g,{u,v,U,V})
   end
   paper(x+1,rear,x,rear,g,0,-1)
   end
  end
  -- Exact room/art admission occurs in InteriorWallProfile before this stage.
  if ctx.mapId=='FR_FIVE_ISLAND_RESORT_GORGEOUS_HOUSE'then
   -- Ornamental pilasters: native0..8 is the projected cap, 8..38 the
   -- capital/fluted front/plinth. The source floor below38 is owned separately.
   -- Both columns sit against the flush north wall; hidden half-cell depth
   -- and side closure are authored, with native edge courses around returns.
   local make=ctx:newVfn()
   local function quad(points,n,uvs)
    local a,b,c=points[1],points[2],points[3];local ex,ey,ez=b[1]-a[1],b[2]-a[2],b[3]-a[3];local fx,fy,fz=c[1]-a[1],c[2]-a[2],c[3]-a[3]
    if (ey*fz-ez*fy)*n[1]+(ez*fx-ex*fz)*n[2]+(ex*fy-ey*fx)*n[3]<0 then points={points[1],points[4],points[3],points[2]};uvs={uvs[1],uvs[4],uvs[3],uvs[2]}end
    for _,i in ipairs{1,2,3,1,3,4}do local a,b=points[i],uvs[i];L[#L+1]=make(a[1],a[2],a[3],b[1],b[2],n[1],n[2],n[3])end
   end
   for _,x in ipairs{0,10}do
    assert(ctx:at(x,0).mid==701 and ctx:at(x,1).mid==709 and ctx:at(x,2).mid==760,'Resort pilaster source drift')
    local g=ctx:at(x,1).hgt or .75;local top=g+30/16;local back,front=1,1.5
    local capRect=ctx.env.subRect(ctx.env.underRect(701),0,0,1,.5)
    quad({{x,top,back},{x+1,top,back},{x+1,top,front},{x,top,front}},{0,1,0},{{capRect[1],capRect[2]},{capRect[3],capRect[2]},{capRect[3],capRect[4]},{capRect[1],capRect[4]}})
    for _,rows in ipairs{{8,16},{16,32},{32,38}}do
     local sy,ey=rows[1],rows[2];local cell=ctx:at(x,math.floor(sy/16));local r=ctx.env.underRect(cell.mid);local v0=r[2]+(sy%16)/16*(r[4]-r[2]);local v1=r[2]+((sy%16)+(ey-sy))/16*(r[4]-r[2]);local hi=g+(38-sy)/16;local lo=g+(38-ey)/16
     quad({{x,hi,front},{x+1,hi,front},{x+1,lo,front},{x,lo,front}},{0,0,1},{{r[1],v0},{r[3],v0},{r[3],v1},{r[1],v1}})
     -- Repeat the native framed panel on returns, compressing only its inner
     -- field to the half-depth side. Keep two-pixel borders at native width.
     local function side(a,b,n)
      local stops={0,.25,.75,1};local src={0,2/16,14/16,1}
      for k=1,3 do
       local function p(t,h)return{a[1]+(b[1]-a[1])*t,h,a[2]+(b[2]-a[2])*t}end
       local u0=r[1]+src[k]*(r[3]-r[1]);local u1=r[1]+src[k+1]*(r[3]-r[1])
       quad({p(stops[k],hi),p(stops[k+1],hi),p(stops[k+1],lo),p(stops[k],lo)},n,{{u0,v0},{u1,v0},{u1,v1},{u0,v1}})
      end
     end
     side({x,back},{x,front},{-1,0,0})
     side({x+1,front},{x+1,back},{1,0,0})
     local t={{r[1],v0},{r[3],v0},{r[3],v1},{r[1],v1}}
     quad({{x+1,hi,back},{x,hi,back},{x,lo,back},{x+1,lo,back}},{0,0,-1},t)
    end
   end
  end
  if ctx.mapId=='FR_THREE_ISLAND_HOUSE1' and ctx:at(2,1).mid==806 then
   local A=V.require('mesh/interiors/props/InteriorApplianceProfile')
   A.surfaceBox(ctx,{x0=2.0625,x1=2.9375,z0=1.25,z1=2,g=.75,h=.55,
    cfg={height_scale=1,depth_scale=1,surfaces={top={1,4,15,14},topPatches={{rect={6,4,9,5},pigment={3.5,4.5}},{rect={4,5,12,11},pigment={2.5,11.5}}},front={1,14,15,23},panel={3.5,16.5},frame={.5,15.5},highlight={1.5,14.5}}},
    sourceX=2,sourceY=1,under=ctx.env.opaque,over=ctx.env.over,tag='native-small-fixture'})
   A.threeIslandSeparateObject(ctx)
  end
  if ctx.mapId=='FR_SEVEN_ISLAND_HOUSE_ROOM1' and ctx:at(3,0).mid==379 and ctx:at(4,1).mid==385 then
   -- Source rows10..37 depict one hanging curtain, never floor tiles.
   local make=ctx:newVfn();local out=ctx.env.opaque
   for sy=10,36 do for sx=48,95 do
    local cell=ctx:at(math.floor(sx/16),math.floor(sy/16));local uv=ctx.env.underRect(cell.mid)
    local u=uv[1]+(uv[3]-uv[1])*(sx%16+.5)/16;local v=uv[2]+(uv[4]-uv[2])*(sy%16+.5)/16
    local x0=sx/16;local x1=(sx+1)/16;local y0=.75+(37-sy)/16;local y1=.75+(36-sy)/16
    local a=make(x0,y0,1.04,u,v,0,0,1);local b=make(x0,y1,1.04,u,v,0,0,1);local c=make(x1,y1,1.04,u,v,0,0,1);local d=make(x1,y0,1.04,u,v,0,0,1)
    for _,q in ipairs{a,b,c,a,c,d}do out[#out+1]=q end
   end end
  end
  if p.rearPassage then HouseRearPassage.emit(ctx)end
  if p.rearBreach then HouseDamagedWall.emit(ctx)end
  if p.rearBreach then HouseDamagedPlants.emit(ctx)end
  if UndergroundNativePlants.admit(ctx)then
   -- The original plant bases were wall-role cells. Once their old prisms
   -- are owned above, restore the actual side boundary for that one row.
   for _,x in ipairs{0,12}do
    local c=ctx:at(x,2);M.side(ctx,c,x,2,c.hgt,x==0 and "left"or"right")
   end
   UndergroundNativePlants.emit(ctx)
  end
  -- Close the two short slab ends; the front/course and room floor stay fixed.
  local endCell=ctx:at(n[1],0);local endG=endCell and endCell.hgt or .75
  if thin then
   paper(n[1],rear,n[1],z,endG,-1,0)
   paper(n[2],z,n[2],rear,endG,1,0)
  end
  if p.ceruleanGymWall then
   -- Core side-wall faceBands uses only two source tiles, losing the third
   -- projected course. Own both complete sides and join their exact planes
   -- to north/south; groups preserve the editor's ordinary cutaway behavior.
   local original=L;local far=19-ctx.ins
   for _,q in ipairs{{1,1},{16,-1}}do
    local edge,nx=q[1],q[2];local outer=edge-nx*ctx.ins
    L=ctx:group('wall',{nx=nx,nz=0,d=-nx*edge},'CeruleanGymWall').list
    if nx==1 then paper(edge,far,edge,z,endG,1,0);paper(outer,z,outer,far,endG,-1,0)
    else paper(edge,z,edge,far,endG,-1,0);paper(outer,far,outer,z,endG,1,0)end
    paper(math.min(edge,outer),z,math.max(edge,outer),z,endG,0,-1)
    paper(math.max(edge,outer),far,math.min(edge,outer),far,endG,0,1)
    if cap then ctx:hquad(L,math.min(edge,outer),z,math.max(edge,outer),far,endG+ctx.WH,cap)end
   end
   L=original
  end
  if z<2 then
   local c=ctx:at(n[1],0);local g=c and c.hgt or .75
   local left,right,far=n[1]+ctx.ins,n[2]-ctx.ins,2
   if p.boundarySides then left,right=n[1],n[2]end
   if p.corners and #p.corners>0 then left,right,far=n[1],n[2],p.cornerFrontZ or 1.94 end
   paper(left,far,left,z,g,1,0)
   paper(right,z,right,far,g,-1,0)
   if p.boundarySides then
    paper(left-ctx.ins,z,left-ctx.ins,far,g,-1,0)
    paper(right+ctx.ins,far,right+ctx.ins,z,g,1,0)
    if cap then ctx:hquad(L,left-ctx.ins,z,left,far,g+ctx.WH,cap);ctx:hquad(L,right,z,right+ctx.ins,far,g+ctx.WH,cap)end
    paper(left,z,left-ctx.ins,z,g,0,-1);paper(right+ctx.ins,z,right,z,g,0,-1)
   end
   if cap and far==2 and not p.boundarySides then ctx:hquad(L,n[1],z,left,far,g+ctx.WH,cap);ctx:hquad(L,right,z,n[2],far,g+ctx.WH,cap)end
  end
  ctx.stats.profileNorthColumns=n[2]-n[1]
  SafariServiceWall.emit(ctx,p)
  if ctx.env.mapId=='FR_FUCHSIA_CITY_SAFARI_ZONE_ENTRANCE'then
   for _,x in ipairs{0,8}do local c=ctx:at(x,2);M.side(ctx,c,x,2,.75,x==0 and 'left'or'right')end
  end
  ElevatorWall.emit(ctx)
  ColosseumWall.emit(ctx)
  if p.northPlants then HouseNativePlants.emit(ctx,p.northPlants)end
  if string.match(ctx.env.mapId or '', '^FR_SAFARI_ZONE_')then
   V.require('mesh/interiors/SafariNativePlants').emit(ctx)
   for _,x in ipairs{0,12}do local c=ctx:at(x,2);M.side(ctx,c,x,2,c.hgt,x==0 and 'left'or'right')end
   for _,x in ipairs(ctx.env.mapId=='FR_SAFARI_ZONE_SECRET_HOUSE'and{0,12}or{0,1,7,8})do local c=ctx:at(x,2);ctx:hquad(ctx.env.opaque,x,2,x+1,3,c.hgt,ctx.env.underRect(656))end
  end
  if Route11NativePlants.admit(ctx)then
   for _,x in ipairs{1,11}do
    local c=ctx:at(x,2);M.side(ctx,c,x,2,c.hgt,x==1 and "left"or"right")
   end
   Route11NativePlants.emit(ctx)
  end
  if M.shipCabin(ctx)then ShipCabin.plant(ctx)end
 end
 for _,k in ipairs(p.corners or{})do
  local x,dir=k[1],k[2];local c=ctx:at(x,1);local g=c and c.hgt or .75
  local ax,az,bx,bz,poly
  local front=p.cornerFrontZ or 1.94;local side=front+1
  if dir==1 then ax,az,bx,bz=x+ctx.ins,side,x+1,front;poly={{x,0},{x+1,0},{x+1,front},{x+ctx.ins,side},{x,side}}
  else ax,az,bx,bz=x,front,x+1-ctx.ins,side;poly={{x,0},{x+1,0},{x+1,side},{x+1-ctx.ins,side},{x,front}}end
  if p.cornerFrontZ then
   local oa,oz,ob,ow
   if dir==1 then oa,oz,ob,ow=x,side-ctx.ins,x+1,front-ctx.ins
   else oa,oz,ob,ow=x,front-ctx.ins,x+1,side-ctx.ins end
   poly={{oa,oz},{ob,ow},{bx,bz},{ax,az}}
   paper(ob,ow,oa,oz,g,-dir,-1)
  end
  paper(ax,az,bx,bz,g,dir*.73,.68)
  if p.cornerFrontZ and not ColosseumWall.admitted(ctx)then
   local px=dir==1 and x+ctx.ins or x+1-ctx.ins
   paper(px,side,px,3,g,dir,0)
   if cap then ctx:hquad(L,dir==1 and x or px,side,dir==1 and px or x+1,3,g+ctx.WH,cap)end
  end
  if cap then ctx:fan(L,poly,g+ctx.WH,cap)end
  if not p.cornerFrontZ then paper(x+1,0,x,0,g,0,-1)end
  ctx.stats.profileCorners=(ctx.stats.profileCorners or 0)+1
 end
 if p.cornerFrontZ then
  local floorUv=ctx.env.underRect(ctx.floorMid)
  ctx:fan(L,{{ctx.ins,2},{1,1},{1,2}},.75,floorUv)
  local right=ColosseumWall.admitted(ctx)and ctx.W or ctx.W-1
  ctx:fan(L,{{right-1,1},{right-ctx.ins,2},{right-1,2}},.75,floorUv)
  for _,q in ipairs(p.ownedWallCells or{})do
   local c=ctx:at(q[1],q[2]);if c and c.mid==q[3]then ctx:hquad(L,q[1],q[2],q[1]+1,q[2]+1,c.hgt or .75,floorUv)end
  end
  -- Native Mart bottom corners: angled interior returns, with closed outer caps.
  local far=ctx.H-2-ctx.ins;local near=far-(1-ctx.ins)
  local right=ColosseumWall.admitted(ctx)and ctx.W or ctx.W-1;local c=ctx:at(1,3);local g=c and c.hgt or .75
  local opaque=L;local s=math.sqrt(.5)
  L=ctx:group('wall',{nx=s,nz=-s,d=-s*ctx.ins+s*near},'WallPlanes').list
  paper(ctx.ins,near,1,far,g,1,-1)
  if cap then
   ctx:fan(L,{{0,near},{ctx.ins,near},{1,far},{1,ctx.H-2},{0,ctx.H-2}},g+ctx.WH,cap)
  end
  L=ctx:group('wall',{nx=-s,nz=-s,d=s*(right-ctx.ins)+s*near},'WallPlanes').list
  paper(right-1,far,right-ctx.ins,near,g,-1,-1)
  if cap then
   ctx:fan(L,{{right,near},{right,ctx.H-2},{right-1,ctx.H-2},{right-1,far},{right-ctx.ins,near}},g+ctx.WH,cap)
  end
  L=opaque
 end
end
return M
