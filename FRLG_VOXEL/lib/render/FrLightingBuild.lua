local V=...
local Panes=V.require('render/FrPaneCollector')
local Metadata=V.require('render/FrPaneMetadata')
local Lamps=V.require('render/NativeStreetLamps')
local Config=V.require('lighting/NativeLightingConfig')
local MB=V.require('mesh/MB')
local M={}
-- Ground light follows the surviving glass, including recessed entrances and
-- the returns of side windows. Combine stacked panes and close neighbours once
-- per facade. No emission for a solid door, empty window group or bare wall.
local function spills(r,b)
 local runs={}
 local cx,cz=(b.minX+b.maxX+1)*.5,(b.minY+b.maxY+1)*.5
 for _,t in ipairs(r.triangles) do
  local a,c,d=t[1],t[2],t[3]
  local x0,x1=math.min(a[1],c[1],d[1])/16,math.max(a[1],c[1],d[1])/16
  local z0,z1=math.min(a[3],c[3],d[3])/16,math.max(a[3],c[3],d[3])/16
  local side=x1-x0<z1-z0
  local lo,hi,wall,center=x0,x1,(z0+z1)*.5,cz
  if side then lo,hi,wall,center=z0,z1,(x0+x1)*.5,cx end
  if hi-lo>.0001 then
   for j=#runs,1,-1 do
    local g=runs[j]
    if side==g.side and math.abs(wall-g.wall)<.12 and hi+.32>=g.lo and lo-.32<=g.hi then
     lo,hi=math.min(lo,g.lo),math.max(hi,g.hi)
     table.remove(runs,j)
    end
   end
   runs[#runs+1]={side=side,wall=wall,lo=lo,hi=hi,sign=wall>=center and 1 or -1}
  end
 end
 for _,g in ipairs(runs)do
  local n=math.ceil((g.hi-g.lo)/2.8)
  local width=(g.hi-g.lo)/n
  for i=1,n do
   local along=g.lo+(i-.5)*width
   local door=false
   if not g.side and g.sign>0 then
    for _,d in ipairs(b.doors or {}) do
     if d.wx and d.wz and math.abs(d.wx-along)<.48 and math.abs(d.wz-g.wall)<.3 then door=true;break end
    end
   end
   local out=g.wall+g.sign*(door and .71 or .56)
   local across=math.min(1.98,width*.5+.44)
   local depth=door and 1.25 or .84+math.min(.3,width*.16)
   if g.side then along,out,across,depth=out,along,depth,across end
   r.pools[#r.pools+1]={x=along,z=out,rx=across,rz=depth,facade=not g.side and g.sign or 0}
  end
 end
end
function M.collect(Scene,scene,geom,input,key,checkpoint,hitsByLayer)
 Metadata.apply(geom,input,checkpoint)
 local payload={schema=1,records={}};local byOwner={}
 local buildings=geom.stats and geom.stats.buildingInfo or{}
 for _,b in ipairs(buildings)do
  local destinations,seen={},{}
  for _,d in ipairs(b.doors or{})do for _,w in ipairs(input.warps or{})do
   if w.x==d.x and (w.y or w.z)==d.z and type(w.destMap)=='string'and not seen[w.destMap]then
    seen[w.destMap]=true;destinations[#destinations+1]=w.destMap
   end
  end end
  table.sort(destinations)
  local id=tostring(input.mapId or key)
  local descriptor=b.lightingDescriptor or{id=id..'/'..b.minX..','..b.minY,mapId=id,x=b.minX,z=b.minY,modelId=b.roofMid,destinations=destinations}
  local r={building=descriptor,triangles={},pools={}}
  payload.records[#payload.records+1]=r;byOwner[b]=r
  for i,p in ipairs(b.nativeLightPanes or{})do
   if checkpoint and i%8==0 then checkpoint() end
   Panes.append(r,p.vertices,p.rects)
  end

 end
 if checkpoint then checkpoint() end
 local under,over=scene:_atlasData(input.pair)
 local atlases={under=under,over=over}
 local wins=not hitsByLayer and Scene._windowList(buildings)
 for _,spec in ipairs{{'opaque','under'},{'cutoutUnder','under'},{'cutoutOver','over'}}do
  local vs=geom[spec[1]]or{};local hits=hitsByLayer and hitsByLayer[spec[1]]
  if not hits then hits={};Scene._windowFlagsFor(vs,nil,hits,wins,128) end
  for _,h in ipairs(hits)do
   local owner=h.win.owner;local r=byOwner[owner]
   if r and not owner.lightingPaneOverride then
    local glass=Scene._glassTexels({{key=spec[2],verts=vs,hits={h}}},atlases)
    local w,hh=glass[spec[2]..'W'],glass[spec[2]..'H']
    if w and hh then Panes.append(r,{vs[h.tri],vs[h.tri+1],vs[h.tri+2]},Panes.texelRects(glass[spec[2]],w,hh))end
   end
   if checkpoint then checkpoint()end
  end
 end
 for _,b in ipairs(buildings)do spills(byOwner[b],b) end
 return payload
end
function M.build(Scene,scene,geom,input,key,checkpoint,onResource,hitsByLayer)
 local payload=M.collect(Scene,scene,geom,input,key,checkpoint,hitsByLayer)
 local function water(x,z)
  local c=input.cellAt(x,z);local b=c and c.behavior
  return not c or b and MB.WATER_DEEP[b] or c.collision==MB.COLL_WATER or b and MB.WATER_SHALLOW[b]and c.elevation==1
 end
 local porch={}
 for _,b in ipairs(geom.stats and geom.stats.buildingInfo or{})do
  for _,d in ipairs(b.doors or{}) do if d.legacy and d.face=='south' then porch[d.z*input.width+d.x]=true end end
 end
 local function admit(x,z)
  if x<0 or z<0 or x>=input.width or z>=input.height then return false end
  local c=input.cellAt(x,z)
  return c and (c.collision==0 or porch[z*input.width+x]) and not water(x,z) and type(geom.heightAt)=='function' and type(geom.heightAt(x,z))=='number'
 end
 local function project(x,z)return x,assert(geom.heightAt(x,z),'missing terrain height'),z end
 if Config.streetLampsEnabled~=true then
  return scene.lighting:build(payload,project,admit,checkpoint,onResource)
 end
 local reserved={};local preferred={}
 for _,events in ipairs{input.warps or{},input.objects or{},input.objectEvents or{},input.bgEvents or{}}do
  for _,e in ipairs(events)do local x,z=e.x,e.y or e.z;if x and z then
   for dz=-1,1 do for dx=-1,1 do reserved[(z+dz)*input.width+x+dx]=true end end
  end end
 end
 for _,b in ipairs(geom.stats and geom.stats.buildingInfo or{})do for _,d in ipairs(b.doors or{})do preferred[#preferred+1]={x=d.x,z=d.z,entrance=true}end end
 table.sort(preferred,function(a,b)return a.z==b.z and a.x<b.x or a.z<b.z end)
 local mapId=tostring(input.mapId or key)
 local lamps=Lamps.collect({w=input.width,h=input.height}, {project=project}, {mapId=mapId,mapType=input.mapType,admit=admit,water=water,
  blocked=function(x,z)return not admit(x,z)or reserved[z*input.width+x]==true end,preferredSites=preferred,sites=Config.lampSites[mapId]})
 for _,r in ipairs(lamps.records)do payload.records[#payload.records+1]=r end
 return scene.lighting:build(payload,project,admit,checkpoint,onResource)
end
return M
