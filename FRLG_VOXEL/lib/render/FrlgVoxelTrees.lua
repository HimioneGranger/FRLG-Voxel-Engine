local V=...
local S=V.require("render/Shaders")
local Landscape=V.require('render/FrlgLandscapeDetail')
local ForestCopies=V.require("render/FrlgForestCopies")
local Deform=V.require("grass/GrassDeform")
local VoxelTree=V.require("mesh/FrlgVoxelTree")
local M={VERSION="fr-voxel-trees 2"}

M.NEAR_CELLS=6
M.TRANSITION_START_CELLS=4
M.TRANSITION_END_CELLS=8
M.BUCKET_CELLS=4
M.RESTING_GRASS=2
M.LAYERS={"under","over"}
M.FORMAT={{"VertexPosition","float",3},{"VertexTexCoord","float",2},{"VertexNormal","float",3},
  {"VertexGrassShade","float",1}}
M.INSTANCE_FORMAT={{"VertexGrassOffset","float",3}}

local floor,max,min=math.floor,math.max,math.min
local R={};R.__index=R
local generation=0

function M.supported()
  local g=love.graphics
  if not (g and g.drawInstanced and g.getSupported) then return false end
  local ok,features=pcall(g.getSupported)
  return ok and type(features)=="table" and features.instancing==true
end

function M.active() return VoxelTree.enabled end
function M.generation() return generation end

-- Draw policy only: reuse the already-authored coarse stamp at every distance.
-- Keep world records, native sources, placements and detailed templates intact.
local lowQuality=false
function M.setLowQuality(on)
  local nextValue=on==true
  if nextValue==lowQuality then return false end
  lowQuality=nextValue
  return true
end
function M.lowQuality() return lowQuality end
M.setForestCopies=ForestCopies.setEnabled

function M.setActive(on)
  local enabled=on==true and M.supported()
  if enabled==VoxelTree.enabled then return false end
  VoxelTree.enabled=enabled
  generation=generation+1
  return true
end

function M.new() return setmetatable({templates={},records={},boundInstances={}},R) end

-- Exact indexing and compact GPU rows leave CPU stamps, cache, triangle order
-- and winding intact. Resting trees do not bend, so root/flex are not fetched.
local function templateRows(vertices,checkpoint,segments)
  local segmentIndex,offset,source=1,1,segments and segments[1]
  local unique,indices,lookup={},{},{}
  for i,v in ipairs(vertices) do
    -- Keep the original thirteen-value key, including root/flex, so the exact
    -- original deduplication and index expansion remain unchanged.
    local key
    if source then
      -- The cache stores this exact key. Reading the source row avoids
      -- crossing back into the packer with all thirteen decoded doubles.
      key=source:sub(offset,offset+103)
      offset=offset+104
      if offset>#source then
        segmentIndex=segmentIndex+1
        offset,source=1,segments[segmentIndex]
      end
    else
      key=love.data.pack("string","<ddddddddddddd",
      v[1] or 0,v[2] or 0,v[3] or 0,v[4] or 0,v[5] or 0,v[6] or 0,v[7] or 0,
      v[8] or 0,v[9] or 0,v[10] or 0,v[11] or 0,v[12] or 0,v[13] or 0)
    end
    local index=lookup[key]
    if not index then
      index=#unique+1;lookup[key]=index
      unique[index]={v[1] or 0,v[2] or 0,v[3] or 0,v[4] or 0,v[5] or 0,
        v[6] or 0,v[7] or 0,v[8] or 0,v[13] or 0}
    end
    indices[i]=index
    if checkpoint and i%192==0 then checkpoint() end
  end
  return {vertices=unique,indices=indices}
end

local function uploadLayers(template,rows)
  for _,layer in ipairs(M.LAYERS) do
    local prepared=rows[layer]
    if prepared then
      local mesh=love.graphics.newMesh(M.FORMAT,prepared.vertices,"triangles","static")
      template.layers[layer]=mesh
      mesh:setVertexMap(prepared.indices)
    end
  end
end

function R:needsPackedTemplate(pair,key)
  return self.templates[pair..":"..key]==nil
end

