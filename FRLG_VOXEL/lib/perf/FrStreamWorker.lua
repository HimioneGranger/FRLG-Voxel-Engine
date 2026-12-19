-- Isolated requests in a short-lived worker. Only pinned modules from the shipped game are executable.
if jit and jit.arch=="arm64" then jit.off() end
require("love.data");require("love.timer");require("love.image");require("love.filesystem");require("love.thread");require("love.math")
local inbox,out,cancel,available=...
local compiled,emptyEnv,pending={},{},nil
local clock=love.timer.getTime
local function checkpoint()
  if cancel:getCount()>0 then error("stream retired",0) end
end
local function take()
  local t=clock()
  repeat
    checkpoint()
    local r=inbox:demand(.1)
    if r then return r end
  until clock()-t>12
  error("stream snapshot incomplete")
end
local function run()
  assert(not love.graphics)
  local pins={
    ['mesh/FrlgBerryTreeFaces']='fd2368ceaca668266f29ed859961091a22caed0f859f18e791a8c0fb6ff7ee8d',
    ['mesh/FrlgGeneralTreeFaces']='a4b59b22242c1eef402019bb1485955e618b80b0e491568cf6c4be2db11e174c',
    ['mesh/FrlgTreeFaces']='b8c651746b0451acbab6ec98dc8eb22959227d7b7731fd0056b407646055df01',
    ['data/SignLabels']='c7ce28d14cd8abd4c665b9be25aae781d233eeba1a16f71b11a09b55c94ceb01',
    ['data/SignMetadata']='afefee18c96672ad9f4ecd338f543bfb8a5360862f70b08f4e6485d2c0aed2a8',
    ['data/SignProfiles']='5e5c044299b6df4318ced1f7c0cff5a2485a12b86ec9bc1060e82970538e2218',
    ['data/WorldSource']='9c1164a1b453bc0f0aff4a1515262e8bb744e5278d2dbc48900b49830e8fc0aa',
    ['grass/NativeGround']='11a298f37a7ab3a5f7132aac91971bcfcd74393fd6e67a90e80a63f88e176dbf',
    ['mesh/CeladonBuildingProfiles']='91b498ecdfc0ebd87ad50a7f4adfb5015fc5e4ace84f7143a4f782311a577b2f',
    ['mesh/CinnabarProfiles']='ea2ab5b62e59601076f638b736fd0e9849179204e7a5f3b2e0746c7872d57787',
    ['mesh/Constants']='d359f6d70a3afbddd2bb8de45dc414e9fa446d008010c10f15b86e1b726d8991',
    ['mesh/FrlgBuildingAnimationAdmission']='0b0cc143807f32e5c440c0b402d17d249a947730abf853fff1e3ace2084ddb5c',
    ['mesh/FrlgBuildingProfiles']='51d8b5cc0ea914c601f28216942d238bb4cdb36a3b96cb1ceddaa01890c4a92c',
    ['mesh/FrlgCompiledShrub']='6bef941c42ba73fbb86ede0606d97079fd62507da294e67907b0382a1f2653fd',
    ['mesh/FrlgCompiledShrubData']='33a1406397c8f053ff7d53ea81e5b546dbf2f7677a21e289da4808516694b74c',
    ['mesh/FrlgCompiledTree']='fd2b24429cb7d5dd4b2b766df2e5bbe627fee1ea01f4e957474932821d849ef6',
    ['mesh/FrlgConnectedHouseNative']='4307c1eca9896a75ce6e9905d0d3a753eda44726a72da8f896b655baa34af2c9',
    ['mesh/FrlgElevationProfiles']='730c5b34e30abb3fae1a03d5643436f611c6ee472cde0ee4cf2ce5b0b8e62076',
    ['mesh/FrlgFlora']='9fba8aa10fa9dc47600f9152317c5934063d1607393f275781ac35842e49580e',
    ['mesh/FrlgFoliageCompiler']='b396092542a715ed2d8a4f28e86469a78cb7b0a18af997872c82140b77cbf374',
    ['mesh/FrlgGeneralFoliage']='be8a25d36f30bed82b9e1dfa6898816bb278096fd22538791cbf19f378222176',
    ['mesh/interiors/IndigoStatues']='80079ed024f833fdfea3527caa0d96756c7d00164f3beb791602cc3127f2c17a',
    ['mesh/FrlgMesher']='ee4269512bc54c5ffe0320493d9eb8bae28555858113c2410f669ac22050f101',
    ['mesh/FrlgNativeFoliage']='0193230b456fd4184c78bb13da351e8bf4fd37c2c536223c31559cb492abeaa0',
    ['mesh/FrlgTowerNative']='9b56f2a2d18bc21dbcd46ed8bfce12d5708dcf4a03340679687f9c4b3314193e',
    ['mesh/FrlgTreeModels']='452486053abe445082083d88ed150eeb1e3771868381ce39ba43f096b9f9fda5',
    ['mesh/FrlgVoxelTree']='c7bad6f24158eada9cd605e554c401989dcabfe096b1647a5705fc772686bb0c',
    ['mesh/LaboratoryProfiles']='883d1b1faf185178c17f16a1a50939156bb09a7803a998bfb4e6adc49d5a5532',
    ['mesh/MB']='3bebf2b93d85371b2d492022859b2b0ae71c876b1786d3550de0f8b82770c114',
    ['mesh/MuseumProfiles']='5ca79648055b7d7d42bbd3249b1f336e466e00ab1cf1cc901df105b26002270f',
    ['mesh/NativeGrayGate']='118a8938e808fb9dc719aa2b87971ac8433628abaf5ac4b5ec05488bde5e0989',
    ['mesh/NetworkCenterProfiles']='0bf77175ef650cda0bebf4958b47b16b1c38d4233f22b55c7d1ad763951fb053',
    ['mesh/PewterHouseProfiles']='098a8b14775615f8fa94861b671b17b3728bc227a30c5e5f64abe2a0b5fbda5d',
    ['mesh/Route12Profiles']='b33e84abe61911c957c925e730f66f057a7b33006221481295e2531c2ca0f220',
    ['mesh/SafariNorthProfiles']='a4084033c65cb0acc394429e34e65013b07e629f723b5dc71ebaf62f27835a55',
    ['mesh/SaffronYellowProfiles']='d2db090bd3673d4ef0d5d44095730ea0507c1eecabe124d874b93c4bf8cafacd',
    ['mesh/SeviiPurpleProfiles']='45bbf11acd69b2ca4d1bb41415a2dd0bfa86b2b9aa53617bfafb0a81c1d4454e',
    ['mesh/SilphProfiles']='64c20575032667c077218f0cbc5748ea1dc92687dfb2daae63d363dbd409782e',
    ['mesh/SpecialBuildingProfiles']='b4a945b0a540acd756951571b1753ed2c220f3807ce47819e352b018d9e1b232',
    ['mesh/TanobyProfiles']='120f2a109162f2153e077ebdff7a8dfcfebbb9335fc655378d65c39aba7ddd34',
    ['mesh/ThreeIslandProfiles']='a10f3ff2297476a826a57ac7516bbe29599b9a3ff534dbf6dbe9763dcb003948',
    ['mesh/UnresolvedSpecialProfiles']='a2fdffa3465a1abcbd3489339bac55bbc067e8ad3ba6613801a3ab35025d160d',
    ['mesh/VermilionHouseProfiles']='300598fe8aba47f0bdb76960fa51dd5dc4f582ddbfb2fa36a29c8f0fa4034ce2',
    ['perf/FrPrepareCpuSnapshot']='f5bbd13d5f1a235fcf6bd159cf1fef0b6afa0078404c762242cf72c13b93a87e',
    ['perf/FrStreamGeometry']='31a409d8469597478fa09228e5a335f6e06e3e620d6b44bf76c4c6f57247de7a',
    ['perf/Speed58']='b2722cb5bee512c523d4f73f80c8af868b047a8ca66a66e1590f3e11162226da',
    ['render/FrPaneMetadata']='285a6ec832d1a655d6d3d7a61ac66ff307e4e5d61a8ff48fbf57cb1d444e1550',
    ['render/Light']='8407bb9c61a903f2ba5fc6abae7b758b1866a909e48074180f540f8c603c42fa',
  }
  local loaded,V={},{}
  local env={assert=assert,error=error,ipairs=ipairs,next=next,pairs=pairs,pcall=pcall,
    select=select,setmetatable=setmetatable,getmetatable=getmetatable,xpcall=xpcall,
    rawget=rawget,rawset=rawset,rawequal=rawequal,unpack=unpack,tonumber=tonumber,tostring=tostring,
    type=type,math=math,table=table,string=string,bit=bit,print=print,coroutine=coroutine,
    love={data=love.data,image=love.image,timer=love.timer,math=love.math}}
  env._G=env
  local function chunk(name)
    local pin=assert(pins[name],"unknown worker dependency "..name)
    checkpoint()
    -- Only reuse the verified chunk, never its module or environment.
    local fn=compiled[name]
    if not fn then
      local file='mods/FRLG_VOXEL/lib/'..name..'.lua'
      local bytes=love.filesystem.read('quest-runtime/kanto-q85/'..file) or love.filesystem.read(file)
      assert(bytes and bytes:byte(1)~=27 and love.data.encode('string','hex',love.data.hash('sha256',bytes))==pin,'producer changed '..name)
      fn=assert(loadstring(bytes,'@3342/'..name))
      compiled[name]=fn
    end
    return fn
  end
  function V.require(name)
    if loaded[name] then return loaded[name] end
    local fn=chunk(name)
    setfenv(fn,env)
    local m=assert(fn(V))
    loaded[name]=m
    return m
  end
  local h=pending or take()
  pending=nil
  if h.compileOnly then
    for name in pairs(pins) do chunk(name) end
    return
  end
  V.mod={options={get=function(_,k) if k=='contextual_horizons' then return h.horizons end end}}
  local Scene,Mip={},{}
  local t0=clock()
  local function wrapFlora(base,NativeGround)
 local W={};for k,v in pairs(base)do W[k]=v end
 function W.new(env)
  local c,e=base.new(env);if not c then return c,e end
  c.retroGrassCells={};c.groundKeys=c.groundKeys or base.KEY
  function c:nativeGroundUv(cell,mid)
   local ground=NativeGround.resolve(self,cell,mid);assert(ground.uv,ground.reason)
   self.stats.nativeGroundDonors=self.stats.nativeGroundDonors or {}
   local key=ground.mid or ground.mode
   self.stats.nativeGroundDonors[key]=(self.stats.nativeGroundDonors[key]or 0)+1
   if ground.mode~='native-tile'then self.stats.nativeGroundFallbacks=(self.stats.nativeGroundFallbacks or 0)+1;self.stats.nativeGroundFallbackReason=ground.reason end
   return ground.uv
  end
  function c:grass(x,z,gy,uv,mid)
   self.retroGrassCells[#self.retroGrassCells+1]={x=x,z=z,y=gy,kind='tall'}
   self.stats.grassCells=self.stats.grassCells+1;return true,0
  end
  return c
 end
 return W
end

 local deps={MB=V.require('mesh/MB'),Constants=V.require('mesh/Constants'),
  BuildingProfiles=V.require('mesh/FrlgBuildingProfiles'),NativeFoliage=V.require('mesh/FrlgNativeFoliage'),
  NativeGrayGate=V.require('mesh/NativeGrayGate'),ConnectedHouseNative=V.require('mesh/FrlgConnectedHouseNative'),
  TowerNative=V.require('mesh/FrlgTowerNative'),require=V.require,log=function()end,
  yield=checkpoint,yieldSafe=checkpoint}

deps.Flora=wrapFlora(V.require('mesh/FrlgFlora'),V.require('grass/NativeGround'))
Mip.KEYS = {
  { 115 / 255, 206 / 255, 165 / 255 },
  { 66 / 255, 181 / 255, 140 / 255 },
  { 165 / 255, 230 / 255, 197 / 255 },
  { 189 / 255, 239 / 255, 214 / 255 },   -- path (Pallet flower-bed fence 644)
}


function Mip.isKey(r, g, b)
  for _, k in ipairs(Mip.KEYS) do
    local dr, dg, db = r - k[1], g - k[2], b - k[3]
    if dr * dr + dg * dg + db * db < 0.012 * 0.012 then return true end
  end
  return false
end


local rectCache = setmetatable({}, { __mode = "k" })
local function visibleRows(data, keyed, x0, y0, x1, y1)
  local store = rectCache[data]
  if not store then store = {}; rectCache[data] = store end
  local key = (keyed and "k" or "a") .. x0 .. "," .. y0 .. "," .. x1 .. "," .. y1
  local hit = store[key]
  if hit ~= nil then
    if hit == false then return false end
    return hit[1], hit[2]
  end
  local top, bottom
  for y = y0, y1 do
    for x = x0, x1 do
      local r, g, b, a = data:getPixel(x, y)
      if a and a >= 0.5 and not (keyed and Mip.isKey(r, g, b)) then
        if top == nil then top = y end
        bottom = y
        break
      end
    end
  end
  if top == nil then store[key] = false; return false end
  store[key] = { top, bottom }
  return top, bottom
end

function Scene.alphaFn(underData, overData)
  if not (underData or overData) then return nil end
  return function(name, a, b, c, vertical)
    local data = name == "cutoutOver" and overData or underData
    if not (data and data.getPixel and data.getDimensions) then return nil end
    local W, H = data:getDimensions()
    local u0, u1 = math.min(a[4], b[4], c[4]), math.max(a[4], b[4], c[4])
    local v0, v1 = math.min(a[5], b[5], c[5]), math.max(a[5], b[5], c[5])
    local x0 = math.max(0, math.min(W - 1, math.floor(u0 * W + 1e-3)))
    local x1 = math.max(x0, math.min(W - 1, math.ceil(u1 * W - 1e-3) - 1))
    local y0 = math.max(0, math.min(H - 1, math.floor(v0 * H + 1e-3)))
    local y1 = math.max(y0, math.min(H - 1, math.ceil(v1 * H - 1e-3) - 1))
    local top, bottom = visibleRows(data, name == "cutoutKeyed", x0, y0, x1, y1)
    if top == false then return false end
    if not vertical then return nil end
    -- world heights of the visible rows' outer edges along the card (y is
    -- linear in v)
    local p, q, best = nil, nil, 0
    for _, pr in ipairs({ { a, b }, { a, c }, { b, c } }) do
      local d = math.abs(pr[1][5] - pr[2][5])
      if d > best then best, p, q = d, pr[1], pr[2] end
    end
    if not p or best < 1e-6 then return nil end
    local ylo, yhi = math.min(a[2], b[2], c[2]), math.max(a[2], b[2], c[2])
    local function yAt(v)
      local y = p[2] + (v - p[5]) * (q[2] - p[2]) / (q[5] - p[5])
      return math.max(ylo, math.min(yhi, y))
    end
    local y1v, y2v = yAt(top / H), yAt((bottom + 1) / H)
    return math.max(y1v, y2v), math.min(y1v, y2v)
  end
