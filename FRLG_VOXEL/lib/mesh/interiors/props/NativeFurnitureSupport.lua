-- Compiled furniture owns support for exact native decorative event objects.
-- Gameplay position, collision, spawn/visibility flags and sprite pose are untouched.
local V=...
local ok,P=pcall(V.require,'mesh/interiors/props/InteriorFurnitureProfile')
if not ok or type(P)~='table'then P=nil end
local H={};local admitted={}
function H.bind(input)
 if type(input)~='table'or type(input.mapId)~='string'then return false end
 admitted[input.mapId]=nil
 if input.mapId=='FR_PEWTER_CITY_MUSEUM_1F' then
  local okStand,stand=pcall(V.require,'mesh/interiors/props/MuseumAmberStand')
  if not okStand or type(stand)~='table' or type(input.cellAt)~='function' then return false end
  local c={mapId=input.mapId,pair=input.pair,env={atlas=input.atlas},at=function(_,x,y)return input.cellAt(x,y)end}
  if not stand.admit(c) then return false end
  admitted[input.mapId]={amberHeight=stand.deckHeight}
  return true
 end
 if not P or input.mapId~='FR_OAKS_LAB'or input.pair~='oak_lab'or type(input.cellAt)~='function'or type(input.atlas)~='table'then return false end
 local ctx={mapId=input.mapId,pair=input.pair,env={atlas=input.atlas}}
 function ctx:at(x,y)return input.cellAt(x,y)end
 local success,p=pcall(P.get,ctx,'Table')
 if not success or type(p)~='table'or type(p.nativeBench)~='table'or type(p.supportObjects)~='table'then return false end
 local b=p.nativeBench
 admitted[input.mapId]={height=p.height,objects=p.supportObjects,bench=b,x0=b.origin[1]+1/16,x1=b.origin[1]+b.width-1/16,z0=b.origin[2]+b.backOffset,z1=b.origin[2]+b.backOffset+b.depth}
 return true
end
function H.liftPx(mapId,def,eo,gid,x,z)
 local a=admitted[mapId]
 if a and a.amberHeight then
  if gid~=101 or type(def)~='table' or type(eo)~='table' or eo.foreignLid or eo.foreignMap or eo.localId~=4 then return 0 end
  local layout=def.midLayout
  local obj=eo.def
  if not layout or (def.pair or layout.pair)~='building__rom_082d4c2c' or type(layout.midAt)~='function' or layout:midAt(22,3)~=688 or layout:midAt(22,4)~=735 then return 0 end
  if type(obj)=='table' and obj.localId==4 and obj.flag==86 and (obj.graphicsId or obj.graphics)==101 and obj.x==22 and obj.y==3 and obj.scriptKey=='g3:0816a509' and x==22.5 and z==3.5 then return a.amberHeight*16 end
  return 0
 end
 if not a or type(def)~='table'or type(eo)~='table'or eo.foreignMap or eo.foreignLid or gid~=92 then return 0 end
 local layout=def.midLayout
 if not layout or(def.pair or layout.pair)~='oak_lab'or type(layout.midAt)~='function'then return 0 end
 local b=a.bench
 for dy=0,b.height-1 do for dx=0,b.width-1 do if layout:midAt(b.origin[1]+dx,b.origin[2]+dy)~=b.mids[dy+1][dx+1]then return 0 end end end
 if type(x)~='number'or type(z)~='number'or x<a.x0 or x>a.x1 or z<a.z0 or z>a.z1 then return 0 end
 local d=eo.def
 if type(d)~='table'then return 0 end
 for _,o in ipairs(a.objects)do
  if eo.localId==o.localId and gid==o.graphicsId and d.localId==o.localId and(d.graphicsId or d.graphics)==o.graphicsId and d.x==o.x and d.y==o.y and d.scriptKey==o.scriptKey
      and(eo.cellX or o.x)==o.x and(eo.cellY or o.y)==o.y and math.abs(x-(o.x+.5))<1e-6 and math.abs(z-(o.y+.5))<1e-6 then return a.height*16 end
 end
 return 0
end
return H
