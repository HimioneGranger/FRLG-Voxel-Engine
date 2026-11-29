-- Pewter Museum 1F, eastbound staircase. Tread pitch is four native pixels,
-- run width comes from the 23-pixel interval between the two white stringers.
local M={}
local cells={{10,6,689},{9,7,696},{10,7,697},{9,8,704},{10,8,705},{9,9,712},{10,9,713}}
local witnesses={{641,1000518828,924199531},{689,1000518828,1894604392},
  {696,615878259,924199531},{697,1806435283,924199531},{704,488402436,924199531},
  {705,320136491,924199531},{712,188550662,924199531},{713,863194745,924199531}}

function M.classify(ctx)
  if ctx.mapId~="FR_PEWTER_CITY_MUSEUM_1F" or ctx.pair~="building__rom_082d4c2c" then return end
  local divider,entrance=ctx:at(11,6),ctx:at(8,8)
  if not divider or divider.typeOwner~="type:MuseumStairDivider" or not divider.claimH
     or not entrance or entrance.beh~=0x6c or entrance.mid~=740 then return end
  for _,s in ipairs(cells) do
    local c=ctx:at(s[1],s[2])
    if not c or c.mid~=s[3] or c.typeOwner or c.claimOwner then return end
  end
  local atlas=ctx.env.atlas
  if not atlas or not atlas.texels then return end
  for _,w in ipairs(witnesses) do
    for i,layer in ipairs({"under","over"}) do
      local values=atlas.texels(w[1],layer)
      if not values and i==1 then return end
      local h=17
      for j=1,256 do h=(h*33+(values and values[j] or -1)+2)%2147483647 end
      if h~=w[i+1] then return end
    end
  end
  for _,s in ipairs(cells) do
    local c=ctx:at(s[1],s[2])
    -- Keep the real west warp outside this ownership. These seven map cells
    -- carry only the projected staircase drawing; behavior and collision stay native.
    local oldHeight=c.x==10 and c.y>=7 and .60 or ctx:topAt(c.x,c.y)-c.hgt
    ctx:claim(c.x,c.y,641,oldHeight)
    ctx:set(c,"suppressDecal",true)
    ctx:set(c,"museumStairArt",true)
  end
  -- The original west warp starts the map transition. Use the adjoining
  -- divider's actual cap elevation as the east landing for this visual flight.
  ctx:set(entrance,"museumStairWarp",true)
  return {floor=entrance.hgt,top=divider.hgt+divider.claimH}
end

function M.emit(ctx,stair)
  local ground,top=stair.floor,stair.top
  assert(top>ground)
  local list,vertex=ctx:buffer("opaque"),ctx:newVfn()
  local function pigment(mid,x,y)
    local r=ctx.env.underRect(mid)
    return {r[1]+(r[3]-r[1])*(x+.5)/16,r[2]+(r[4]-r[2])*(y+.5)/16}
  end
  local gold,apron,cut=pigment(696,13,10),pigment(696,12,12),pigment(705,13,12)
  local light,silver,dark=pigment(696,15,4),pigment(696,14,7),pigment(696,15,7)
  local function face(a,b,c,d,uv)
    local ax,ay,az=b[1]-a[1],b[2]-a[2],b[3]-a[3]
    local bx,by,bz=c[1]-a[1],c[2]-a[2],c[3]-a[3]
    local nx,ny,nz=ay*bz-az*by,az*bx-ax*bz,ax*by-ay*bx
    local n=math.sqrt(nx*nx+ny*ny+nz*nz)
    for _,p in ipairs({a,b,c,a,c,d}) do list[#list+1]=vertex(p[1],p[2],p[3],uv[1],uv[2],nx/n,ny/n,nz/n) end
  end
  local xStart,xEnd=9,11
  local north,south=8,8+23/16
  local count=8
  local pitch=(xEnd-xStart)/count
  local rise=(top-ground)/count
  for i=1,count do
    local x=xStart+(i-1)*pitch
    local X=x+pitch
    local h=ground+i*rise
    face({x,h,south},{X,h,south},{X,h,north},{x,h,north},gold)
    face({x,h-rise,north},{x,h-rise,south},{x,h,south},{x,h,north},apron)
    face({x,ground,south},{X,ground,south},{X,h,south},{x,h,south},cut)
    face({X,ground,north},{x,ground,north},{x,h,north},{X,h,north},cut)
  end
  local function beam(x,X,z,Z,lo0,lo1,thickness)
    local a,b,c,d={x,lo0,z},{X,lo1,z},{X,lo1,Z},{x,lo0,Z}
    local e,f,g,h={x,lo0+thickness,z},{X,lo1+thickness,z},{X,lo1+thickness,Z},{x,lo0+thickness,Z}
    face(e,h,g,f,light);face(a,b,c,d,dark)
    face(a,e,f,b,silver);face(c,g,h,d,silver);face(d,h,e,a,dark);face(b,f,g,c,silver)
  end
  local thickness=.07
  -- Cut the sloping rail at the landing elevation.
  local railOffset=math.min(.82,(top-ground)*.5)
  local levelAt=xEnd-railOffset*pitch/rise
  local function beamBase(x)
    return math.min(top,ground+(x-xStart)*rise/pitch+railOffset)-thickness
  end
  for _,z in ipairs({north-.085,south}) do
    for i=0,3 do
      local index=1+i*2
      local x=xStart+(index-.50)*pitch
      if x>=levelAt then break end
      local postEnd=math.min(x+.06,levelAt)
      local foot=ground+index*rise
      local inner=z<north and north or south
      local z0=z<north and z+.014 or inner-.025
      local z1=z<north and inner+.025 or z+.071
      beam(x,postEnd,z0,z1,foot-.055,foot-.055,beamBase((x+postEnd)/2)-foot+.055)
    end
    beam(xStart,levelAt,z,z+.085,beamBase(xStart),beamBase(levelAt),thickness)
  end
end
return M
