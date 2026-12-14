-- Opt-in native Viridian Forest A/B. Keep the complete membership for every fallback.
local V=...
local S=V.require("render/Shaders")
local F={enabled=false,epoch=0}
function F.setEnabled(on)
  on=on==true
  if F.enabled~=on then
    F.enabled=on
    F.epoch=F.epoch+1
    print("[FRLG_VOXEL] forest copy trial "..(on and "on" or "off"))
  end
end
local map="FR_VIRIDIAN_FOREST"
local pair="general__rom_082d4dc4"
local packageRoot="quest-runtime/kanto-q85/mods/"
local audited={
  FRLG_VOXEL=true, FRLG_CATCH=true, FRLG_RTC_BRIDGE=true, RealTimeClockTest=true,
  VR_INTERACTIONS_BACKPACK_LAB=true, kanto_gear=true, wilds_of_hoenn=true,
  the_world_weather_quest_lite_private=true, ["gen3-hd-sprites"]=true,
  gen3_immersive_intro=true, firered_vr_title="FireRed-VR-Title"
}

-- The stamp stores a single native texel per triangle. Record the actual
-- sample coordinates from the same source as the uploaded mesh, including cache restores.
function F.samples(pairId, key, stamp)
  if pairId~=pair or (key~="viridian forest tree@1@0.0625" and key~="viridian forest tree@4@0.0625") then return end
  local result={}
  for _,layer in ipairs({"under","over"}) do
    local seen,coords={},{}
    local rows=stamp[layer]
    for i=1,#rows,3 do
      local a,b,c=rows[i],rows[i+1],rows[i+2]
      if a[4]~=b[4] or a[4]~=c[4] or a[5]~=b[5] or a[5]~=c[5] then return end
      local u,v=a[4]*256,a[5]*112
      local x,y=math.floor(u),math.floor(v)
      -- Native UV padding and cache quantization move the sample slightly
      -- off center. Require a quarter-texel guard to every nearest-filter boundary.
      if x<0 or x>=256 or y<0 or y>=112 or math.abs(u-x-.5)>.25 or math.abs(v-y-.5)>.25 then return end
      local at=y*256+x
      if not seen[at] then seen[at]=true;coords[#coords+1]=at end
    end
    result[layer]=coords
  end
  return result
end

-- Keep the last occurrence to retain the ordering of equal-depth intersections.
function F.prepare(rec,bucket)
  if rec.pair~=pair then return end
  rec.forestInputCount=(rec.forestInputCount or 0)+#bucket.offsets
  if #bucket.offsets<2 then return end
  local near,far=bucket.near.forestSamples,bucket.far.forestSamples
  if not near or not far then return end
  local last,keys={},{}
  local repeated=false
  for i,position in ipairs(bucket.offsets) do
    local id=love.data.pack("string","<ddd",position[1],position[2],position[3])
    if last[id] then repeated=true end
    last[id],keys[i]=i,id
  end
  if not repeated then return end
  local compact={}
  for i,id in ipairs(keys) do
    if last[id]==i then compact[#compact+1]=bucket.offsets[i] end
  end
  bucket.forestCompact=compact
  rec.forestRepeatCount=(rec.forestRepeatCount or 0)+#bucket.offsets-#compact
  if not rec.forestedTexels then rec.forestedTexels={under={},over={}} end
  for _,layer in ipairs({"under","over"}) do
    local texels=rec.forestedTexels[layer]
    for _,at in ipairs(near[layer]) do texels[at]=true end
    for _,at in ipairs(far[layer]) do texels[at]=true end
  end
end

local function auditedLoader(scene)
  local game=scene.source and scene.source.game
  local mods=game and game.mods and game.mods.mods
  if type(mods)~="table" or not mods.FRLG_VOXEL then return false end
  for id,entry in pairs(mods) do
    local directory=audited[id]
    if not directory or entry.path~=packageRoot..(directory==true and id or directory) then return false end
  end
  return true
end
local function opaqueSamples(image,data,texels)
  if not (image and data) then return false end
  local w,h=image:getDimensions()
  local min,mag=image:getFilter()
  if w~=256 or h~=112 or min~="nearest" or mag~="nearest" or image:getMipmapCount()~=1 then return false end
  for at in pairs(texels) do
    local _,_,_,alpha=data:getPixel(at%256,math.floor(at/256))
    if alpha~=1 then return false end
  end
  return true
end

local native
local function admission(scene,rec,shader)
  if S.override or not S.FR_TREE_CUTOUT or shader~=S.get("FR_TREE_CUTOUT") then return false,"shader" end
  if not auditedLoader(scene) then return false,"mod-roster" end
  local g=love.graphics
  local _,_,_,alpha=g.getColor()
  local blend=g.getBlendMode()
  local compare,write=g.getDepthMode()
  if alpha~=1 or blend~="alpha" or compare~="lequal" or not write then return false,"draw-state" end
  if native==nil then
    local ok,mod=pcall(require,"src.core.game3.tileset_native")
    native=ok and mod or false
  end
  if not native or not native.forestTreeSources then return false,"missing-native-loader" end
  local under,over=native.forestTreeSources(rec.liveTex,rec.liveOverTex)
  if not under or not over then return false,"replaced-material" end
  if not opaqueSamples(rec.liveTex,under,rec.forestedTexels.under)
      or not opaqueSamples(rec.liveOverTex,over,rec.forestedTexels.over) then return false,"atlas-alpha-or-filter" end
  return true,"compact"
end
function F.admit(scene,rec,shader)
  local ok,reason=admission(scene,rec,shader)
  if rec.forestEpoch~=F.epoch then rec.forestEpoch=F.epoch;rec.forestReasons={} end
  if not rec.forestReasons[reason] then
    rec.forestReasons[reason]=true
    local n=rec.forestInputCount
    local log=scene.log or print
    log("[FRLG_VOXEL] forest copy trial map="..rec.key.." material="..reason
        .." input="..n.." eligible="..(ok and n-rec.forestRepeatCount or n))
  end
  return ok
end
return F