function R:template(pair,key,stamp,checkpoint,sourceRows)
  local cache=self.templates
  local id=pair..":"..key
  if cache[id] then return cache[id] end
  local rows={}
  for _,layer in ipairs(M.LAYERS) do
    if #stamp[layer]>0 then rows[layer]=templateRows(stamp[layer],checkpoint,sourceRows and sourceRows[layer]) end
  end
  -- A second coroutine may have finished this template while this one was indexing.
  if cache~=self.templates then return nil end
  if cache[id] then return cache[id] end
  local template={tris=stamp.tris,radius=stamp.radius,height=stamp.height,layers={},
    forestSamples=ForestCopies.samples(pair,key,stamp)}
  local ok,reason=pcall(uploadLayers,template,rows)
  if not ok then
    for _,mesh in pairs(template.layers) do mesh:release() end
    error(reason,0)
  end
  cache[id]=template
  return template
end

-- Keep checkpoints in shared template indexing. Record-owned instance buffers are built
-- synchronously after every required template has been published successfully.
function R:prepareTemplates(out,checkpoint,sourceRows)
  local cold=0
  for key,stamp in pairs(out.stamps) do
    if not self.templates[out.pair..":"..key] then
      cold=cold+1
      if not self:template(out.pair,key,stamp,checkpoint,sourceRows and sourceRows[key]) then return false end
    end
  end
  return true,cold
end

-- Distinct native columns use 3 cells across and usually just 2 between
-- successive roots. Fit only the facing half of a tight pair. Keep the
-- centre 8 pixels of wood and all world roots fixed at both distances.
local crownFormat={{"VertexGrassOffset","float",3},{"VertexCrownFit","float",4}}
local function fitCrowns(order,gate)
  local grid={}
  for _,bucket in ipairs(order) do
    for _,p in ipairs(bucket.offsets) do
      local z=p[3]
      grid[z]=grid[z] or {};grid[z][p[1]]=p[2]
    end
  end
  for _,bucket in ipairs(order) do
    for _,p in ipairs(bucket.offsets) do
      local x,y,z=p[1],p[2],p[3]
      local function closed(dx,dz)
        local row=grid[z+dz];return row and row[x+dx]==y
      end
      -- A single offset pair near the bend also shares a column of artwork.
      local function lateral(dx)
        if closed(dx,1) or closed(dx,-1) or closed(dx,0) then return .4125 end
        return .05
      end
      p[4],p[5]=lateral(-2),closed(0,-2) and .4125 or .05
      p[6],p[7]=lateral( 2),closed(0, 2) and .4125 or .05
      -- Back row stays behind the gate at z=69.
      if gate and z==70.25 and x>=24 and x<35 then p[5]=math.max(p[5],.225) end
    end
  end
end

