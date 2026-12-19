-- Preview-only Kanto horizon cards. One fixed world placement shared by maps.
-- Source art is never tiled, cropped, mirrored or stretched to repair a join.
local V=...
local H={stats={}}
local Style=V.require('render/NativeHorizonStyle')
local shader,items,positions,sourceRoot,regions
local maxX,maxY,maxZ=0,0,0
local uniformState
local identityGrade,zeroGrade,offsetValue={1,1,1},{0,0,0},{}
local format={{'VertexPosition','float',3},{'VertexTexCoord','float',2}}
local code=[[
uniform mat4 u_vp;
uniform vec3 u_offset;
uniform vec3 u_eye;
uniform vec3 u_fog;
uniform vec3 u_mul;
uniform vec3 u_add;
uniform float u_m;
uniform float u_coastal;
uniform float u_reserve;
varying vec3 v_world;
#ifdef VERTEX
vec4 position(mat4 unused, vec4 p){
 v_world=p.xyz-u_offset;
 vec4 clip=u_vp*vec4(v_world,1.0);
 clip.z=min(clip.z,clip.w*0.99999);
 return clip;
}
#endif
#ifdef PIXEL
vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc){
 vec4 art=Texel(tex,tc);
 if(u_reserve<0.5)art.rgb=nativeHorizonColor(tex,tc,art);else art.rgb/=max(art.a,0.001);
 if(art.a<0.01)discard;
 float distanceM=length(v_world.xz-u_eye.xz)*u_m;
 // Sky scenery has a height-thinning atmosphere. Terrain keeps the exact
 // current3254 cutoff; this pass reads its live range/color, never overrides it.
 float altitude=max(v_world.y-0.75,0.0)*u_m;
 float opticalDistance=distanceM/pow(1.0+altitude/12.8,2.0);
 float amount=clamp((opticalDistance-u_fog.x)/max(u_fog.y-u_fog.x,0.001),0.0,1.0);
 // Coastal mist attenuates the whole landform smoothly. The old low-altitude
 // cutoff erased its shore while leaving a clear crest floating above it.
 // Keep a faint complete silhouette; native terrain draw fog is untouched.
 if(u_coastal>0.5){
  float coastalDistance=distanceM/(1.0+altitude/64.0);
  float transmission=max(0.12,exp(-coastalDistance/max(u_fog.y*2.0,1.0)));
  // Low maritime mist grows with distance, without deleting the shoreline.
  // Keep depth/alpha intact and retain at least seven percent of the art.
  float lowMist=exp(-altitude/8.0);
  float farMist=smoothstep(u_fog.y*0.5,u_fog.y*2.0,distanceM);
  transmission=max(0.07,transmission*(1.0-0.45*lowMist*farMist));
  amount=1.0-transmission;
 }
 // Fully fogged ground matches the current directional sky, including at night.
 vec3 backdrop=fogBackdropColor(v_world,u_fogSkyHorizon);
 vec3 lit=clamp(art.rgb*u_mul+u_add,0.0,1.0);
 return vec4(mix(lit,backdrop,amount),art.a);
}
#endif
]]
-- Warp charts register each actual doorway on the same preserve.
-- Local coordinates east and south. Adjacent openings are one cell apart.
local charts={CENTER=true,WEST=true,EAST=true,NORTH=true}
-- Continuous map coordinates. Each three-tile path has a rigid landing.
local function register(area,eye)
 local x,z=eye[1]-.5,eye[3]-.5
 local function ramp(t) return math.max(0,math.min(1,t)) end
 if area=='CENTER' then return {0,0} end
 if area=='NORTH' then return {-5,-30} end
 if area=='EAST' then return {36,-8-3*ramp((z-12)/13)} end
 -- The two northern paths are seven tiles apart here and ten in North.
 local k=ramp((z-7)/18)
 return {(-25+3*ramp((x-32)/5))*(1-k)-33*k,-9*k}
