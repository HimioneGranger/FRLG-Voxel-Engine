local V=...
local Admission=V.require('data/InteriorWallProfile')
local GraveStairs=V.require("mesh/interiors/PokemonTowerStairs")
local Mansion=V.require("mesh/interiors/MansionStairs")
local M={}
local P={name='route11_east_up',route11=true,anchor=693,w=3,h=3,rise=1.5,down=false,mids={{685,686,687},{693,694,695},{701,702,703}}}
local function towerFlights(env,at)
 if env.pair~='building__rom_082d5094' then return {} end
 local flights={}
 for _,spec in ipairs{
  {x=2,down=true,rows={{778,779,780},{781,782,783},{784,785,786}}},
  {x=13,down=false,rows={{768,769,770},{771,772,773},{774,775,777}}}
 } do
  local cells={}
  for dy,row in ipairs(spec.rows) do for dx,mid in ipairs(row) do
   local cell=at(spec.x+dx-1,4+dy)
   if not cell or cell.mid~=mid then return {} end
   cells[#cells+1]=cell
  end end
  if not spec.down then
   local tip=at(13,4)
   if not tip or tip.mid~=776 then return {} end
   cells[#cells+1]=tip
  end
  flights[#flights+1]={profile={name=spec.down and 'tower_west_down' or 'tower_east_up',
   tower=true,route11=true,down=spec.down,w=3,h=3},x=spec.x,y=5,anchor=at(spec.x+1,6),cells=cells}
 end
 return flights
end
function M.find(env,W,H,at)
 if env.pair=="building__rom_082d4f2c" then return Mansion.find(env,W,H,at) end
 if env.mapId and env.mapId:match("^FR_POKEMON_TOWER_[1-7]F$") then return GraveStairs.find(env,W,H,at) end
 if env.mapId and env.mapId:match('^FR_TRAINER_TOWER_[1-8]F$') then return towerFlights(env,at) end
 if (env.mapId=='FR_ROUTE_11_EAST_ENTRANCE_2F' or env.mapId=='FR_ROUTE_12_NORTH_ENTRANCE_2F' or env.mapId=='FR_ROUTE_16_NORTH_ENTRANCE_2F' or env.mapId=='FR_ROUTE_18_EAST_ENTRANCE_2F' or env.mapId=='FR_ROUTE_15_WEST_ENTRANCE_2F')and Admission.forEnv(env)then
  local mids={{682,683,684},{690,691,692},{698,699,700}};local cells={}
  for dy=0,2 do for dx=0,2 do local c=at(8+dx,8+dy)
   if not c or c.mid~=mids[dy+1][dx+1]then return{}end;cells[#cells+1]=c
  end end
  return{{profile={name='route11_east_down',route11=true,down=true,w=3,h=3,rise=.9},x=8,y=8,anchor=at(10,9),cells=cells}}
 end
 if (env.mapId~='FR_ROUTE_11_EAST_ENTRANCE_1F'and env.mapId~='FR_ROUTE_18_EAST_ENTRANCE_1F'and env.mapId~='FR_ROUTE_15_WEST_ENTRANCE_1F'and env.mapId~='FR_ROUTE_16_NORTH_ENTRANCE_1F'and env.mapId~='FR_ROUTE_12_NORTH_ENTRANCE_1F')or not Admission.forEnv(env)then return{}end
 local base=env.mapId=='FR_ROUTE_12_NORTH_ENTRANCE_1F'and 8 or 9
 local row=env.mapId=='FR_ROUTE_16_NORTH_ENTRANCE_1F'and 15 or 9
 local cells={}
 for dy=0,2 do for dx=0,2 do local c=at(base+dx,row+dy)
  if not c or c.mid~=P.mids[dy+1][dx+1]then return{}end
  cells[#cells+1]=c
 end end
 local tip=at(base+2,row-1)
 if not tip or tip.mid~=679 then return{}end
 cells[#cells+1]=tip -- projected upper rail tip belongs to this flight too
 return{{profile=P,x=base,y=row,anchor=at(base,row+1),cells=cells}}
end
function M.bounds(a,ox,oz)
 if a.profile.mansion then return Mansion.bounds(a,ox,oz) end
 if a.profile.graveFlight then return GraveStairs.bounds(a,ox,oz) end
 local x,z=a.x+(ox or 0),a.y+(oz or 0)
 if a.profile.tower then
  local left=x+(a.profile.down and .125 or 0)
  return {x0=left,x1=left+2,z0=z+1.38,z1=z+2.56,openingZ0=z+1.31,openingZ1=z+2.63}
 end
 if a.profile.down then return{x0=x+.125,x1=x+2.125,z0=z+1,z1=z+2,openingZ0=z+1,openingZ1=z+2}end
 return{x0=x+14/16,x1=x+3,z0=z+1.5,z1=z+2.75,openingZ0=z+1.5,openingZ1=z+2.75}
end
function M.emit(a,ctx)
 if a.profile.mansion then return Mansion.emit(a,ctx) end
 if a.profile.graveFlight then return GraveStairs.emit(a,ctx) end
 local b=M.bounds(a,ctx.originX,ctx.originZ);local g=ctx.ground or .75
 -- Native pixel witnesses: tops, risers, cheek, border and orange plinth.
 local C={top={694,2,10},edge={702,0,12},body={702,10,4},cap={686,0,11},orange={702,0,10}}
 if a.profile.tower then
  -- Coordinates in tower metatiles use the visible tread, rail and plinth pigments.
  C={top={771,2,1},edge={774,7,12},body={774,7,5},cap={771,7,8},orange={774,7,10}}
 end
 local function q(p,col,n)
  if a.profile.tower and not a.profile.down then
   for _,v in ipairs(p) do v[1]=b.x0+b.x1-v[1] end
   p={p[4],p[3],p[2],p[1]}
   n={-n[1],n[2],n[3]}
  end
  local c=C[col];local u,v=(c[2]+.5)/16,(c[3]+.5)/16
  ctx.emitQuad(p,c[1],'under',{u,v,u,v},n)
 end
 if a.profile.down then
  local n=7;local dx=(b.x1-b.x0)/n
  for i=0,n-1 do local x0,x1=b.x0+i*dx,b.x0+(i+1)*dx;local y=g-.9+(i+1)*.9/n
   if a.profile.tower then
    local px=37+4*i
    C.top={px<48 and 784 or 785,px%16,4}
   end
   q({{x0,y,b.z0},{x1,y,b.z0},{x1,y,b.z1},{x0,y,b.z1}},'top',{0,1,0})
   if a.profile.tower then
    q({{x0,y+.001,b.z0},{x0+.045,y+.001,b.z0},{x0+.045,y+.001,b.z1},{x0,y+.001,b.z1}},'edge',{0,1,0})
   end
   q({{x0,y-.9/n,b.z1},{x0,y-.9/n,b.z0},{x0,y,b.z0},{x0,y,b.z1}},'edge',{-1,0,0})
  end
  for _,z in ipairs{b.z0,b.z1}do
   q({{b.x0,g+.10,z-.06},{b.x1,g+.10,z-.06},{b.x1,g+.10,z+.06},{b.x0,g+.10,z+.06}},'cap',{0,1,0})
   q({{b.x0,g+.10,z},{b.x1,g+.10,z},{b.x1,g,z},{b.x0,g-.9,z}},'edge',{0,0,z==b.z0 and 1 or -1})
  end
  q({{b.x0,g,b.z0},{b.x0,g,b.z1},{b.x0,g-.9,b.z1},{b.x0,g-.9,b.z0}},'body',{1,0,0})
  return{name='route11_east_down',steps=n,collisionChanged=false}
 end
 local n=8;local dx=(b.x1-b.x0)/n
 for i=0,n-1 do
  local x0,x1=b.x0+i*dx,b.x0+(i+1)*dx;local y=g+(i+1)*1.5/n;local low=g+i*1.5/n
  q({{x0,y,b.z0},{x1,y,b.z0},{x1,y,b.z1},{x0,y,b.z1}},'top',{0,1,0})
  q({{x0,low,b.z1},{x0,low,b.z0},{x0,y,b.z0},{x0,y,b.z1}},'edge',{-1,0,0})
  q({{x0,y+.001,b.z0},{x0+.025,y+.001,b.z0},{x0+.025,y+.001,b.z1},{x0,y+.001,b.z1}},'cap',{0,1,0})
 end
 -- Solid native sloped cheeks, not invented balusters. Both rails follow
 -- the same rise; source projection does not become additional depth.
 for _,z in ipairs{b.z0,b.z1}do
  local nz=z==b.z0 and -1 or 1;local za,zb=z-.065,z+.065
  local y0,y1=g+.38,g+1.88
  for _,zz in ipairs{za,zb}do
   local normal={0,0,zz==za and -1 or 1}
   q({{b.x0,g+.16,zz},{b.x1,g+.16,zz},{b.x1,y1-.05,zz},{b.x0,y0-.05,zz}},'body',normal)
   q({{b.x0,g+.05,zz},{b.x1,g+.05,zz},{b.x1,g+.16,zz},{b.x0,g+.16,zz}},'orange',normal)
   q({{b.x0,g,zz},{b.x1,g,zz},{b.x1,g+.05,zz},{b.x0,g+.05,zz}},'edge',normal)
   q({{b.x0,y0-.05,zz},{b.x1,y1-.05,zz},{b.x1,y1,zz},{b.x0,y0,zz}},'edge',normal)
  end
  q({{b.x0,y0,za},{b.x1,y1,za},{b.x1,y1,zb},{b.x0,y0,zb}},'cap',{0,1,0})
  q({{b.x0,g,zb},{b.x0,g,za},{b.x0,y0,za},{b.x0,y0,zb}},'edge',{-1,0,0})
  q({{b.x1,g,za},{b.x1,g,zb},{b.x1,y1,zb},{b.x1,y1,za}},'body',{1,0,0})
 end
 q({{b.x1,g,b.z0},{b.x1,g,b.z1},{b.x1,g+1.5,b.z1},{b.x1,g+1.5,b.z0}},'body',{1,0,0})
 return{name=P.name,steps=n,collisionChanged=false}
end
return M