-- Leave room for a whole medium voxel to crossfade into the coarse
-- model. The two levels have identical outward limits. Open faces can
-- reach over a path. Facing crowns share the space between their roots.
local function safariFit(order,west)
  local all={}
  for _,bucket in ipairs(order)do
    for _,p in ipairs(bucket.offsets)do
      if bucket.near.height>2 then all[#all+1]=p else p[4],p[5],p[6],p[7]=0,0,0,0 end
    end
  end
  for _,p in ipairs(all)do
    local x,z=p[1],p[3]
    local l,n,r,s=2.125,2.125,2.125,2.125
    -- Across the log corridors spread the overhead branches into the
    -- open side of the row. The root and the visible trunk stay fixed.
    for _,q in ipairs(all)do
      local dx,dz=q[1]-x,q[3]-z
      if math.abs(dz)<1.5 and math.abs(dx)>=6 and math.abs(dx)<=8 then
        local reach=min(3.5,math.abs(dx)*.5-.0625)
        if dx>0 then r=reach else l=reach end
      end
      if math.abs(dx)<1.5 and math.abs(dz)>=5 and math.abs(dz)<=8 then
        local reach=min(3.5,math.abs(dz)*.5-.0625)
        if dz>0 then s=reach else n=reach end
      end
    end
    for _,q in ipairs(all)do
      if q~=p then
        local dx,dz=q[1]-x,q[3]-z
        local a,b=math.abs(dx),math.abs(dz)
        if a<=7 and b<=7 then
          if a>=b then
            local w=a*.5-.015625
            if dx<0 then l=min(l,w) else r=min(r,w) end
          else
            local w=b*.5-.015625
            if dz<0 then n=min(n,w) else s=min(s,w) end
          end
        end
      end
    end
    if west and x>10 and x<16 and z<1 then s=min(s,1.4375) end
    if west and z>=1 and z<8 then
      if x==8.5 then r=min(r,1.4375) end
      if x==17.5 then l=min(l,1.4375) end
    end
    local function slope(w) return (1.5-w)/.75 end
    p[4],p[5],p[6],p[7]=slope(l),slope(n),slope(r),slope(s)
  end
end


local Visibility49
if love and love.system and love.system.getOS and love.system.getOS()=='Android' then
  local ok,lib=pcall(require,'src.render.QuestVisibility')
  if ok then Visibility49=lib else print('[FR49] Lua visibility fallback '..tostring(lib)) end
end
function R:build(rec,out)
  self:releaseRecord(rec)
  if not out or #out.trees==0 then return 0 end
  local buckets,order,groups,byTemplate={},{},{},{}
  local function group(template,pass)
    local byPass=byTemplate[template]
    if not byPass then byPass={};byTemplate[template]=byPass end
    local g=byPass[pass]
    if not g then g={template=template,pass=pass,capacity=0,rows={},count=0};byPass[pass]=g;groups[#groups+1]=g end
    return g
  end
  for _,tree in ipairs(out.trees) do
    local key=floor(tree.x/M.BUCKET_CELLS)..":"..floor(tree.z/M.BUCKET_CELLS)..":"..tree.near..":"..tree.far
    local bucket=buckets[key]
    if not bucket then
      bucket={mediumKey=tree.near,near=self:template(out.pair,tree.near,out.stamps[tree.near]),
        far=self:template(out.pair,tree.far,out.stamps[tree.far]),offsets={},
        x0=math.huge,y0=math.huge,z0=math.huge,x1=-math.huge,y1=-math.huge,z1=-math.huge}
      buckets[key],order[#order+1]=bucket,bucket
    end
    bucket.offsets[#bucket.offsets+1]={tree.x,tree.y,tree.z}
    local radius=max(bucket.near.radius,bucket.far.radius)
    local height=max(bucket.near.height,bucket.far.height)
    bucket.x0,bucket.x1=min(bucket.x0,tree.x-radius),max(bucket.x1,tree.x+radius)
    bucket.z0,bucket.z1=min(bucket.z0,tree.z-radius),max(bucket.z1,tree.z+radius)
    bucket.y0,bucket.y1=min(bucket.y0,tree.y),max(bucket.y1,tree.y+height)
  end
  local tris=0
  local forest=out.pair=="general__rom_082d4dc4" and #order>0
  for _,bucket in ipairs(order) do
    ForestCopies.prepare(rec,bucket)
    forest=forest and bucket.near.forestSamples and bucket.far.forestSamples
      and bucket.near.tris==11456 and bucket.far.tris==888
    bucket.count=#bucket.offsets
    local same=bucket.near==bucket.far
    bucket.nearGroup,bucket.farGroup=group(bucket.near,same and 0 or 1),group(bucket.far,same and 0 or -1)
    bucket.radius=max(bucket.near.radius,bucket.far.radius)
    bucket.height=max(bucket.near.height,bucket.far.height)
    bucket.nearGroup.capacity=bucket.nearGroup.capacity+bucket.count
    if bucket.farGroup~=bucket.nearGroup then bucket.farGroup.capacity=bucket.farGroup.capacity+bucket.count end
    tris=tris+bucket.far.tris*bucket.count
  end
  if Landscape.matches(order[1].mediumKey) then
    groups.landscape=Landscape.prepare(self,M.FORMAT,out,order)
  end
  local fit=forest or (groups.landscape and groups.landscape.family=='Berry')
  if fit then fitCrowns(order,rec.key=='FR_VIRIDIAN_FOREST' and not rec.isBorder) end
  if out.pair=='general__rom_082d4b54' and out.stamps['safari-broadleaf@2'] then
    fit=true
    groups.safari=true
    safariFit(order,rec.key=='FR_SAFARI_ZONE_WEST')
  end
  for _,g in ipairs(groups) do
    g.crownFit=fit
    -- Retain bounded reusable CPU rows and GPU capacity for either eye's culling.
    for i=1,g.capacity do g.rows[i]={0,0,0} end
    g.instances=love.graphics.newMesh(fit and crownFormat or M.INSTANCE_FORMAT,g.capacity,"points","stream")
  end
  if forest then
    groups.detail=V.require("render/FrlgForestDetail")
    groups.detail.prepare(self,M.FORMAT)
  end
  -- Static, ordered spans of adjacent buckets. Never regroup instances by eye.
  -- Padding only affects broad-phase tests. Exact edge cases use the old path.
  local spans={}
  local span
  for i,b in ipairs(order) do
    if not span or i-span.first>=6 or b.x1-span.x0>25 or span.x1-b.x0>25
      or b.z1-span.z0>17 or span.z1-b.z0>17 then
      span={first=i,x0=b.x0,z0=b.z0,x1=b.x1,z1=b.z1,y0=b.y0,y1=b.y1}
      spans[#spans+1]=span
    end
    span.last=i
    span.x0,span.z0,span.y0=min(span.x0,b.x0),min(span.z0,b.z0),min(span.y0,b.y0)
    span.x1,span.z1,span.y1=max(span.x1,b.x1),max(span.z1,b.z1),max(span.y1,b.y1)
  end
  groups.spans=spans
  if Visibility49 then groups.select49=Visibility49.trees(order,groups) end
  rec.frVoxelTrees,rec.frVoxelTreeGroups,rec.frVoxelOwner=order,groups,self
  self.records[rec]=true
  return tris
end

local function bindRecord(scene,env,shader,rec)
  S.send(shader,"u_mvp","row",rec.mvp)
  S.dark(shader,env,rec)
  S.ao(shader,false)
  S.emissive(shader,nil)
  if env.shadows and rec.shadow and (not scene.shadowCurrent or scene:shadowCurrent(rec)) then
    S.shadow(shader,rec.shadow,rec.shadowXf[1],rec.shadowXf[2])
  elseif rec.poolsOnly then
    S.shadow(shader,rec.poolsOnly,rec.shadowXf[1],rec.shadowXf[2],nil,nil,true)
  else
    S.shadow(shader,nil)
  end
end

local function drawInstances(mesh,bucket,texture,shader,state,bindings)
  if mesh:getTexture()~=texture then mesh:setTexture(texture) end
  if state.texture~=texture then S.texSize(shader,texture);state.texture=texture end
  -- Each template mesh belongs to this renderer. Preserve its instance
  -- binding across eyes; a different record or LOD pass replaces it here.
  if bindings[mesh] ~= bucket.instances then
    mesh:attachAttribute("VertexGrassOffset",bucket.instances,"perinstance")
    if bucket.crownFit then mesh:attachAttribute("VertexCrownFit",bucket.instances,"perinstance") end
    bindings[mesh] = bucket.instances
  end
  love.graphics.drawInstanced(mesh,bucket.count)
end

local function append(g,offset)
  local n=g.count+1
  if g.rows[n]~=offset then g.rows[n]=offset;g.dirty=true end
  g.count=n
end

function R:draw(scene,env,planes,visible,shader,counters)
  local state=self.drawState or {};self.drawState=state;state.texture=nil;state.rec=nil
  local resting=false
  local low=lowQuality -- one mode for this complete eye pass; no generation/cache reset
  local nearSquared=M.NEAR_CELLS*M.NEAR_CELLS
  local beginSquared=M.TRANSITION_START_CELLS*M.TRANSITION_START_CELLS
  local endSquared=M.TRANSITION_END_CELLS*M.TRANSITION_END_CELLS
  local farSquared=env.far*env.far
  -- The companion CUTOUT shader uses a constant root-distance blend per
  -- instance. Older shaders keep a single LOD instead of drawing both whole.
  local transition=shader.hasUniform and shader:hasUniform("u_treeLod") and shader:hasUniform("u_treeLodCamera")
  local lod=state.lod or {0,0,0,0};state.lod=lod
  local camera=state.camera or {0,0};state.camera=camera
  lod[1],lod[2],lod[3],lod[4]=0,M.TRANSITION_START_CELLS,M.TRANSITION_END_CELLS,0
  S.send(shader,"u_treeLod",lod)
  for _,rec in ipairs(scene.visible or {}) do
    local groups=rec.frVoxelTreeGroups
    if groups then
      local useCompact,inside
      local detail
      if groups.detail and not low and not S.override and transition then
        if not self.forestDetail then groups.detail.prepare(self,M.FORMAT) end
        detail=groups.detail.live(self,rec)
      end
      local landscape=groups.landscape
      if landscape and (not low or landscape.family=="Berry") and not S.override and transition and Landscape.live(landscape,rec) then
        detail=landscape
      end
      lod[4]=groups.safari and 2 or (detail and groups[1].crownFit and 1 or 0)
      local start2,finish2=beginSquared,endSquared
      if detail or groups.safari then
        -- Use one block size throughout arm's reach, fade only beyond the path.
        lod[2],lod[3]=8,11
        start2,finish2=64,121
        -- Only the live Viridian medium pair. Preserve the shader's 8..11
        -- blend and its head-centre camera. The 4x4 Bayer cutoffs span
        -- 1/32..31/32. Even allowing 1/16 cell distance and 1/128 weight
        -- error, the skipped pass covers zero pixels within 3/16 of each end.
        -- These selection bounds feed both the Lua and native selectors.
        if detail and groups.detail and not landscape and not groups.safari
           and rec.key=="FR_VIRIDIAN_FOREST" and not rec.isBorder then
          start2,finish2=8.1875^2,10.8125^2
        end
      else
        lod[2],lod[3]=M.TRANSITION_START_CELLS,M.TRANSITION_END_CELLS
      end
      for _,g in ipairs(groups) do g.count=0;g.dirty=false end
      -- Bucket bounds remain a conservative broad phase. Select and cull each
      -- tree independently so a nearby neighbour cannot promote a whole block.
      -- Visibility is still evaluated per eye; LOD uses the shared head centre.
      local ox,oz,camX,camZ=rec.ox,rec.oz,env.camX,env.camZ
      local buckets=rec.frVoxelTrees
      local fast=scene.boxVisible==visible
      local native=false
      if fast and transition and groups.select49 then
        if rec.forestRepeatCount then
          useCompact=detail or (ForestCopies.enabled and ForestCopies.admit(scene,rec,shader))
        end
        local flags=(detail and 1 or 0)+(groups.safari and 2 or 0)+(low and 4 or 0)+(useCompact and 8 or 0)
        native,inside=groups.select49(planes,ox,oz,camX,camZ,farSquared,start2,finish2,flags)
      end
      if not native then
      for _,g in ipairs(groups)do g.visibleKey=nil end
      for _,span in ipairs(groups.spans) do
        local x0,z0,x1,z1=span.x0+ox-.001,span.z0+oz-.001,span.x1+ox+.001,span.z1+oz+.001
        local dx,dz=max(x0-camX,0,camX-x1),max(z0-camZ,0,camZ-z1)
        if dx*dx+dz*dz<=farSquared and (not fast or visible(planes,x0,span.y0-.001,z0,x1,span.y1+.001,z1)) then
          dx,dz=max(camX-x0,x1-camX),max(camZ-z0,z1-camZ)
          -- Scene.boxVisible selects the support vertex for each plane. Reversing
          -- the bounds tests its opposite vertex (all corners must be inside).
          local full=fast and dx*dx+dz*dz<=farSquared and visible(planes,x1,span.y1+.001,z1,x0,span.y0-.001,z0)
          for i=span.first,span.last do
            local bucket=buckets[i]
            local accepted,allIn=full,full
            if not full then
              local bx,bz,ex,ez=bucket.x0+ox,bucket.z0+oz,bucket.x1+ox,bucket.z1+oz
              dx,dz=max(bx-camX,0,camX-ex),max(bz-camZ,0,camZ-ez)
              accepted=dx*dx+dz*dz<=farSquared and visible(planes,bx,bucket.y0,bz,ex,bucket.y1,ez)
              if accepted and fast and bucket.count>2 then
                dx,dz=max(camX-bx,ex-camX)+.001,max(camZ-bz,ez-camZ)+.001
                allIn=dx*dx+dz*dz<=farSquared and visible(planes,ex+.001,bucket.y1+.001,ez+.001,bx-.001,bucket.y0-.001,bz-.001)
              end
            end
            if accepted then
              local radius,height=bucket.radius,bucket.height
              local offsets=bucket.offsets
              if bucket.forestCompact and detail then
                -- Same opaque palette, position and pass. Keep the last identical copy.
                offsets=bucket.forestCompact
              elseif bucket.forestCompact and ForestCopies.enabled then
                if useCompact==nil then useCompact=ForestCopies.admit(scene,rec,shader) end
                if useCompact then offsets=bucket.forestCompact end
              end
              local batch
              if allIn and detail and not groups.safari then
                local ax=max(bucket.x0+ox-camX,0,camX-bucket.x1-ox)
                local az=max(bucket.z0+oz-camZ,0,camZ-bucket.z1-oz)
                if ax*ax+az*az>finish2+.01 then
                  batch=(bucket.stable or bucket.nearGroup==bucket.farGroup) and bucket.nearGroup or bucket.farGroup
                end
              end
              if batch then
                local rows,n=batch.rows,batch.count
                for i=1,#offsets do
                  local v=offsets[i]
                  if rows[n+i]~=v then rows[n+i]=v;batch.dirty=true end
                end
                batch.count=n+#offsets
              else
              for _,offset in ipairs(offsets) do
                local x,y,z=offset[1]+ox,offset[2],offset[3]+oz
                local admitted=allIn
                if not admitted then
                  local tx,tz=max(x-radius-camX,0,camX-x-radius),max(z-radius-camZ,0,camZ-z-radius)
                  admitted=tx*tx+tz*tz<=farSquared and visible(planes,x-radius,y,z-radius,x+radius,y+height,z+radius)
                end
                if admitted then
                  local cx,cz=x-camX,z-camZ
                  local d2=cx*cx+cz*cz
                  if detail and d2<3.24 or groups.safari and d2<=radius*radius*2 then inside=true end
                  if low then
                    append(bucket.farGroup,offset)
                  elseif detail and bucket.stable then
                    append(bucket.nearGroup,offset)
                  elseif bucket.nearGroup==bucket.farGroup then
                    append(bucket.nearGroup,offset)
                  elseif transition then
                    if d2<finish2 then append(bucket.nearGroup,offset) end
                    if d2>start2 then append(bucket.farGroup,offset) end
                  else
                    append(d2<=nearSquared and bucket.nearGroup or bucket.farGroup,offset)
                  end
                  end
                end
              end
            end
          end
        end
      end
      end -- interpreter fallback
      local previousCull
      for _,g in ipairs(groups) do
        if g.count>0 then
          if not resting then S.send(shader,"u_grassOn",M.RESTING_GRASS);resting=true end
          if state.rec~=rec then
            bindRecord(scene,env,shader,rec);state.rec=rec
            camera[1],camera[2]=env.camX-rec.ox,env.camZ-rec.oz
            S.send(shader,"u_treeLodCamera",camera)
          end
          -- The far template is fully opaque nearby in low mode. Its normal
          -- complementary transition mask would otherwise hide it near you.
          lod[1]=transition and not low and not (detail and g.stable) and g.pass or 0
          S.send(shader,"u_treeLod",lod)
          -- Both eyes keep separate visibility decisions. Only the upload is
          -- reused when the ordered instance membership is exactly identical.
          if g.dirty or g.uploadCount~=g.count then
            g.instances:setVertices(g.rows,1,g.count);g.uploadCount=g.count
          end
          -- Leave both sides when the camera can intersect a tree.
          if groups.safari and not previousCull and not inside then
            previousCull=love.graphics.getMeshCullMode()
            love.graphics.setMeshCullMode('back')
          end
          -- Low mode keeps existing visuals, except the new conifers have
          -- a smaller closed far mesh available even in mixed records.
          if detail or (low and g.islandFar and landscape and Landscape.live(landscape,rec)) then
            local model=g.medium or (g.pass==1 and detail.near or detail.far)
            -- Closed outward winding. A player leaning through a nearby
            -- bough still needs the inside, so leave both faces for that pass.
            if not previousCull and not inside then
              previousCull=love.graphics.getMeshCullMode()
              love.graphics.setMeshCullMode("back")
            end
            drawInstances(model.mesh,g,model.texture,shader,state,self.boundInstances)
            counters.tris=counters.tris+model.tris*g.count
            counters.calls=counters.calls+1
            if landscape and not landscape.logged then
              landscape.logged=true
              print('[FRLG_VOXEL] medium '..landscape.family..' active '..rec.key..' '..#groups..' batches')
            elseif not landscape and not detail.logged then
              detail.logged=true
              print("[FRLG_VOXEL] forest medium active "..detail.near.tris.."/"..detail.far.tris.." tris, duplicate roots "..(rec.forestRepeatCount or 0))
            end
          else
          counters.tris=counters.tris+g.template.tris*g.count
          for _,layer in ipairs(M.LAYERS) do
            local mesh=g.template.layers[layer]
            local texture
            if layer=="under" then texture=rec.liveTex else texture=rec.liveOverTex end
            if mesh and texture then drawInstances(mesh,g,texture,shader,state,self.boundInstances);counters.calls=counters.calls+1 end
          end
          end
        end
      end
      if previousCull then love.graphics.setMeshCullMode(previousCull) end
    end
  end
  lod[1],lod[4]=0,0;S.send(shader,"u_treeLod",lod)
  if resting then Deform.disable(shader) end
end

function R:releaseRecord(rec)
  local detail=self.forestDetail
  if detail and detail.ready then
    for _,b in ipairs({detail.near,detail.far}) do
      for _,g in ipairs(rec.frVoxelTreeGroups or {}) do
        if self.boundInstances[b.mesh]==g.instances then
          b.mesh:detachAttribute("VertexGrassOffset")
          if g.crownFit then b.mesh:detachAttribute("VertexCrownFit") end
          self.boundInstances[b.mesh]=nil
        end
      end
    end
  end
  for _,g in ipairs(rec.frVoxelTreeGroups or {}) do
    if g.instances then
      local m=g.medium and g.medium.mesh
      if m and self.boundInstances[m]==g.instances then
        m:detachAttribute("VertexGrassOffset")
        if g.crownFit then m:detachAttribute("VertexCrownFit") end
        self.boundInstances[m]=nil
      end
      for _,mesh in pairs(g.template.layers) do
        if self.boundInstances[mesh] == g.instances then
          mesh:detachAttribute("VertexGrassOffset")
          if g.crownFit then mesh:detachAttribute("VertexCrownFit") end
          self.boundInstances[mesh] = nil
        end
      end
      g.instances:release()
      g.instances=nil
    end
  end
  if rec.frVoxelTreeGroups and rec.frVoxelTreeGroups.landscape then
    Landscape.drop(self,rec.frVoxelTreeGroups.landscape)
  end
  rec.frVoxelTrees,rec.frVoxelTreeGroups,rec.frVoxelOwner=nil,nil,nil
  rec.forestedTexels,rec.forestInputCount,rec.forestRepeatCount=nil,nil,nil
  rec.forestEpoch,rec.forestReasons=nil,nil
  self.records[rec]=nil
end

function R:release()
  local records={}
  for rec in pairs(self.records) do records[#records+1]=rec end
  for _,rec in ipairs(records) do self:releaseRecord(rec) end
  Landscape.release(self)
  if self.forestDetail then V.require("render/FrlgForestDetail").release(self) end
  for id,template in pairs(self.templates) do
    for _,mesh in pairs(template.layers) do mesh:release() end
  end
  self.templates={}
end

return M