end


local EMIT_EPS_Z = 0.06
local WALL_ROW_UNIT = 1.0 -- must match lib/mesh/Constants.lua's WALL_ROW_UNIT
local FACE_N = { south = { 0, 0, 1 }, north = { 0, 0, -1 } }
local ZQ = 8 -- wall-plane buckets per unit (EMIT_EPS_Z * 2 * ZQ < 1)
-- windowFlagsFor's entries: shared, never mutated (chunked()'s addVertex
-- copies the value into the per-chunk VertexEmit list)
local FLAG_ON, FLAG_OFF = { 1.0 }, { 0.0 }

-- W3's window-glass definition (lib/mesh/FrlgMesher.lua pass 3a, the
-- "night-readiness" windows scan; W8_NOTES.md "W3 -> W8"): one of the three
-- FRLG pane blues within 24 per channel, or a bright blue-dominant texel.
-- Kept identical to W3's so the marked texels match windows[i].glass; if
-- W3 publishes glassColors this is not used.
local GLASS_KEYS = { { 99, 165, 222 }, { 115, 189, 247 }, { 156, 214, 255 } }
local function isGlassColour(v)
  local r, g, b = math.floor(v / 65536) % 256, math.floor(v / 256) % 256, v % 256
  for i = 1, #GLASS_KEYS do
    local k = GLASS_KEYS[i]
    if math.abs(r - k[1]) <= 24 and math.abs(g - k[2]) <= 24 and math.abs(b - k[3]) <= 24 then return true end
  end
  return b >= 170 and b - r >= 60 and g >= r
