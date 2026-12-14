-- One speculative producer per Scene. Only the frame coroutine creates graphics.
local V=...
local S={}
-- Outdoor placements checked against the foreground renderer, including the 3344 crossing fixtures.
local ALLOW={FR_ROUTE_1=true,FR_ROUTE_15=true,FR_ROUTE_18=true,FR_ROUTE_22=true,FR_ROUTE_2=true,FR_PEWTER_CITY=true,FR_ROUTE_3=true,FR_ROUTE_4=true,
  FR_CERULEAN_CITY=true,FR_ROUTE_24=true,FR_ROUTE_25=true,
  FR_ROUTE_5=true,FR_ROUTE_8=true,FR_ROUTE_9=true,FR_ROUTE_17=true}
local Snapshot=V.require('perf/FrPrepareCpuSnapshot')
local Geometry=V.require('perf/FrStreamGeometry')
local vt=V.require('render/FrlgVoxelTrees')
local clock=love.timer.getTime
local source
function S.close(scene)
  local p=scene.nextProducer
  if p then
    p.stop:push(true)
    scene.lastProducer=p.thread
  end
  scene.nextProducer=nil
  scene.streamWaiting=nil
end
function S.valid(scene,j)
  local m=scene.streamGeneration
  if j.generation~=m or scene.shadows~=j.fixedSetting or j.treeGeneration~=vt.generation() then return false end
  for _,p in ipairs(scene.placed) do
    if p.key==j.key and p.def then return j.layout==scene.source.layoutVersion(p.def.midLayout) end
  end
  return false
end
-- Limit native atlas warm-up to a cold root's existing loading screen.
function S.prime(scene,checkpoint)
  -- On cold arrival, warm at most two adjacent pairs during the existing
  -- loading screen. This does not admit a city's own mesh to the worker.
  if not ALLOW[scene.rootId] and scene.rootId~='FR_LAVENDER_TOWN' and scene.rootId~='FR_FUCHSIA_CITY' and scene.rootId~='FR_VIRIDIAN_CITY' then return end
  local seen,n={},0
  for _,p in ipairs(scene.placed) do
    if p.def and p.key~=scene.rootId and ALLOW[p.key] and not scene.cache[p.key] then
      local pair=p.def.pair or (p.def.midLayout or {}).pair
      if pair and not seen[pair] then
        seen[pair]=true
        local start=clock()
        local ok,atlas=pcall(scene.source.atlasFor,scene.source,pair)
        scene.log(('stream3342 atlas %s ready=%s wall=%.1f'):format(p.key,tostring(ok and atlas~=nil),(clock()-start)*1000))
        n=n+1
        if n==2 then break end
        checkpoint()
      end
    end
  end
end
function S.admit(scene,j,input,plan,mode)
  if not (j and not j.nativeRetry and ALLOW[j.key] and (j.adopted or (not j.root and j.key~=scene.rootId))
      and j.key==input.mapId and not (j.run or j.maskOnly or j.lowPri or j.border or input.isBorder)
      and scene.retroGrass and scene.voxelTrees and vt.active() and scene.active and scene.active.job==j
      and not scene.cache[j.key] and not scene.nextProducer and not scene.streamingDisabled
      and (plan==nil or plan=='skip' or (plan=='now' and mode=='fixed'))) then return false end
  if scene.lastProducer and scene.lastProducer:isRunning() then return false end
  if input.kind=='cave' or input.kind=='indoor' or not love.thread then return false end
  j.stream=true;j.layout=input.layoutVersion;j.fixedSetting=scene.shadows;j.mode=mode;j.plan=plan
  j.treeGeneration=vt.generation();j.generation=scene.streamGeneration
  return true
end
local function install(cache,name,desc,held,checkpoint)
  if desc.existing then assert(cache[name] and held[name]==cache[name]);return 1 end
  if cache[name] then return 1 end
  local t={tris=desc.tris,height=desc.height,radius=desc.radius,layers={}}
  local ok,why=pcall(function()
    for k,layer in pairs(desc.layers) do
      local m=love.graphics.newMesh(vt.FORMAT,layer.verts,"triangles","static")
      t.layers[k]=m
      m:setVertexMap(layer.indices,"uint16")
    end
  end)
  if not ok then for _,m in pairs(t.layers) do m:release() end;error(why) end
  cache[name]=t
  checkpoint()
  return 0
