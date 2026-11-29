-- Pure CPU extension of the existing room-private door atlas.
-- No new texture, draw pass, native-file mutation or Scene ownership.
local V=...
local M={VERSION='interior-planter-palette/2'}
local PAIR='building__rom_082d4f74'
local CELLS={{0,4,782},{0,5,745},{0,6,782},{0,7,745},{11,6,737},{11,7,745}}
function M.patch(ts,data,atlas,mapId,def,doorSlot)
 local island=mapId=='FR_FOUR_ISLAND_POKEMON_DAY_CARE'
 local volunteer=mapId=='FR_LAVENDER_TOWN_VOLUNTEER_POKEMON_HOUSE'
 local fan=mapId=='FR_VERMILION_CITY_POKEMON_FAN_CLUB'
 if (mapId~='FR_ROUTE_5_POKEMON_DAY_CARE'and not fan and not volunteer and not island)or (def.pair or(def.midLayout and def.midLayout.pair))~=PAIR then return nil end
 assert(atlas.w==256 and atlas.h==160 and doorSlot==156,'Day Care private atlas layout differs')
 assert(ts and ts.imageData and data~=ts.imageData,'Day Care palette requires private data')
 local used,count={},0
 for _,s in pairs(ts.midToSlot or{})do
  assert(type(s)=='number'and s%1==0 and s>=0 and s<156 and not used[s],'Day Care indexed atlas slot differs')
  used[s]=true;count=count+1
 end
 assert(count==156 and not used[157],'Day Care palette slot occupied')
 local cells=island and{{0,4,782},{0,5,745},{0,6,782},{0,7,745}}or volunteer and{{0,4,782},{0,5,745},{11,4,737},{11,5,745}}or fan and{{0,5,783},{0,6,745},{0,7,783},{0,8,745},{11,5,784},{11,6,745},{11,7,784},{11,8,745}}or CELLS
 for _,q in ipairs(cells)do
  local c=def.midLayout and def.midLayout:cellAt(q[1],q[2])
  if not c or c.mid~=q[3]then return nil end
 end
 local shrub=V.require(volunteer and'mesh/interiors/props/VolunteerMiniShrub'or fan and'mesh/interiors/props/FanClubMiniShrub'or'mesh/interiors/props/DaycareMiniShrub')
 -- This raw-native validator proves atlas dimensions, complete source bytes,
 -- indexed count and an empty slot157 before touching the private door copy.
 local patched,why=shrub.patchRgba(mapId,PAIR,ts.imageData:getString(),atlas.w,atlas.h,count)
 assert(patched,'Day Care native palette validation: '..tostring(why))
 local d=shrub.paletteDescriptor(mapId)
 for i,p in ipairs(d.patches)do
  local rgb=d.colors[i];local r,g,b=math.floor(rgb/65536)%256/255,math.floor(rgb/256)%256/255,rgb%256/255
  assert(p[1]>=208 and p[1]+p[3]<=224 and p[2]>=144 and p[2]+p[4]<=160,'Day Care palette crosses slot157')
  for y=p[2],p[2]+p[4]-1 do for x=p[1],p[1]+p[3]-1 do data:setPixel(x,y,r,g,b,1)end end
 end
 return d
end
return M