end

-- A published colour list (0xRRGGBB numbers or {r, g, b} 0..255) as a set;
-- nil when `list` is not a non-empty list (e.g. today's glass texel count).
local function publishedPalette(list)
  if type(list) ~= "table" or #list == 0 then return nil end
  local pal, n = {}, 0
  for _, c in ipairs(list) do
    local v
    if type(c) == "number" then v = c
    elseif type(c) == "table" and tonumber(c[1]) and tonumber(c[2]) and tonumber(c[3]) then
      v = math.floor(tonumber(c[1])) * 65536 + math.floor(tonumber(c[2])) * 256 + math.floor(tonumber(c[3]))
    end
    if v then pal[v] = true; n = n + 1 end
  end
  return n > 0 and pal or nil
end

-- Flattened window records of one geom (nil when there are none).
local function windowList(buildingInfo)
  if type(buildingInfo) ~= "table" then return nil end
  local wins, zkeys, native = {}, {}, {}
  for _, b in ipairs(buildingInfo) do
    for _, w in ipairs(type(b) == "table" and b.nativeWindowTriangles or {}) do
      local v = w.vertices
      local pal = publishedPalette(w.glassColors)
      if type(v) == "table" and v[1] and v[2] and v[3] and pal then
        native[v[1]] = native[v[1]] or {}
        table.insert(native[v[1]], {owner=b,vertices=v, palette=pal, layer=w.layer == "over" and "over" or "under", src=w})
      end
    end
    local bw = type(b) == "table" and b.windows
    local groundY = type(b) == "table" and tonumber(b.groundY) or nil
    if type(bw) == "table" and groundY then
      for _, w in ipairs(bw) do
        if type(w) == "table" then
          local x, band, wz = tonumber(w.x), tonumber(w.band), tonumber(w.wz)
          local face = FACE_N[w.face or "south"]
          if x and band and wz and face then
            local y0 = groundY + (band - 1) * WALL_ROW_UNIT
            wins[#wins + 1] = {
              owner=b, x0 = x, x1 = x + 1, y0 = y0, y1 = y0 + WALL_ROW_UNIT, wz = wz, face = face,
              gx0 = tonumber(w.wx0), gx1 = tonumber(w.wx1), gy0 = tonumber(w.wy0), gy1 = tonumber(w.wy1),
              palette = publishedPalette(w.glassColors) or publishedPalette(w.glass),
              layer = w.layer == "over" and "over" or "under", src = w,
            }
            zkeys[math.floor(wz * ZQ)] = true
          end
        end
      end
    end
  end
  if #wins == 0 and not next(native) then return nil end
  wins.native = native
  wins.zkeys = zkeys -- wall planes present (a cheap per-triangle pre-test)
  return wins
end
Scene._windowList = windowList

-- verts: a triangle list (Shaders.FORMAT tuples {x,y,z,u,v,nx,ny,nz}).
-- hits (optional table): receives { win = <windowList record>, tri = i }
-- per flagged triangle (i = its first entry). wins (optional): a prebuilt
-- windowList(buildingInfo), so one build computes it once.
-- every (optional, Lab 55 buildSlice): call yieldPoint() every `every`
-- triangles; nil = no checkpoints (Lab 52).
local function windowFlagsFor(verts, buildingInfo, hits, wins, every)
  if type(verts) ~= "table" or #verts < 3 then return nil end
  wins = wins or windowList(buildingInfo)
  if not wins then return nil end
  local zkeys = wins.zkeys
  local out, any = {}, false
  local n3 = #verts - #verts % 3
  local left = every
  for i = 1, n3, 3 do
    if left then
      left = left - 1
      if left <= 0 then left = every; yieldPoint() end
    end
    local a, b, c = verts[i], verts[i + 1], verts[i + 2]
    local cz = (a[3] + b[3] + c[3]) / 3
    local hit = FLAG_OFF
    local native
    local records = wins.native and wins.native[a]
    if records then
      for _, record in ipairs(records) do
        if record.vertices[2] == b and record.vertices[3] == c then native = record; break end
      end
    end
    if native then
      hit = FLAG_ON; any = true
      if hits then hits[#hits + 1] = {win=native, tri=i} end
    end
    if hit == FLAG_OFF and (not zkeys or zkeys[math.floor((cz - EMIT_EPS_Z) * ZQ)] or zkeys[math.floor((cz + EMIT_EPS_Z) * ZQ)]) then
      local cx = (a[1] + b[1] + c[1]) / 3
      local cy = (a[2] + b[2] + c[2]) / 3
      local nx = (a[6] or 0) + (b[6] or 0) + (c[6] or 0)
      local ny = (a[7] or 0) + (b[7] or 0) + (c[7] or 0)
      local nz = (a[8] or 0) + (b[8] or 0) + (c[8] or 0)
      local nl = math.sqrt(nx * nx + ny * ny + nz * nz)
      for k = 1, #wins do
        local w = wins[k]
        if math.abs(cz - w.wz) <= EMIT_EPS_Z and cx >= w.x0 and cx <= w.x1 and cy >= w.y0 and cy <= w.y1 then
          local f = w.face
          -- a zero summed normal ("unlit" geometry) is not a wall; skip it too
          if nl > 1e-4 and nx * f[1] + ny * f[2] + nz * f[3] >= 0.5 * nl then
            hit = FLAG_ON
            any = true
            if hits then hits[#hits + 1] = { win = w, tri = i } end
            break
          end
        end
      end
    end
    out[i], out[i + 1], out[i + 2] = hit, hit, hit
  end
  for i = n3 + 1, #verts do out[i] = FLAG_OFF end -- a stray partial triangle never glows
  if not any then return nil end
  return out
end

local function addVertex(bk, v, ao, emit)
  local l = bk.list
  l[#l + 1] = v
  if bk.ao then bk.ao[#bk.ao + 1] = { tonumber(ao) or 1 } end
  if bk.emit then
    -- windowFlagsFor's entries are one-item tables ({ 1.0 }), not plain
    -- numbers like geom.ao's; tonumber() of a table is nil, which zeroed
    -- every uploaded VertexEmit value (no window glowed anywhere). Unwrap.
    if type(emit) == "table" then emit = emit[1] end
    bk.emit[#bk.emit + 1] = { tonumber(emit) or 0 }
  end
  local x, y, z = v[1], v[2], v[3]
  if x < bk.x0 then bk.x0 = x end
  if x > bk.x1 then bk.x1 = x end
  if y < bk.y0 then bk.y0 = y end
  if y > bk.y1 then bk.y1 = y end
  if z < bk.z0 then bk.z0 = z end
  if z > bk.z1 then bk.z1 = z end
  if v.frTree then
    local ax,az=v.frTree[1],v.frTree[2]
    local radius=math.sqrt((x-ax)^2+(z-az)^2)
    bk.x0=math.min(bk.x0,ax-radius);bk.x1=math.max(bk.x1,ax+radius)
    bk.z0=math.min(bk.z0,az-radius);bk.z1=math.max(bk.z1,az+radius)
  end
end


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


-- Selected seamless neighbors. Viridian's additional sample contract is excluded.
local function compactTrees(g,h)
  local trees=g.frVoxelTrees
  local t={}
  assert(trees.pair==h.pair and trees.pair~='general__rom_082d4dc4')
  for key,stamp in pairs(trees.stamps)do
    local name=trees.pair..':'..key
    if h.resident[name] then
      t[name]={existing=true}
    else
      local m={tris=stamp.tris,radius=stamp.radius,height=stamp.height,layers={}}
      for _,layer in ipairs{'under','over'}do
        if #stamp[layer]>0 then
          local rows=templateRows(stamp[layer])
          local vs,idx={},{}
          assert(#rows.vertices<65536)
          for i,v in ipairs(rows.vertices)do vs[i]=love.data.pack('string','<fffffffff',unpack(v))end
          for i,n in ipairs(rows.indices)do idx[i]=love.data.pack('string','<I2',n-1)end
          m.layers[layer]={verts=love.data.newByteData(table.concat(vs)),indices=love.data.newByteData(table.concat(idx))}
        end
      end
      t[name]=m
    end
  end
  trees.stamps={}
  return t
end



-- Reuse Scene's original bucket membership, bounds and emission classification.
-- After fixed-shadow rasterization, keep only window candidates on the CPU.
local function packOpaque(g)
  local vs=g.opaque
  assert(not g.ao and not g.roomShell and not g.compiledCaveImage)
  local hits,glass={},{}
  local flags=windowFlagsFor(vs,g.stats.buildingInfo,hits)
  local buckets,keys={},{}
  for i=1,#vs,3 do
    if i%1536==1 then checkpoint() end
    local a,b,c=vs[i],vs[i+1],vs[i+2]
    assert(not (a.frTree or b.frTree or c.frTree))
    local id=math.floor((a[3]+b[3]+c[3])/48)*4096+math.floor((a[1]+b[1]+c[1])/48)
    local bk=buckets[id]
    if not bk then
      bk={list={},emit=flags and {} or nil,x0=math.huge,y0=math.huge,z0=math.huge,x1=-math.huge,y1=-math.huge,z1=-math.huge}
      keys[#keys+1]=id;buckets[id]=bk
    end
    for k=i,i+2 do addVertex(bk,vs[k],nil,flags and flags[k]) end
  end
  table.sort(keys)
  local result={}
  for _,k in ipairs(keys)do
    local bk=buckets[k]
    local pieces,emits={},{}
    for j,v in ipairs(bk.list)do
      if j%512==0 then checkpoint() end
      pieces[j]=love.data.pack('string','<ffffffff',unpack(v,1,8))
      if bk.emit then emits[j]=love.data.pack('string','<f',bk.emit[j][1]) end
    end
    bk.tris=#bk.list/3
    bk.bytes=love.data.newByteData(table.concat(pieces))
    if bk.emit then bk.emission=love.data.newByteData(table.concat(emits)) end
    bk.list,bk.emit=nil,nil
    result[#result+1]=bk
  end
  -- Keep emit hits and reviewed pane sources in their original order.
  local panes,seen={},{}
  for _,b in ipairs(g.stats.buildingInfo or {})do
    for _,p in ipairs(b.nativeLightPanes or {})do
      if p.layer=='under' then panes[p.vertices[1]]=true end
    end
    b.nativeLightPanes=nil
  end
  for _,hit in ipairs(hits)do
    seen[hit.tri]=true
  end
  for i=1,#vs,3 do
    if i%1536==1 then checkpoint() end
    if seen[i] or panes[vs[i]] then
      for j=i,i+2 do glass[#glass+1]=vs[j]end
    end
  end
  g.opaque=glass
  return {buckets=result,n=#vs}
end


  local snapshot=V.require('perf/FrPrepareCpuSnapshot')
  local format=V.require('perf/FrStreamGeometry')
  local vt=V.require('mesh/FrlgVoxelTree')
  vt.enabled=true
  local cache={}
  for name in pairs(h.resident) do
    if name:sub(1,#h.pair+1)==h.pair..':' then cache[name:sub(#h.pair+2)]={resident=true} end
  end
  vt.stampCache[h.pair]=cache
  local mesh=V.require('mesh/FrlgMesher')
  local W=V.require('data/WorldSource')
  local ts=h.tiles
  local source=setmetatable({atlases={},yieldPoint=checkpoint,NativeTileset={
    ready=function(pair)return pair==h.pair end,get=function()return ts end}}, {__index=W})
  local atlas=assert(source:atlasFor(h.pair))
  local s=take()
  for i=1,h.cells,32 do
    for k,v in pairs(take()) do s.cellRows[k]=v end
  end
  assert(#s.cellRows==h.cells,'incomplete stream dictionary')
  for i=1,h.rows do for k,v in pairs(take()) do s.grid[k]=v end end
  for i=1,h.callbacks do local item=take();s.callbacks[item.name][item.y]=item.data end
  local input=snapshot.restore(s)
  input.atlas=atlas
  for k in pairs(s.connected)do input[k].atlas=atlas end
  assert(input.mapId==h.id and input.pair==h.pair)
  local a=clock()
  local g=assert(mesh.build(input,deps))
  assert(type(g.heightAt)=='function')
  local b=clock()
  local mask,top
  local hidden,capped=0,0
  if h.sun then
    local alpha=assert(Scene.alphaFn(ts.imageData,ts.overImageData))
    mask,top=V.require('render/Light').shadowMask(g,input.width,input.height,{
      direction=h.sun,rowsPerYield=4,yield=checkpoint,alpha=function(...)
        local r=alpha(...)
        if r==false then hidden=hidden+1 elseif r then capped=capped+1 end
        return r
      end})
    assert(mask,'no fixed shadow')
  end
  local c=clock()
  V.require('render/FrPaneMetadata').apply(g,input)
  local templates=g.frVoxelTrees and compactTrees(g,h) or {}
  local buffer=packOpaque(g)
  -- Channels transfer values, not the table aliases used for the native
  -- window test. Store an ordinal only for an exact three-vertex match.
  local refs={}
  for _,building in ipairs(g.stats.buildingInfo or {}) do
    for _,win in ipairs(building.nativeWindowTriangles or {}) do
      local v=win.vertices
      if v and v[1] then
        local rows=refs[v[1]] or {}
        refs[v[1]]=rows
        rows[#rows+1]=win
      end
    end
  end
  if next(refs) then
    for _,name in ipairs({'opaque','cutoutUnder','cutoutOver'}) do
      local list=g[name] or {}
      for i=1,#list,3 do
        if i%1536==1 then checkpoint() end
        local rows=refs[list[i]]
        if rows then
          for _,win in ipairs(rows) do
            if win.vertices[2]==list[i+1] and win.vertices[3]==list[i+2] then
              assert(not win.streamLayer, 'ambiguous native window')
              win.streamLayer,win.streamIndex=name,i
            end
          end
        end
      end
    end
  end
  local function send(item)
    local start=clock()
    while out:getCount()>=6 do
      checkpoint()
      assert(clock()-start<12,'delivery timeout')
      love.timer.sleep(.002)
    end
    out:push(item)
  end
  for _,k in ipairs{'opaque','cutoutUnder','cutoutOver','cutoutKeyed','southWalls','shadowOpaque'} do
    local v=g[k]
    if v then
      for i=1,math.max(1,#v),384 do
        local rows={}
        for j=i,math.min(i+383,#v)do rows[#rows+1]=v[j]end
        send({layer=k,rows=rows})
      end
      g[k]=nil
    end
  end
  -- Empty decorative blocks in Fuchsia have sentinel bounds. Only
  -- encode that exact tuple. All other fields still use strict validation.
  local emptyBlocks
  if h.id=='FR_FUCHSIA_CITY' then
    for i,r in ipairs(g.stats.blockInfo or {}) do
      if r.minX==math.huge and r.minY==math.huge and r.maxX==-math.huge and r.maxY==-math.huge then
        emptyBlocks=emptyBlocks or {};emptyBlocks[#emptyBlocks+1]=i
        r.minX,r.minY,r.maxX,r.maxY=nil,nil,nil,nil
      end
    end
  end
  local packet=format.capture(g,input.width,input.height)
  if packet.fields.stats.buildingInfo then
    for _,v in ipairs(packet.fields.stats.buildingInfo) do send({layer='_buildings',rows={v}}) end
    packet.fields.stats.buildingInfo={}
  end
  checkpoint()
  available:push(true)
  send({id=h.id,emptyBlocks=emptyBlocks,payload=packet,buffer=buffer,templates=templates,mask=mask,top=top,
    hidden=hidden,capped=capped,setup=(a-t0)*1000,mesh=(b-a)*1000,shadow=(c-b)*1000,pack=(clock()-c)*1000})
end
while cancel:getCount()==0 do
  local ok,err=xpcall(run,debug.traceback)
  if not ok then
    if cancel:getCount()==0 then out:push({error=tostring(err)}) end
    break
  end
  -- Release the old VM environment and mesh on this thread. An idle
  -- timeout cannot race the next map: only one side can pop the token.
  for _,fn in pairs(compiled) do setfenv(fn,emptyEnv) end
  collectgarbage('collect')
  local untilIdle=clock()+8
  while not pending and cancel:getCount()==0 do
    pending=inbox:demand(.1)
    if not pending and clock()>=untilIdle and available:pop() then return end
  end
end