end
function S.collect(scene,j,input,sun,yieldPoint)
  local start=clock()
  local T=love.thread
  local p={inbox=T.newChannel(),out=T.newChannel(),stop=T.newChannel()}
  scene.nextProducer=p
  if not source then source=assert(V.mod:read('lib/perf/FrStreamWorker.lua')) end
  p.thread=T.newThread(source)
  local pair=input.pair
  local ts=assert(scene.source.NativeTileset.get(pair))
  local u,o=scene:_atlasData(pair)
  assert(u and (not ts.layered or o),'canonical atlas unavailable')
  -- Transfer private pixel copies. Palette animation and RTC repaint remain live.
  local tiles={imageData=u:clone(),overImageData=o and o:clone(),cols=ts.cols,
     layered=ts.layered,cpuAtlas=true,midToSlot=ts.midToSlot}
  yieldPoint()
  local held,resident={},{}
  for name,v in pairs(scene.voxelTrees.templates)do held[name]=v;resident[name]=true end
  local s=Snapshot.capture(input,yieldPoint,{methods={},texels={}})
  local grid,callbacks=s.grid,s.callbacks
  s.grid={};s.callbacks={}
  local n=0
  for k,v in pairs(callbacks)do s.callbacks[k]={};for _ in pairs(v)do n=n+1 end end
  local ch=p.inbox
  ch:push({rows=input.height,callbacks=n,id=j.key,pair=pair,resident=resident,
    sun=sun,tiles=tiles,horizons=V.mod.options:get('contextual_horizons')})
  p.thread:start(ch,p.out,p.stop)
  ch:push(s)
  for y=0,input.height-1 do
    local row={}
    for x=1,input.width do local k=y*input.width+x;row[k]=grid[k]end
    ch:push(row);yieldPoint()
  end
  for name,lines in pairs(callbacks)do
    for y,v in pairs(lines)do ch:push({name=name,y=y,data=v});yieldPoint() end
  end
  local sent=clock()
  local streams={}
  local function receive()
    while p.out:getCount()==0 do
      if not p.thread:isRunning() and p.out:getCount()==0 then error(p.thread:getError() or "empty result") end
      assert(clock()-sent<18,"worker timeout")
      scene.streamWaiting=true
      coroutine.yield()
      scene.streamWaiting=nil
    end
    local packet=assert(p.out:pop())
    if packet.error then error(packet.error) end
    return packet
  end
  local obj=receive()
  while obj.layer do
    local rows=streams[obj.layer] or {};streams[obj.layer]=rows
    for _,r in ipairs(obj.rows) do rows[#rows+1]=r end
    yieldPoint()
    obj=receive()
  end
  assert(obj.id==j.key and scene.nextProducer==p and S.valid(scene,j),'stale destination')
  scene.nextProducer=nil;scene.lastProducer=p.thread
  yieldPoint()
  local g=Geometry.restore(obj.payload,yieldPoint)
  for k,rows in pairs(streams) do
    if k=='_buildings' then g.stats.buildingInfo=rows else g[k]=rows end
  end
  for _,building in ipairs(g.stats.buildingInfo or {}) do
    for i,win in ipairs(building.nativeWindowTriangles or {}) do
      if win.streamLayer then
        local list,offset=assert(g[win.streamLayer]),win.streamIndex
        local vertices=win.vertices
        for k=1,3 do
          local v=assert(list[offset+k-1],'invalid native window index')
          for j=1,8 do assert(v[j]==vertices[k][j],'stale native window') end
          vertices[k]=v
        end
        win.streamLayer,win.streamIndex=nil,nil
      end
      if i%128==0 then yieldPoint() end
    end
  end
  local reuse,total=0,0
  for name,desc in pairs(obj.templates) do
    reuse=reuse+install(scene.voxelTrees.templates,name,desc,held,yieldPoint)
    total=total+1
  end
  assert((obj.mask~=nil)==(sun~=nil))
  g.streamBuffer=obj.buffer
  g.streamShadow=obj.mask and {mask=obj.mask,top=obj.top,hidden=obj.hidden,capped=obj.capped}
  scene.log(('stream3342 cpu %s snapshotWall=%.1f setup=%.1f mesh=%.1f shadow=%.1f pack=%.1f wall=%.1f reused=%d/%d'):format(
    j.key,(sent-start)*1000,obj.setup,obj.mesh,obj.shadow,obj.pack,(clock()-start)*1000,reuse,total))
  return g
end
-- Project the last few frames of actual motion. Ignore resets/rebases and stay
-- inside the existing distance limit. Never demote a root or its border.
function S.track(scene,p,reset)
  local t=clock()
  local prev=scene.streamMotion
  if not p or reset then scene.streamMotion=nil;return end
  local dx,dz=0,0
  if prev then
    local dt=t-prev.t
    if dt<.001 then return end
    if dt<.4 and math.abs(p.x-prev.x)+math.abs(p.z-prev.z)<3 then
      local a=math.min(1,dt*8)
      dx=prev.dx*(1-a)+a*(p.x-prev.x)/dt
      dz=prev.dz*(1-a)+a*(p.z-prev.z)/dt
    end
  end
  scene.streamMotion={x=p.x,z=p.z,dx=dx,dz=dz,t=t}
end
function S.rank(p,j,d)
  if not p then return d end
  local speed=math.sqrt(p.dx*p.dx+p.dz*p.dz)
  if speed<.1 then return d end
  local lead=math.min(2.5,22/speed)
  local x,z=p.x+p.dx*lead,p.z+p.dz*lead
  local dx=math.max(j.ox-x,0,x-j.ox-j.w)
  local dz=math.max(j.oy-z,0,z-j.oy-j.h)
  return math.max(.6,.25*d+.75*math.min(d,math.sqrt(dx*dx+dz*dz)))
end
return S