end
local reserve={}
local function prepareReserve(step)
 local g=love.graphics
 for i,radius in ipairs({118,91,78}) do
  if not reserve[i] then
  local name='reserve'..i..'.png'
  local file=love.filesystem.newFileData(assert(V.mod:read('assets/horizons/'..name)),name)
  local image=g.newImage(file,{mipmaps=true});file:release()
  image:setWrap('repeat','clamp');image:setFilter('linear','linear');image:setMipmapFilter('linear',.85)
  local points={}
  for j=0,256 do
   local a=(j%256)*math.pi/128
   local x,z=25+radius*math.sin(a),7-radius*math.cos(a)
   for _,v in ipairs({0,1})do
    points[#points+1]={x,.75+(195-v*256)*radius*math.pi/2048,z,j/256,v}
   end
  end
  local mesh=g.newMesh(format,points,'strip','static');mesh:setTexture(image)
  reserve[i]={mesh=mesh,image=image}
  if step then step() end
  end
 end
end

local function init(step)
 local config=assert(load(assert(V.mod:read('assets/horizons/placements.lua')), '@horizon-placements'))()
 positions=config.positions;regions=config.regions
 local Fog=V.require('render/FogBackdrop')
 shader=love.graphics.newShader(Fog.GLSL..code:gsub('#ifdef PIXEL',function()return '#ifdef PIXEL\n'..Style.GLSL end,1));Style.sendPalette(shader)
 shader:send('u_coastal',1)
 uniformState={}
 items={}
 maxX,maxY,maxZ=0,0,0
 for _,c in ipairs(config.cards)do
  local bytes=assert(V.mod:read('assets/horizons/'..c.asset))
  local data=love.filesystem.newFileData(bytes,c.asset)
  local image=love.graphics.newImage(data);image:setFilter('linear','linear');image:setWrap('clamp','clamp');data:release()
  local w,h=image:getDimensions();local span=math.sqrt((c.x2-c.x1)^2+(c.z2-c.z1)^2)
  local height=span*h/w;local base=c.base or .75
  local top=base+height*c.groundUV;local bottom=top-height
  maxX=math.max(maxX,math.abs(c.x1),math.abs(c.x2))
  maxY=math.max(maxY,math.abs(top),math.abs(bottom))
  maxZ=math.max(maxZ,math.abs(c.z1),math.abs(c.z2))
  local a={c.x1,top,c.z1,0,0};local b={c.x2,top,c.z2,1,0}
  local cc={c.x2,bottom,c.z2,1,1};local dd={c.x1,bottom,c.z1,0,1}
  local mesh=love.graphics.newMesh(format,{a,b,cc,a,cc,dd},'triangles','static');mesh:setTexture(image)
  items[#items+1]={mesh=mesh,image=image,config=c,colors=Style.get(c.asset,image),
   top=top,bottom=bottom}
  if step then step() end
 end
 for area in pairs(charts)do
  local k='FR_SAFARI_ZONE_'..area
  positions[k]={0,0};regions[k]='reserve'
 end
 Style.finishBake()
 H.Fog=Fog
end
-- The horizon shader modifies clip Z. Test only the left and right planes
-- of this eye, which the vertex shader leaves intact, including on a headset
-- with different fields of view per eye. A card straddling a plane is drawn.
local function outsideHorizontal(item,plane)
 local c=item.config
 local a,b,d=plane[1],plane[2],plane[3]
 return math.max(a*c.x1+d*c.z1,a*c.x2+d*c.z2)
    +b*(b>=0 and item.top or item.bottom)+plane[4] < 0
end
local leftPlane,rightPlane={},{}
-- Private shader. LÖVE keeps its uniforms across graphics pushes and layer
-- switches. Compare values because the frame reuses its fog and grade tables.
local function sendThree(name,t)
 local s=uniformState[name]
 if s and t[1]==s[1] and t[2]==s[2] and t[3]==s[3] then return end
 if not s then s={};uniformState[name]=s end
 s[1],s[2],s[3]=t[1],t[2],t[3]
 shader:send(name,s)
end
local function sendOne(name,v)
 if uniformState[name]~=v then shader:send(name,v);uniformState[name]=v end
end
local function horizontalPlanes(vp,offset)
 for i=1,4 do
  local w,x=vp[12+i],vp[i]
  leftPlane[i],rightPlane[i]=w+x,w-x
 end
 -- Bound float32 error in its separate W/X products, the vertex, the
 -- matrix and vertex minus map-offset subtraction. Pad outwards at edges.
 local pad=.00001*(1+(math.abs(vp[1])+math.abs(vp[13]))*(maxX+math.abs(offset[1]))
    +(math.abs(vp[2])+math.abs(vp[14]))*maxY
    +(math.abs(vp[3])+math.abs(vp[15]))*(maxZ+math.abs(offset[2]))+math.abs(vp[4])+math.abs(vp[16]))
 leftPlane[4]=leftPlane[4]+pad-leftPlane[1]*offset[1]-leftPlane[3]*offset[2]
 rightPlane[4]=rightPlane[4]+pad-rightPlane[1]*offset[1]-rightPlane[3]*offset[2]
end
local function draw(vp,eye,m,env,mapId)
 local area=mapId:match('^FR_SAFARI_ZONE_(%u+)$')
 local safari=charts[area]
 if safari and not reserve[3] then prepareReserve() end
 local offset=safari and register(area,eye) or positions[mapId];local g=love.graphics
 g.setShader(shader);g.setDepthMode();g.setMeshCullMode('none');g.setColor(1,1,1,1);g.setBlendMode('alpha')
 shader:send('u_vp','row',vp);shader:send('u_eye',eye)
 offsetValue[1],offsetValue[2],offsetValue[3]=offset[1],0,offset[2]
 sendThree('u_offset',offsetValue)
 sendThree('u_fog',env.fog);sendOne('u_m',m)
 local grade=env.grade
 sendThree('u_mul',grade and grade.mul or identityGrade);sendThree('u_add',grade and grade.add or zeroGrade)
 local b=env.fogBackdrop
 if b then
  sendOne('u_fogSkyOn',1);shader:send('u_fogSkyEye',eye)
  sendThree('u_fogSkyZenith',b.zenith);sendThree('u_fogSkyHorizon',b.horizon);sendOne('u_fogSkyBands',b.image)
 else
  sendOne('u_fogSkyOn',0);sendThree('u_fogSkyHorizon',env.fogColor)
 end
 sendOne('u_reserve',safari and 1 or 0)
 if safari then
  shader:send('u_nativeColors',items[1].colors)
  g.setDepthMode('lequal',true)
  for _,part in ipairs(reserve)do g.draw(part.mesh)end
  H.stats={map=mapId,fog=env.fog,fogColor=env.fogColor,grade=grade or {},eye=eye,offset=offset,cards=3,radii={118,91,78}}
  return 3
 end
 local worldX,worldZ=eye[1]+offset[1],eye[3]+offset[2]
 for _,item in ipairs(items)do
  local c=item.config;local dx,dz=(c.x1+c.x2)*.5-worldX,(c.z1+c.z2)*.5-worldZ
  item.distance2=dx*dx+dz*dz
 end
 table.sort(items,function(a,b)return a.distance2>b.distance2 end)
 horizontalPlanes(vp,offset)
 g.setDepthMode('lequal',true)
 local rendered=0
 for _,item in ipairs(items)do
  if item.config.region==regions[mapId]
      and not outsideHorizontal(item,leftPlane) and not outsideHorizontal(item,rightPlane) then
   shader:send('u_nativeColors',item.colors)
   g.draw(item.mesh)
   rendered=rendered+1
  end
 end
 H.stats={map=mapId,fog=env.fog,fogColor=env.fogColor,grade=grade or {},eye=eye,offset=offset,cards=rendered,
  atmosphere='Live fog range/palette; whole-landform attenuation and low mist; native terrain unchanged'}
 return rendered
end
-- Only the preparation job yields. If Continue skips before completion,
-- drain the very same job before the first draw using the partial state.
local pending
local function advance()
 local ok,why=coroutine.resume(pending)
 if not ok then H.release();return false,tostring(why) end
 if coroutine.status(pending)=='dead' then pending=nil end
 return not pending
end
function H.prepareStep()
 if V.mod.options:get('contextual_horizons')==false then return true end
 if not pending then
  if positions and reserve[3] then return true end
  pending=coroutine.create(function()
   if not positions then init(coroutine.yield) end
   prepareReserve(coroutine.yield)
   print('[FR49] prepared sky images and three Safari layers')
  end)
 end
 return advance()
end
function H.release()
 pending=nil
 for _,v in ipairs(reserve)do v.mesh:release();v.image:release()end;reserve={}
 for _,item in ipairs(items or {}) do item.mesh:release();item.image:release() end
 Style.release()
 if shader then shader:release() end
 shader,items,positions,uniformState=nil,nil,nil,nil
 H.stats={};H.failed=nil
end
function H.coastal(mapId)
 if not positions or not regions or not regions[mapId] then return false end
 for _,item in ipairs(items or {})do
  if item.config.region==regions[mapId] and (item.config.asset=='islands.png' or item.config.key=='six-woodland' or item.config.key=='one-volcanic' or item.config.key=='three-woodland' or item.config.key=='two-upland') then return item.config end
 end
 return false
end
function H.active(mapId,outdoor)
 if not outdoor or H.failed then return false end
 if V.mod.options:get('contextual_horizons')==false then return false end
 while pending do
  local done,why=advance()
  if why then break end
 end
 if not positions then
  local ok,why=pcall(init)
  if not ok then H.release();H.failed=tostring(why);print('[Horizons] disabled: '..H.failed);return false end
 end
 return positions[mapId]~=nil
end
function H.draw(vp,eye,m,env,mapId,outdoor)
 if not H.active(mapId,outdoor) then H.stats={active=false,map=mapId};return 0 end
 love.graphics.push('all')
 local ok,result=pcall(draw,vp,eye,m,env,mapId)
 love.graphics.pop()
 if not ok then H.failed=tostring(result);H.stats={active=false,error=H.failed};print('[Horizons] disabled: '..H.failed);return 0 end
 H.stats.active=true
 return result
end
return H

