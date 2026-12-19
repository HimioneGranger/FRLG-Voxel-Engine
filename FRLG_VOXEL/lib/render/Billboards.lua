-- FRLG_VOXEL: overworld sprites as upright, camera-facing cards. Uses the
-- game's own OW sprite sheets and pose logic (OwSprites.getDraw / .pose,
-- src/core/game3/ow_sprites.lua), so palettes, walk frames, bows and custom
-- frames match the flat view. The facing frame is chosen RELATIVE to the
-- viewer: an NPC facing south shows its front to a viewer standing south of
-- it, its back to a viewer standing north, and a side frame from east/west.
--
-- Tour review (2026-09-28): R1 -- each sheet's art rows are measured once
-- (spr.imageData) so the feet stand on the ground instead of floating on the
-- frame's empty bottom rows; the first-person scale comes from that art
-- (Camera.CARD_SCALE.first). R5 -- in the 3/4 view (desktop and the Quest
-- diorama) every card faces one shared direction (env.cardDir: minus the
-- camera's forward, flattened) and facing frames come from it, so cards off
-- to the side no longer turn toward the eye point and twist.
local V = ...
local Mat4 = V.require("render/Mat4")
local Shaders = V.require("render/Shaders")
local Light = V.require("render/Light")
-- Lab 58 SPEED PATCHES (render/../perf/Speed58.lua): every item below is off unless the gate says VRITK is active,
-- which is exactly the Lab 57 path. `speedOn(name)` allocates nothing.
local okSpeed, Speed58 = pcall(V.require, "perf/Speed58")
local function speedOn(name)
  if not okSpeed or type(Speed58) ~= "table" then return false end
  return Speed58.on(name) == true
end
local mathsqrt = math.sqrt

local Billboards = {}
Billboards.__index = Billboards

local CELL = 16
local FACING_VEC = { up = { 0, -1 }, down = { 0, 1 }, left = { -1, 0 }, right = { 1, 0 } }

Billboards.MAX_BLOBS = 48

-- Blob vertices carry a colour so each blob can fade with the light it
-- stands in (review R5): alpha = 0.35 + 0.65 * lit.
Billboards.BLOB_FORMAT = {
  { "VertexPosition", "float", 3 },
  { "VertexTexCoord", "float", 2 },
  { "VertexNormal", "float", 3 },
  { "VertexColor", "byte", 4 },
}

function Billboards.new()
  local self = setmetatable({ meshes = {}, prepared = {}, count = 0, blobVerts = {}, blobCount = 0,
    cardShadow = {}, blobAlpha = {},
    -- Track C (Lab 54): per-card colour and premultiplied alpha, parallel
    -- arrays indexed like meshes (no table per card). Engine sprites and
    -- records without a colour stay white / straight alpha.
    cardR = {}, cardG = {}, cardB = {}, cardA = {}, cardPremul = {},
    -- Lab 58 (#1): per-card bounding sphere (centre + radius, root cells) for the per-eye frustum test
    cardCX = {}, cardCY = {}, cardCZ = {}, cardRad = {}, vis = {},
    -- Lab 58 (#2): per-actor-slot sample memo (x, z, generation, ground, shadow sample)
    mGen = {}, mX = {}, mZ = {}, mH = {}, mRec = {}, mXf = {}, mS = {}, mLo = {}, memoGen = 1,
    -- Lab 58 (#7): reused vertex rows / blob quads / card shadow records
    blobQuads = {}, shadowRecs = {},
    -- Approach loading (A2): scale-in state by card key (first-seen clock, last-seen clock)
    fadeT = {}, fadeSeen = {} }, Billboards)
  Billboards.current = self -- W5 (owmons): the live renderer's cards, for vrHost.actors.targets
  return self
end

-- Soft blob under a character, stretched and nudged away from the sun
-- (down-right on the original screen), lying on the ground.
local function addBlob(self, x, z, ground, k, alpha, outdoor, reuse)
  if self.blobCount >= Billboards.MAX_BLOBS then return end
  alpha = alpha or 1
  k = math.max(0.6, k or 1)
  local sx, sz = -Light.TO_SUN_XZ[1], -Light.TO_SUN_XZ[2]   -- shadow direction
  local directional = Light.solarWeight or 0
  if outdoor == false then sx,sz,directional=.8,.6,1 end -- unchanged indoor contact shape
  local cx, cz = x + sx * 0.12 * k * directional, z + sz * 0.12 * k * directional
  if sx*sx+sz*sz < .0001 or directional <= 0 then sx,sz=1,0 end
  local ax, az = sx * (.30 + .12 * directional) * k, sz * (.30 + .12 * directional) * k
  local bx, bz = -sz * 0.30 * k, sx * 0.30 * k            -- short axis
  local y = ground + 0.03
  local v = self.blobVerts
  local n = self.blobCount * 4
  local p00, p10, p11, p01
  if reuse then
    -- Lab 58 (#7): one flat row per blob corner, created once per blob slot and filled in place. Only the position
    -- and the alpha change from frame to frame; uv, normal and the white vertex colour are constants of the corner.
    local quads = self.blobQuads
    local q = quads[self.blobCount + 1]
    if not q then
      q = { { 0, 0, 0, 0, 0, 0, 1, 0, 1, 1, 1, 1 }, { 0, 0, 0, 1, 0, 0, 1, 0, 1, 1, 1, 1 },
        { 0, 0, 0, 1, 1, 0, 1, 0, 1, 1, 1, 1 }, { 0, 0, 0, 0, 1, 0, 1, 0, 1, 1, 1, 1 } }
      quads[self.blobCount + 1] = q
    end
    p00, p10, p11, p01 = q[1], q[2], q[3], q[4]
    if q.cx ~= cx or q.cz ~= cz or q.ax ~= ax or q.az ~= az or q.bx ~= bx or q.bz ~= bz
        or p00[2] ~= y or p00[12] ~= alpha then
      local slot = self.blobCount + 1
      self.firstDirtyBlob = math.min(self.firstDirtyBlob or slot, slot)
      self.lastDirtyBlob = math.max(self.lastDirtyBlob or slot, slot)
      q.cx, q.cz, q.ax, q.az, q.bx, q.bz = cx, cz, ax, az, bx, bz
      p00[1], p00[2], p00[3], p00[12] = cx - ax - bx, y, cz - az - bz, alpha
      p10[1], p10[2], p10[3], p10[12] = cx + ax - bx, y, cz + az - bz, alpha
      p11[1], p11[2], p11[3], p11[12] = cx + ax + bx, y, cz + az + bz, alpha
      p01[1], p01[2], p01[3], p01[12] = cx - ax + bx, y, cz - az + bz, alpha
    end
  else
    p00 = { cx - ax - bx, y, cz - az - bz, 0, 0, 0, 1, 0, 1, 1, 1, alpha }
    p10 = { cx + ax - bx, y, cz + az - bz, 1, 0, 0, 1, 0, 1, 1, 1, alpha }
    p11 = { cx + ax + bx, y, cz + az + bz, 1, 1, 0, 1, 0, 1, 1, 1, alpha }
    p01 = { cx - ax + bx, y, cz - az + bz, 0, 1, 0, 1, 0, 1, 1, 1, alpha }
  end
  self.blobAlpha[self.blobCount + 1] = alpha
  v[n + 1], v[n + 2], v[n + 3], v[n + 4] = p00, p10, p11, p01
  self.blobCount = self.blobCount + 1
end

-- worker "atmos" (GW-P1, coordinated with W5): env.shadowFade mirrors the
-- shader's u_shadowFade (render/AtmosState.lua's sunShare); nil/absent
-- (indoors, or before GW-P1 wiring) behaves exactly as before this edit.
local function blobAlpha(lit, env)
  local fade = env and env.shadowFade
  if fade == nil then return 0.35 + 0.65 * lit end
  local litFaded = lit + (1 - fade) * (1 - lit)
  return math.max(0.4, 0.35 + 0.65 * litFaded)
end

-- Art rows of a sprite sheet, measured once per sheet from its ImageData:
-- top = first opaque row of frame 0 (the standing frame), bottom = the
-- lowest opaque row over every frame (so no walk frame sinks). Pixels in
-- frame rows; nil when the sheet has no CPU-side pixels.
local artCache = setmetatable({}, { __mode = "k" })
function Billboards.artRows(spr)
  if not spr then return nil end
  local key = spr.imageData or spr
  local hit = artCache[key]
  if hit ~= nil then return hit and hit.top, hit and hit.bottom end
  local data = spr.imageData
  local w, h, n = spr.width, spr.height, spr.frameCount or 1
  if not (data and data.getPixel and w and h) then artCache[key] = false; return nil end
  local okD, dw, dh = pcall(data.getDimensions, data)
  if not okD then artCache[key] = false; return nil end
  n = math.max(1, math.min(n, math.floor(dh / h)))
  w = math.min(w, dw)
  local top, bottom
  for f = 0, n - 1 do
    for y = 0, h - 1 do
      local row = f * h + y
      for x = 0, w - 1 do
        local _, _, _, a = data:getPixel(x, row)
        if a and a > 0.5 then
          if f == 0 and (top == nil or y < top) then top = y end
          if bottom == nil or y > bottom then bottom = y end
          break
        end
      end
    end
  end
  if top == nil or bottom == nil then artCache[key] = false; return nil end
  artCache[key] = { top = top, bottom = bottom }
  return top, bottom
end

-- Approach loading (Lab 58 A3): the same scan as artRows, but resumable and callable ahead of time, so a warm job
-- (VRITK_FRLG_HOST ApproachLoader) can measure a sheet's art rows a few rows per frame instead of the frame that first
-- draws its card. It writes the SAME artCache entry artRows would, so artRows stays a pure cache hit afterwards;
-- artRows itself is untouched. Never loads a sheet.
local artScan = setmetatable({}, { __mode = "k" })

-- true when the sheet's art rows are cached (artRows would not scan)
function Billboards.artRowsCached(spr)
  if not spr then return false end
  return artCache[spr.imageData or spr] ~= nil
end

-- Runs at most `budgetRows` pixel rows of the scan (nil = all). true when the rows are cached, false when more work
-- remains (call again). A sheet without CPU pixels is cached as "no art rows" exactly as artRows does.
function Billboards.warmArtRows(spr, budgetRows)
  if not spr then return true end
  local key = spr.imageData or spr
  if artCache[key] ~= nil then return true end
  local data = spr.imageData
  local st = artScan[key]
  if not st then
    local w, h, n = spr.width, spr.height, spr.frameCount or 1
    if not (data and data.getPixel and w and h) then artCache[key] = false; return true end
    local okD, dw, dh = pcall(data.getDimensions, data)
    if not okD then artCache[key] = false; return true end
    n = math.max(1, math.min(n, math.floor(dh / h)))
    st = { w = math.min(w, dw), h = h, n = n, f = 0, y = 0 }
    artScan[key] = st
  end
  local left = tonumber(budgetRows) or math.huge
  local sw, sh, sn = st.w, st.h, st.n
  while st.f < sn do
    local y = st.y
    local row = st.f * sh + y
    for x = 0, sw - 1 do
      local _, _, _, a = data:getPixel(x, row)
      if a and a > 0.5 then
        if st.f == 0 and (st.top == nil or y < st.top) then st.top = y end
        if st.bottom == nil or y > st.bottom then st.bottom = y end
        break
      end
    end
    y = y + 1
    if y >= sh then st.y = 0; st.f = st.f + 1 else st.y = y end
    left = left - 1
    if left <= 0 and st.f < sn then return false end
  end
  artScan[key] = nil
  if st.top == nil or st.bottom == nil then artCache[key] = false
  else artCache[key] = { top = st.top, bottom = st.bottom } end
  return true
end

-- The sheet getDraw(gid) would return, WITHOUT loading anything: the palette override's sprite, else the loaded one.
function Billboards.sheetFor(OwSprites, gid)
  gid = tonumber(gid)
  if gid == nil or not OwSprites then return nil end
  local ov = OwSprites._overrides
  ov = ov and ov[gid]
  if ov and ov.spr then return ov.spr end
  local loaded = OwSprites._loaded
  return loaded and loaded[gid] or nil
end

local OwSpritesSeam
local function owSpritesModule()
  if OwSpritesSeam then return OwSpritesSeam end
  local ok, m = pcall(require, "src.core.game3.ow_sprites")
  if ok and type(m) == "table" then OwSpritesSeam = m end
  return OwSpritesSeam
end

-- Seam for the host: is the card for graphics id `gid` free to draw (sheet resident AND art rows cached)?
function Billboards.cardWarm(gid)
  local spr = Billboards.sheetFor(owSpritesModule(), gid)
  return spr ~= nil and Billboards.artRowsCached(spr)
end

-- Seam for the host: advance the art-rows scan of a RESIDENT sheet. Returns done (true/false), or nil + reason when
-- the sheet is not loaded (nothing is loaded here).
function Billboards.warmGid(gid, budgetRows)
  local spr = Billboards.sheetFor(owSpritesModule(), gid)
  if not spr then return nil, "sheet not loaded" end
  return Billboards.warmArtRows(spr, budgetRows)
end

-- Which frame to show and from where the card is seen. (vx, vz) is the
-- viewer's position, or `dir` a fixed unit direction toward the viewer
-- (3/4 view).
local function relativeFacing(facing, ax, az, vx, vz, dir)
  local f = FACING_VEC[facing] or FACING_VEC.down
  local dx, dz
  if dir then dx, dz = dir[1], dir[2] else dx, dz = vx - ax, vz - az end
  local len = math.sqrt(dx * dx + dz * dz)
  if len < 1e-4 then return facing end
  dx, dz = dx / len, dz / len
  local dot = f[1] * dx + f[2] * dz
  if dot > 0.7071 then return "down" end   -- facing the viewer
  if dot < -0.7071 then return "up" end    -- facing away
  -- viewer's right-hand side (in the viewer's frame) decides left/right
  local side = f[1] * dz - f[2] * dx
  if side > 0 then return "right" end
  return "left"
end

-- Lab 58 (#7): the six vertices of a card, reused. One scratch array of six flat 8-number rows per Billboards,
-- filled in place for every card (setVertices copies the data, so the next card may overwrite it). The normal
-- columns (0, 1, 0) are constants of the row and written once.
local function cardRows(self)
  local rows = self.cardRowScratch
  if not rows then
    rows = {}
    for i = 1, 6 do rows[i] = { 0, 0, 0, 0, 0, 0, 1, 0 } end
    self.cardRowScratch = rows
  end
  return rows
end

-- The shared card builder: one upright quad (x0,z0)-(x1,z1) from `base` to `top` with the UV rect (u0,v0)-(u1,v1).
-- cardverts OFF builds the six nested tables and a fresh cardShadow record per card exactly as Lab 57 did; ON fills
-- reused rows and records in place. cull ON also stores the card's bounding sphere (centre and half diagonal).
-- Returns false when no mesh could be made (count is restored).
local function uploadVisible(self,mesh,slot)
  local x0,z0,x1,z1,base,top,u0,v0,u1,v1=slot[1],slot[2],slot[3],slot[4],slot[5],slot[6],slot[7],slot[8],slot[9],slot[10]
      local verts = cardRows(self)
      local r = verts[1]
      r[1], r[2], r[3], r[4], r[5] = x0, base, z0, u0, v1
      r = verts[2]
      r[1], r[2], r[3], r[4], r[5] = x1, base, z1, u1, v1
      r = verts[3]
      r[1], r[2], r[3], r[4], r[5] = x1, top, z1, u1, v0
      r = verts[4]
      r[1], r[2], r[3], r[4], r[5] = x0, base, z0, u0, v1
      r = verts[5]
      r[1], r[2], r[3], r[4], r[5] = x1, top, z1, u1, v0
      r = verts[6]
      r[1], r[2], r[3], r[4], r[5] = x0, top, z0, u0, v0
  mesh:setVertices(verts)
  slot.pending=nil
end

local function pushCard(self, image, x0, z0, x1, z1, base, top, u0, v0, u1, v1, srec, sxf, reuse, cull, tx, tz)
  tx,tz=tx or 0,tz or 0
  -- Compare exact inputs, never a quantised pose: head movement, UV animation,
  -- lifts and scale changes still upload immediately. Slots may change owners.
  local i = self.count + 1
  local mesh = self.meshes[i]
  local uploads = self.cardUploads
  if not uploads then uploads = {}; self.cardUploads = uploads end
  local prev = uploads[i]
  local changed = not mesh or not prev or prev[1] ~= x0 or prev[2] ~= z0
    or prev[3] ~= x1 or prev[4] ~= z1 or prev[5] ~= base or prev[6] ~= top
    or prev[7] ~= u0 or prev[8] ~= v0 or prev[9] ~= u1 or prev[10] ~= v1 or prev[11]~=tx or prev[12]~=tz
  local defer=mesh and reuse and cull and tx==0 and tz==0
  if prev and prev.pending and not defer then changed=true end
  local verts
  if changed and not defer then
    if reuse then
      verts = cardRows(self)
      local r = verts[1]
      r[1], r[2], r[3], r[4], r[5] = x0, base, z0, u0, v1
      r = verts[2]
      r[1], r[2], r[3], r[4], r[5] = x1, base, z1, u1, v1
      r = verts[3]
      r[1], r[2], r[3], r[4], r[5] = x1+tx, top, z1+tz, u1, v0
      r = verts[4]
      r[1], r[2], r[3], r[4], r[5] = x0, base, z0, u0, v1
      r = verts[5]
      r[1], r[2], r[3], r[4], r[5] = x1+tx, top, z1+tz, u1, v0
      r = verts[6]
      r[1], r[2], r[3], r[4], r[5] = x0+tx, top, z0+tz, u0, v0
    else
      verts = {
        { x0, base, z0, u0, v1, 0, 1, 0 }, { x1, base, z1, u1, v1, 0, 1, 0 },
        { x1+tx, top, z1+tz, u1, v0, 0, 1, 0 },
        { x0, base, z0, u0, v1, 0, 1, 0 }, { x1+tx, top, z1+tz, u1, v0, 0, 1, 0 },
        { x0+tx, top, z0+tz, u0, v0, 0, 1, 0 },
      }
    end
  end -- changed vertex inputs
  self.count = i
  if reuse then
    if srec then
      local rec = self.shadowRecs[i]
      if not rec then rec = {}; self.shadowRecs[i] = rec end
      rec.image, rec.xf = srec.shadow, sxf
      self.cardShadow[i] = rec
    else
      self.cardShadow[i] = false
    end
  else
    self.cardShadow[i] = srec and { image = srec.shadow, xf = sxf } or false
  end
  if not mesh then
    local okM, m = pcall(love.graphics.newMesh, Shaders.FORMAT, verts, "triangles", "stream")
    if not okM then self.count = i - 1; return false end
    mesh = m
    self.meshes[i] = mesh
  elseif changed and not defer then
    mesh:setVertices(verts)
  end
  if changed then
    prev = prev or {}; uploads[i] = prev; prev[11],prev[12]=tx,tz
    prev.pending=defer and true or nil
    prev[1], prev[2], prev[3], prev[4], prev[5] = x0, z0, x1, z1, base
    prev[6], prev[7], prev[8], prev[9], prev[10] = top, u0, v0, u1, v1
  end
  if mesh:getTexture() ~= image then mesh:setTexture(image) end
  self.cardR[i], self.cardG[i], self.cardB[i], self.cardA[i], self.cardPremul[i] = 1, 1, 1, 1, false
  if cull then
    local hx, hy, hz = (x1 - x0) * 0.5, (top - base) * 0.5, (z1 - z0) * 0.5
    self.cardCX[i], self.cardCY[i], self.cardCZ[i] = (x0 + x1+tx) * 0.5, (base + top) * 0.5, (z0 + z1+tz) * 0.5
    self.cardRad[i] = mathsqrt(hx * hx + hy * hy + hz * hz + (tx*tx+tz*tz)*.25) + 1e-4
  end
  return true
end

-- W5 (owmons): one upright card from an image + UV rect, the same quad the
-- engine-sprite path below builds. (dx, dz) is the unit direction the card
-- faces. Returns false when no mesh could be made.
-- Back-facing PC cast. The trainer's actual sleeve and hand occupy
-- three columns and four rows. Lift them beside the shoulder, then
-- let the body occlude the hand as it moves forward, away from us.
local throwFrames={
 -- End time, lead foot advance (px), dip, sleeve dx/dy, ball x/y.
 -- Plant just before release (.40), hold through the dip, then recover.
 {.075,0, 0,  0, 0, 6,25},
 {.14, 0, 0,  1,-1, 7,24},
 {.21, 0, 0,  1,-2, 7,23},
 {.28, 0, 0,  1,-3, 7,22},
 {.34, 1, 0,  1,-4, 7,21},
 {.40, 1, 0,  0,-4, 6,21},
 {.47, 1, 1, -1,-3, 6,21},
 {.54, 1, 0, -2,-2, 6,21},
 {.61, 0, 0, -1,-1, 6,21},
 {.68, 0, 0,  0, 0, 6,21},
}
-- Desktop recall borrows Fly's landing pose without invoking a field move.
-- Left/top and support colour for the painted ball in each 16x32 pose.
-- The final pose holds while the real party effect returns to the wrist.
local recallHands={
  [0]={[2]={4,22,3,22},[3]={11,20,11,20},[4]={12,17,13,22}},
  [7]={[2]={9,22,9,21},[3]={1,20,4,23},[4]={0,16,2,21}},
}
local recallSheets=setmetatable({},{__mode="k"})
local function recalling(ow,gid,gesture,a,env)
 if gid==3 then gid=0 elseif gid==10 then gid=7 end
 if not gesture.normalId and recallHands[gid] then gesture.normalId=gid end
 gid=gesture.normalId or gid
 local hands=recallHands[gid]
 if not hands or not ow.fieldMoveFrame then return end
 local id=gid==7 and 10 or 3 -- FireRed field move sheets for normal ids 7 and 0
 local spr=ow.getDraw(id)
 if not (spr and spr.imageData and spr.width==16 and spr.height==32 and spr.frameCount>=5) then return end
 local sheet=recallSheets[spr.image]
 if not sheet then
  local data=love.image.newImageData(16,224)
  data:paste(spr.imageData,0,0,0,0,16,160)
  local frames,sockets={},{}
  for i=0,4 do
   local row=i*32
   frames[i]=love.graphics.newQuad(0,row,16,32,16,224)
   local p=hands[i]
   if p then
    local x,y=p[1],p[2]
    local r,g,b,a=data:getPixel(p[3],row+p[4])
    -- Restore only the area covered by the painted prop. Retain the
    -- fingers underneath and the outline on the trainer-facing side.
    for j=0,3 do for k=0,3 do
     if i==4 and ((gid==0 and k>=2) or (gid==7 and k<2)) then
      data:setPixel(x+k,row+y+j,0,0,0,0)
     else data:setPixel(x+k,row+y+j,r,g,b,a) end
    end end
    local cx,cy=x+2,y+2
    if i==4 then
     -- The native prop is five pixels tall, with a one-pixel outline.
     -- Seat the smaller sphere on the glove and clear the outer rim.
     for k=0,3 do
      if (gid==0 and k==3) or (gid==7 and k==0) then
       data:setPixel(x+k,row+y+4,0,0,0,0)
      else data:setPixel(x+k,row+y+4,r,g,b,a) end
     end
     -- Clear remaining paint above the smaller ball, following the hat.
     for j=0,2 do
      local inner=gid==0 and 12 or 3
      local rim=gid==0 and 13 or 2
      data:setPixel(inner,row+y+j,data:getPixel(gid==0 and 11 or 4,row+y+j))
      if j==0 then data:setPixel(rim,row+y+j,0,0,0,1)
      else data:setPixel(rim,row+y+j,0,0,0,0) end
     end
     cx=gid==0 and 13.75 or 2.25
     cy=y+3.65
    end
    sockets[i]={side=(cx-8)/16,up=1-cy/32}
   end
  end
  -- Reuse the walking sheet's head, coat, pack and shoes. The small
  -- raised glove comes from the final field move, with no painted ball.
  local base=ow.getDraw(gid)
  if not (base and base.imageData and base.width==16 and base.height==32) then return end
  local normal=base.imageData
  for i=5,6 do
   frames[i]=love.graphics.newQuad(0,i*32,16,32,16,224)
   data:paste(normal,0,i*32,0,(i==5 and 2 or 1)*32,16,32)
  end
  local function pixel(i,x,y,sx,sy)
   data:setPixel(x,i*32+y,normal:getPixel(sx,32+sy))
  end
  local function erase(i,x,y)data:setPixel(x,i*32+y,0,0,0,0) end
  -- Retire the hanging sleeve from the profile. Keep its outline
  -- against the pack, then turn the elbow forward by three pixels.
  for y=24,27 do
   for x=7,8 do pixel(5,x,y,6,y) end
  end
  local hx,hy=2,25
  local function glove(i,x,y)
   data:setPixel(x,i*32+y,normal:getPixel(hx,hy))
  end
  local function ink(i,x,y)pixel(i,x,y,5,30)end
  for x=2,6 do ink(5,x,23);ink(5,x,26) end
  for x=2,5 do
   for y=24,25 do
    if x<4 then glove(5,x,y) else pixel(5,x,y,6,24) end
   end
  end
  for y=23,25 do ink(5,1,y) end
  -- Back view uses the same short raised sleeve as the cast.
  for y=23,26 do for x=12,14 do
   if x>=13 then erase(6,x,y) end
   local _,_,_,alpha=normal:getPixel(x,32+y)
   if alpha>.1 then pixel(6,x+1,y-3,x,y) end
  end end
  sockets[5]={side=-6.5/16,up=1-23/32}
  sockets[6]={side=6.5/16,up=1-20/32}
  local img=love.graphics.newImage(data)
  img:setFilter('nearest','nearest')
  sheet={image=img,imageData=data,width=16,height=32,frameCount=7,quads=frames,hands=sockets,mirrorHand={side=-sockets[5].side,up=sockets[5].up}}
  recallSheets[spr.image]=sheet
 end
 -- For the held pose, project the follower onto the camera's horizontal
 -- axes. Keep the last direction near a boundary and after the effect ends.
 local t=gesture.age
 local i=ow.fieldMoveFrame(math.min(23,math.floor(t*60)))
 local dir=gesture.castDir
 if i==4 and gesture.subjectX then
  local dx,dz=gesture.subjectX/CELL-a.x,gesture.subjectZ/CELL-a.z
  local sn,cs=math.sin(env.followYaw),math.cos(env.followYaw)
  local side,front=dx*cs-dz*sn,dx*sn+dz*cs
  local factor=dir and 1.20 or 1
  if math.abs(side)>math.abs(front)*factor and math.abs(side)>.06 then
   dir=side>0 and 'right' or 'left'
  elseif math.abs(front)>math.abs(side)*factor and math.abs(front)>.06 then
   dir=front>0 and 'down' or 'up'
  end
  gesture.castDir=dir
 end
 if i==4 and dir and dir~='down' then
  local flip=dir=='right'
  local frame=dir=='up' and 6 or 5
  return sheet,frame,flip and sheet.mirrorHand or sheet.hands[frame],flip
 end
 return sheet,i,sheet.hands[i],false
end
local throwSheets=setmetatable({},{__mode="k"})
local function throwSheet(spr)
 local src=spr.imageData
 local w,h=src:getDimensions()
 if w~=16 or h<224 then return end
 local n=#throwFrames
 local sheet=love.image.newImageData(32,32*n)
 local frames,edges={},{}
 for i,p in ipairs(throwFrames) do
  local row=(i-1)*32
  local step,dip=p[2],p[3]
  for y=23,26 do for x=12,14 do
   sheet:setPixel(8+x+p[4],row+y+p[5]+dip,src:getPixel(x,32+y))
  end end
  -- Keep the cap and pack together and the feet on the ground.
  for y=0,31 do
   -- Anchor the waist seam so a dipped torso pixel cannot spill into the legs.
   local leg=y>=26
   for x=0,15 do
    if x<13 or x>14 or y<23 or y>26 then
     -- Advance just the left shoe in the two back-facing sprites.
     -- The right sole stays at row 30, so the card and its shadow stay grounded.
     local advance=(y>=28 and x>=3 and x<=6) and step or 0
     local r,g,b,a=src:getPixel(x,32+math.min(31,y+advance))
     if a>.1 then sheet:setPixel(8+x,row+y+(leg and 0 or dip),r,g,b,a) end
    end
   end
  end
  -- Cache each pose's outside pixel boundary once, including the cap.
  local edge=0
  for y=0,31 do
   for x=31,16+edge,-1 do
    local _,_,_,alpha=sheet:getPixel(x,row+y)
    if alpha>.1 then edge=x-15;break end
   end
  end
  edges[i]=edge
  frames[i]=love.graphics.newQuad(0,row,32,32,32,n*32)
 end
 local img=love.graphics.newImage(sheet)
 img:setFilter('nearest','nearest')
 return {image=img,imageData=sheet,width=32,height=32,frameCount=n,quads=frames,throwEdges=edges}
end
local function throwing(spr,gid,t)
 if not t or t>=throwFrames[#throwFrames][1] or (gid~=0 and gid~=7) or not spr.imageData then return end
 local s=throwSheets[spr.image]
 if s==nil then s=throwSheet(spr) or false;throwSheets[spr.image]=s end
 if s then
  for i,p in ipairs(throwFrames)do if t<p[1] then return s,i,p end end
 end
end


local function emitCard(self, image, u0, v0, u1, v1, x, z, base, w, h, dx, dz, srec, sxf, reuse, cull, tx, tz)
  local rx, rz = dz * (w / 2), -dx * (w / 2)
  local x0, z0, x1, z1 = x - rx, z - rz, x + rx, z + rz
  return pushCard(self, image, x0, z0, x1, z1, base, base + h, u0, v0, u1, v1, srec, sxf, reuse, cull, tx, tz)
end

-- Track C (Lab 54): colour + premultiplied flag for the card just emitted.
local function tintLast(self, col, premul)
  local i = self.count
  if type(col) == "table" then
    self.cardR[i], self.cardG[i] = tonumber(col[1]) or 1, tonumber(col[2]) or 1
    self.cardB[i], self.cardA[i] = tonumber(col[3]) or 1, tonumber(col[4]) or 1
  end
  self.cardPremul[i] = premul == true
end

-- W5 (owmons): a provider record (data/Actors.lua registerProvider) carries
-- its own image through rec.pose(rec, relFacing) instead of an engine
-- graphics id. It goes through the same ground (heightAt), lift, art-row
-- trim, card scale, blob and sun-shadow steps as an engine sprite; its blob
-- follows rec.shadow (false = none, a number scales it). Each drawn card
-- with a key is also recorded as a hit target, from the very numbers used
-- to build it (self.hitTargets[1..self.targetCount], stamped with
-- self.prepareFrame).
-- Lab 58 (#2): ground height and shadow-mask sample under (x, z). Without the memo this is exactly the Lab 57 pair
-- of calls (env.heightAt, then pcall(env.shadowAt)). With the memo (env.memoEpoch present, see Billboards:prepare)
-- the last answer of this actor slot is reused while x, z, the memo generation and both env functions are unchanged:
-- the answer is a pure function of those plus the scene state the epoch stands for. A shadowAt that threw is never
-- memoised. Returns ground (with the default-ground fallback applied), srec, sxf, sh, slo.
local function sample(self, env, slot, x, z)
  local memo = slot and self.memoOn
  if memo and self.mGen[slot] == self.memoGen and self.mX[slot] == x and self.mZ[slot] == z then
    return self.mH[slot] or env.defaultGround or 0, self.mRec[slot] or nil, self.mXf[slot] or nil, self.mS[slot], self.mLo[slot]
  end
  local h = env.heightAt(x, z)
  local ground = h or env.defaultGround or 0
  local srec, sxf, sh, slo
  local okS = true
  if env.shadowAt then
    local r1, r2, r3, r4
    okS, r1, r2, r3, r4 = pcall(env.shadowAt, x, z)
    if okS then srec, sxf, sh, slo = r1, r2, r3, r4 end
  end
  if memo then
    if okS then
      self.mGen[slot], self.mX[slot], self.mZ[slot] = self.memoGen, x, z
      self.mH[slot], self.mRec[slot], self.mXf[slot] = h or false, srec or false, sxf or false
      self.mS[slot], self.mLo[slot] = sh, slo
    else
      self.mGen[slot] = nil
    end
  end
  return ground, srec, sxf, sh, slo
end

-- Passers clear their own flight corridor, not every distant building in
-- every loaded map. Bounds are native mesh bounds plus each record's map offset.
-- No vertex scans, readbacks, per-eye work or mutations of upstream flight plans.
local SKY_LAYERS={"opaque","under","over","keyed"}
function Billboards.skySupport(self,a,ground,records)
  if a._skyGroundY==nil then a._skyGroundY=ground end
  local ceiling=a._skyCeilingY or -math.huge
  local cache=self._skyChunkCache
  if not cache then cache=setmetatable({},{__mode="k"});self._skyChunkCache=cache end
  local lane=a.flightBounds or {x0=a.x-2,x1=a.x+2,z0=a.z-2,z1=a.z+2}
  for _,rec in ipairs(records or {})do
    local ox,oz=rec.ox or 0,rec.oz or 0
    for _,layer in ipairs(SKY_LAYERS)do
      local chunks=rec[layer]
      if type(chunks)=='table' then
        local c=cache[chunks]
        if not c or c.n~=#chunks then
          c={n=#chunks,boxes={}};cache[chunks]=c
          for _,ch in ipairs(chunks)do
            local y=ch.y1
            if type(y)=='number' and y==y and y<math.huge
              and type(ch.x0)=='number' and type(ch.x1)=='number'
              and type(ch.z0)=='number' and type(ch.z1)=='number' then
              c.boxes[#c.boxes+1]={x0=ch.x0,x1=ch.x1,z0=ch.z0,z1=ch.z1,top=y}
            end
          end
        end
        for _,box in ipairs(c.boxes)do
          if box.x1+ox>=lane.x0 and box.x0+ox<=lane.x1 and box.z1+oz>=lane.z0 and box.z0+oz<=lane.z1 then
            ceiling=math.max(ceiling,box.top+3/1.6)
          end
        end
      end
    end
  end
  a._skyCeilingY=ceiling
  local extra=(a.approachExtraMetres or 0)/1.6
  local cruise=a._skyGroundY+(a.altitudeMetres or 0)/1.6-extra
  return math.max(cruise,ceiling)+extra
end

local function prepareExternal(self, a, env, slot, reuse, cull)
  -- no image yet (e.g. its texture renders next frame): no card, no blob
  local facing = relativeFacing(a.facing, a.x, a.z, env.viewX, env.viewZ, env.cardDir)
  local okP, image, u0, v0, u1, v1, fw, fh, artBottom, xs, col = pcall(a.pose, a, facing)
  if not (okP and image and u0 and v0 and u1 and v1 and fw and fh) then return end
  local ground, srec, sxf, sh, slo = sample(self, env, slot, a.x, a.z)
  local k = env.cardScale or 1
  if a.shadow ~= false then
    local lit = srec and Light.litFrom(sh or 0, ground, 0.03, slo) or 1
    addBlob(self, a.x, a.z, ground, k * (tonumber(a.shadow) or 1), blobAlpha(lit, env), env.outdoor, reuse) -- worker "atmos"
  end
  local w, h = fw / CELL * k * (tonumber(xs) or 1), fh / CELL * k
  local drop = artBottom and math.max(0, fh - 1 - artBottom) / CELL * k or 0
  if env.cardAspect and not a.waterRing and not a.nativePixelScale then h,drop=h*env.cardAspect,drop*env.cardAspect end
  local lift = (a.liftPx or 0) / CELL * (a.liftScaled and k or 1)
  local base = ground + lift + 0.01 - drop
  if a.skyPasser then
    base=Billboards.skySupport(self,a,ground,env.skyRecords)+0.01-drop
  end
  local dx, dz
  if env.cardDir then
    dx, dz = env.cardDir[1], env.cardDir[2]
  else
    dx, dz = env.viewX - a.x, env.viewZ - a.z
  end
  local len = math.sqrt(dx * dx + dz * dz)
  if len < 1e-4 then dx, dz, len = 0, 1, 1 end
  dx, dz = dx / len, dz / len
  local shift=a.rushShift or 0
  if not emitCard(self, image, u0, v0, u1, v1, a.x+dz*shift, a.z-dx*shift, base, w, h, dx, dz, srec, sxf, reuse, cull) then return end
  if col ~= nil or a.color ~= nil or a.premultiplied then tintLast(self, col or a.color, a.premultiplied) end -- Track C
  self.externalCount = self.externalCount + 1
  if a.key ~= nil then
    local n = self.targetCount + 1
    local t = self.hitTargets[n]
    if not t then t = { center = {} }; self.hitTargets[n] = t end
    t.key, t.kind, t.catchable = a.key, a.kind, a.catchable == true
    t.center.x, t.center.y, t.center.z = a.x, base + drop + (h - drop) / 2, a.z
    t.width, t.height, t.base, t.ground = w, h - drop, base + drop, ground
    t.facing, t.frame = facing, self.prepareFrame
    self.targetCount = n
  end
end

-- W5 (owmons): a copy of this frame's hit targets (external cards only):
-- { frame, list = { { key, kind, catchable, center = {x,y,z}, width, height,
-- base, ground, facing, frame }, ... } }, root cells, Y up.
function Billboards:targetsSnapshot()
  local list = {}
  for i = 1, self.targetCount or 0 do
    local t = self.hitTargets[i]
    list[i] = { key = t.key, kind = t.kind, catchable = t.catchable,
      center = { x = t.center.x, y = t.center.y, z = t.center.z },
      width = t.width, height = t.height, base = t.base, ground = t.ground,
      facing = t.facing, frame = t.frame }
  end
  return { frame = self.prepareFrame or 0, list = list }
end

-- Build this frame's cards once; both eyes draw the same cards (oriented to
-- the head centre, not per eye, so the stereo pair agrees).
-- env = { viewX, viewZ (cells), heightAt = fn(x,z), hidePlayer = bool,
--         shadowAt = fn(x,z) -> rec, xf, shadowHeight (optional, review R5),
--         cardDir = { dx, dz } unit, toward the viewer (optional: 3/4 view) }
-- Lab 58 optional env fields (all absent = the Lab 57 behaviour):
--   cullX, cullZ, cullFar (cells): ENGINE-sprite NPC cards farther than cullFar + CULL_MARGIN from (cullX, cullZ) are
--     not prepared (no card, no blob). Needs the cardcull switch. Never applied to the player or to provider records
--     (rec.pose) unless the record opts in with rec.cullable = true; hit targets are made by prepare, so they are
--     never lost to the per-eye frustum test.
--   memoEpoch (any comparable value, e.g. Scene:probeEpoch()): enables the per-actor-slot sample memo (actormemo).
local CULL_MARGIN = 4
Billboards.CULL_MARGIN = CULL_MARGIN

-- Approach loading (A2, flag cardscale): a card seen for the first time grows from SCALE_FROM to 1 about its feet over
-- SCALE_SECS (smoothstep). State is kept by the record's fadeKey (Actors sets it: the same NPC keeps one key as a
-- neighbour ghost and as a live object, so crossing a border does not replay the scale-in). A key not seen for
-- FADE_FORGET seconds is dropped, so an NPC that leaves range and returns grows in again. No allocation after the
-- first sight of a key.
Billboards.SCALE_FROM = 0.85
Billboards.SCALE_SECS = 0.30
Billboards.FADE_FORGET = 1.0
function Billboards.scaleAt(age)
  if age >= Billboards.SCALE_SECS then return 1 end
  if age < 0 then age = 0 end
  local k = age / Billboards.SCALE_SECS
  local e = k * k * (3 - 2 * k)
  return Billboards.SCALE_FROM + (1 - Billboards.SCALE_FROM) * e
end
local function fadeScale(self, key, now)
  local ft = self.fadeT
  local t0 = ft[key]
  if t0 == nil then t0 = now; ft[key] = now end
  self.fadeSeen[key] = now
  local age = now - t0
  return Billboards.scaleAt(age)
end
local function pruneFade(self, now)
  local ft, seen, forget = self.fadeT, self.fadeSeen, Billboards.FADE_FORGET
  for key, t in pairs(seen) do
    if now - t > forget or now < t then seen[key] = nil; ft[key] = nil end
  end
end

local OwSpritesMemo -- Lab 58 (#12): the engine module table, kept after the first success (never memoise failure)

local function build(self, actors, env, memoReq, reuse, cull, memo, scaleOn)
  local okO, OwSprites
  if memoReq and OwSpritesMemo then
    okO, OwSprites = true, OwSpritesMemo
  else
    okO, OwSprites = pcall(require, "src.core.game3.ow_sprites")
    if memoReq and okO and OwSprites then OwSpritesMemo = OwSprites end
  end
  if not (okO and OwSprites) then return end
  local lim2
  if cull and env.cullFar and env.cullX and env.cullZ then
    local lim = env.cullFar + CULL_MARGIN
    lim2 = lim * lim
  end
  local cullX, cullZ = env.cullX, env.cullZ
  for i = 1, #actors do
    local a = actors[i]
    if a.pose then
      -- The follower can share the trainer's spawn until the first step.
      -- Leave its gameplay state alone and omit just the coincident card.
      if env.followPitch and a.kind=='follower' and not a.rushShift then
        for j=1,#actors do
          local p=actors[j]
          if p.player then
            if (p.x-a.x)^2+(p.z-a.z)^2 < .20^2 then goto continue end
            break
          end
        end
      end
      if lim2 and a.cullable == true then
        local dx, dz = a.x - cullX, a.z - cullZ
        if dx * dx + dz * dz > lim2 then goto continue end
      end
      prepareExternal(self, a, env, memo and i or nil, reuse, cull); goto continue -- W5 (owmons)
    end
    if lim2 and not a.player then
      local dx, dz = a.x - cullX, a.z - cullZ
      if dx * dx + dz * dz > lim2 then goto continue end
    end
    local ground0, srec, sxf, sh, slo = sample(self, env, memo and i or nil, a.x, a.z)
    local lit = srec and Light.litFrom(sh or 0, ground0, 0.03, slo) or 1
    addBlob(self, a.x, a.z, ground0, env.cardScale or 1, blobAlpha(lit, env), env.outdoor, reuse) -- worker "atmos"
    if not (a.player and env.hidePlayer) then
      local spr = OwSprites.getDraw(a.gid)
      if spr and spr.image and spr.quads then
        local facing = relativeFacing(a.facing, a.x, a.z, env.viewX, env.viewZ, env.cardDir)
        local okP, frame, flip = pcall(OwSprites.pose, spr, facing, a.walkPhase, a.stepFlip, a.opts)
        local socket,recallPose,recallHand
        local releaseSheet,releaseFrame,releaseHand
        if env.followPitch and a.player and self.previewWrist then
          -- Query the actual .40 s wrist without changing the current sprite.
          releaseSheet,releaseFrame,releaseHand=throwing(spr,tonumber(a.gid),.40)
        end
        if (env.followPitch or env.cardDir) and a.player and self.recallGesture then
          local action,index,hand,mirror=recalling(OwSprites,tonumber(a.gid),self.recallGesture,a,env)
          if action then
            spr,frame,flip,okP=action,index,mirror,true
            recallPose,recallHand=index,hand
          end
        elseif env.followPitch and a.player and self.throwAge then
          local action,index,hand=throwing(spr,tonumber(a.gid),self.throwAge)
          if action then spr,frame,flip,okP,socket=action,index,false,true,hand end
        end
        local q = okP and spr.quads[frame]
        if q then
          local qx, qy, qw, qh = q:getViewport()
          local iw, ih = spr.image:getDimensions()
          local u0, v0, u1, v1 = qx / iw, qy / ih, (qx + qw) / iw, (qy + qh) / ih
          if flip then u0, u1 = u1, u0 end
          local k = env.cardScale or 1
          if scaleOn and a.fadeKey ~= nil then -- Approach loading (A2): scale-in of a newly seen card, about its feet
            local sc = fadeScale(self, a.fadeKey, env.clock)
            if sc ~= 1 then k = k * sc end
          end
          local fh = spr.height or qh
          local w, h = (spr.width or qw) / CELL * k, fh / CELL * k
          -- Lab 57 asked heightAt a second time for the same point; the first answer (ground0) is that value
          local ground = ground0
          if not memo then ground = env.heightAt(a.x, a.z) or env.defaultGround or 0 end
          -- R1: the lowest art row (not the frame's edge) meets the ground
          local artTop, artBottom = Billboards.artRows(spr)
          local drop = artBottom and math.max(0, fh - 1 - artBottom) / CELL * k or 0
          if env.cardAspect and not a.waterRing and not a.nativePixelScale then h,drop=h*env.cardAspect,drop*env.cardAspect end
          local base = ground + (a.liftPx or 0) / CELL + 0.01 - drop
          local dx, dz
          if env.cardDir then
            dx, dz = env.cardDir[1], env.cardDir[2]
          else
            dx, dz = env.viewX - a.x, env.viewZ - a.z
          end
          local len = math.sqrt(dx * dx + dz * dz)
          if len < 1e-4 then dx, dz, len = 0, 1, 1 end
          dx, dz = dx / len, dz / len
          local x,z,tx,tz=a.x,a.z,0,0
          if (env.followPitch or (env.cardDir and self.recallGesture)) and a.player then
            local sn,cs=math.sin(env.followPitch or 0),math.cos(env.followPitch or 0)
            dx,dz=math.sin(env.followYaw),math.cos(env.followYaw)
            x,z=x-dx*sn*drop,z-dz*sn*drop
            tx,tz=dx*sn*h,dz*sn*h
            base,h=base+(1-cs)*drop,h*cs
            -- Same pitched plane and opaque rows as the trainer. Store in world pixels.
            self.trainerCard={socket=socket,recallPose=recallPose,recallHand=recallHand,x=x*CELL,y=base*CELL,z=z*CELL,upX=tx*CELL,upY=h*CELL,upZ=tz*CELL,
              dx=dx,dz=dz,w=w*CELL,foot=drop/(fh/CELL*k),span=((artBottom or fh-1)-(artTop or 0)+1)/fh}
            -- The walking sheet can resume before the ball finishes its arc.
            if releaseSheet or (self.throwAge and self.throwAge<.78) then
              local c=self.trainerCard
              local ex,ey,ez=env.viewX-x,env.viewY-base,env.viewZ-z
              c.edge=socket and spr.throwEdges[frame]*c.w/32 or c.w*.5
              c.top=(fh-(artTop or 0))*k
              c.eyeUp=((ex*dx+ez*dz)*sn+ey*cs)*CELL
              c.eyeSide=(ex*dz-ez*dx)*CELL
              c.eyeDepth=((ex*dx+ez*dz)*cs-ey*sn)*CELL
              c.pitchCos,c.pitchSin=cs,sn
              if releaseSheet then
                local _,bottom=Billboards.artRows(releaseSheet)
                local up=((bottom or 31)+.5-releaseHand[7])*k
                c.releaseEdge=math.max(releaseSheet.throwEdges[releaseFrame],releaseHand[6]+1)*k
                c.releaseX,c.releaseY,c.releaseZ=a.x*CELL+dx*sn*up,
                  ground*CELL+(a.liftPx or 0)+.01*CELL+cs*up,a.z*CELL+dz*sn*up
              end
            end
          end
          if not emitCard(self, spr.image, u0, v0, u1, v1, x,z,base,w,h,dx,dz,srec,sxf,reuse,cull,tx,tz) then return end
        end
      end
    end
    ::continue:: -- W5 (owmons)
  end
end

-- Lab 58 (#7): the blob vertices are the same for both eyes, so the mesh is filled once per frame (in prepare)
-- instead of once per eye in drawBlobs.
local function ensureBlobMesh(self, texture)
  if self.blobMesh then return self.blobMesh end
  local cap, indices = {}, {}
  for i = 1, Billboards.MAX_BLOBS * 4 do cap[i] = { 0, 0, 0, 0, 0, 0, 1, 0, 1, 1, 1, 1 } end
  for i = 0, Billboards.MAX_BLOBS - 1 do
    local v, t = i * 4, i * 6
    indices[t + 1], indices[t + 2], indices[t + 3] = v + 1, v + 2, v + 3
    indices[t + 4], indices[t + 5], indices[t + 6] = v + 1, v + 3, v + 4
  end
  local ok, m = pcall(love.graphics.newMesh, Billboards.BLOB_FORMAT, cap, "triangles", "stream")
  if not ok then return nil end
  m:setVertexMap(indices)
  m:setTexture(texture)
  self.uploadedBlobCount = nil
  self.blobMesh = m
  return m
end

local function uploadBlobs(self)
  local count = self.blobCount
  if count == 0 then return end
  local texture = Light.blob()
  if not (Shaders.get("CUTOUT") and texture) then return end
  local m = ensureBlobMesh(self, texture)
  if not m then return end
  -- Switching modes can replace GPU rows without updating the reusable quads.
  local countChanged = self.uploadedBlobCount ~= count
  local full = countChanged or not self.reuseOn or self.uploadedBlobReuse ~= self.reuseOn
  local first, last = self.firstDirtyBlob, self.lastDirtyBlob
  if full or (first == 1 and last == count) then
    local verts = self.blobVerts
    for i = count * 4 + 1, #verts do verts[i] = nil end
    m:setVertices(verts)
  elseif first and first <= count then
    -- One upload, even if moving actors occupy several disjoint slots.
    local start = (first - 1) * 4 + 1
    local rows = (math.min(last, count) - first + 1) * 4
    local slice = self.blobUploadSlice or {}
    self.blobUploadSlice = slice
    for i = 1, rows do slice[i] = self.blobVerts[start + i - 1] end
    for i = rows + 1, #slice do slice[i] = nil end
    m:setVertices(slice, start)
  end
  if countChanged then m:setDrawRange(1, count * 6) end
  self.uploadedBlobCount, self.uploadedBlobReuse = count, self.reuseOn
  self.firstDirtyBlob, self.lastDirtyBlob = nil, nil
  self.blobUploaded = self.prepareFrame
end

function Billboards:prepare(actors, env)
  self.trainerCard=nil
  self.count = 0
  self.blobCount = 0
  -- W5 (owmons): per-frame external-card and hit-target bookkeeping
  self.prepareFrame = (self.prepareFrame or 0) + 1
  self.externalCount, self.targetCount = 0, 0
  self.hitTargets = self.hitTargets or {}
  local memoReq, reuse, cull = speedOn("requirememo"), speedOn("cardverts"), speedOn("cardcull")
  local memo = false
  if speedOn("actormemo") and env.memoEpoch ~= nil then
    memo = true
    -- anything the memo's answers depend on that this file cannot see changed: start a new generation
    if self.memoEpoch ~= env.memoEpoch or self.memoH ~= env.heightAt or self.memoS ~= env.shadowAt then
      self.memoEpoch, self.memoH, self.memoS = env.memoEpoch, env.heightAt, env.shadowAt
      self.memoGen = self.memoGen + 1
    end
  end
  self.memoOn = memo
  self.cullOn = cull
  self.reuseOn = reuse
  local scaleOn = env.clock ~= nil and speedOn("cardscale")
  build(self, actors, env, memoReq, reuse, cull, memo, scaleOn)
  if scaleOn and self.prepareFrame % 32 == 0 then pruneFade(self, env.clock) end
  if reuse then uploadBlobs(self) end
end

-- Lab 58 (#2): drop every memoised sample (a caller that knows the scene changed in a way the epoch cannot show).
function Billboards:invalidateMemo()
  self.memoGen = self.memoGen + 1
end

-- Blob shadows: one mesh for all characters, depth-tested, no depth write.
function Billboards:drawBlobs(env)
  if self.blobCount == 0 then return 0 end
  local cutout = Shaders.get("CUTOUT")
  local blob = Light.blob()
  if not (cutout and blob) then return 0 end
  local g = love.graphics
  if self.blobUploaded ~= self.prepareFrame then uploadBlobs(self) end
  if not self.blobMesh or self.blobUploaded ~= self.prepareFrame then return 0 end
  g.setDepthMode("lequal", false)
  g.setShader(cutout)
  Shaders.frame(cutout, env, 0.0)
  Shaders.shadow(cutout, nil)
  Shaders.texSize(cutout, nil)
  Shaders.send(cutout, "u_mvp", "row", env.vp)
  g.draw(self.blobMesh)
  g.setShader()
  g.setDepthMode("lequal", true)
  return 1
end

-- Lab 58 (#1): the six frustum planes of a row-major view-projection with the same arithmetic as
-- Scene._planesInto, written into this Billboards' own scratch (slot 5 = the plane normal's length, for sphere tests).
local function putPlane(p, m, s, a, b, c, d)
  local pa, pb, pc = m[13] + s * a, m[14] + s * b, m[15] + s * c
  p[1], p[2], p[3], p[4] = pa, pb, pc, m[16] + s * d
  p[5] = mathsqrt(pa * pa + pb * pb + pc * pc)
end
local function eyePlanes(self, m)
  local P = self.planes
  if not P then
    P = { {}, {}, {}, {}, {}, {} }
    self.planes = P
  end
  putPlane(P[1], m, 1, m[1], m[2], m[3], m[4]); putPlane(P[2], m, -1, m[1], m[2], m[3], m[4])
  putPlane(P[3], m, 1, m[5], m[6], m[7], m[8]); putPlane(P[4], m, -1, m[5], m[6], m[7], m[8])
  putPlane(P[5], m, 1, m[9], m[10], m[11], m[12]); putPlane(P[6], m, -1, m[9], m[10], m[11], m[12])
  return P
end
Billboards._eyePlanes = eyePlanes -- test seam

-- true when the sphere (cx, cy, cz, r) touches or lies inside all six planes
local function sphereVisible(P, cx, cy, cz, r)
  for i = 1, 6 do
    local p = P[i]
    if p[1] * cx + p[2] * cy + p[3] * cz + p[4] < -r * p[5] then return false end
  end
  return true
end
Billboards._sphereVisible = sphereVisible

function Billboards:draw(env)
  if self.count == 0 then return 0 end
  local cutout = Shaders.get("CUTOUT")
  if not cutout then return 0 end
  local g = love.graphics
  -- Lab 58 (#1): per-eye frustum test of each card's bounding sphere (render only: hit targets were made in prepare)
  local vis, P
  local drawn = self.count
  if self.cullOn and env.vp then
    P = eyePlanes(self, env.vp)
    vis = self.vis
    local CX, CY, CZ, CR = self.cardCX, self.cardCY, self.cardCZ, self.cardRad
    drawn = 0
    for i = 1, self.count do
      local v = sphereVisible(P, CX[i], CY[i], CZ[i], CR[i])
      vis[i] = v
      if v then drawn = drawn + 1 end
    end
    if drawn == 0 then return 0 end
  end
  g.setShader(cutout)
  Shaders.frame(cutout, env, 0.5)
  Shaders.texSize(cutout, nil)
  Shaders.send(cutout, "u_mvp", "row", env.vp)
  if env.celLight then Shaders.celLight(cutout,env,true) end
  -- review R5: each card reads the shadow mask of the map it stands on
  local bound = 0
  -- Track C (Lab 54): colour / blend state changes only where a card differs
  -- from the one before; all-white straight-alpha frames make no extra calls.
  local cr, cg, cb, ca, pm = 1, 1, 1, 1, false
  local R, G, B, A, Pm = self.cardR, self.cardG, self.cardB, self.cardA, self.cardPremul
  for i = 1, self.count do
    if vis and not vis[i] then goto skip end
    do
      local sh = env.shadows and self.cardShadow[i] or false
      if sh ~= bound then
        if sh and sh.image then
          Shaders.shadow(cutout, sh.image, sh.xf[1], sh.xf[2], sh.xf[3], sh.xf[4])
        else
          Shaders.shadow(cutout, nil)
        end
        bound = sh
      end
      local r, gg, b, a, p = R[i] or 1, G[i] or 1, B[i] or 1, A[i] or 1, Pm[i] == true
      if r ~= cr or gg ~= cg or b ~= cb or a ~= ca then g.setColor(r, gg, b, a); cr, cg, cb, ca = r, gg, b, a end
      if p ~= pm then
        g.setBlendMode("alpha", p and "premultiplied" or "alphamultiply"); pm = p
        Shaders.send(cutout, "u_premul", p and 1 or 0) -- Lab 57: haze scaled by alpha on premultiplied cards
      end
      local slot=self.cardUploads[i]
      if slot.pending then uploadVisible(self,self.meshes[i],slot) end
      g.draw(self.meshes[i])
    end
    ::skip::
  end
  if cr ~= 1 or cg ~= 1 or cb ~= 1 or ca ~= 1 then g.setColor(1, 1, 1, 1) end
  if env.celLight then Shaders.celLight(cutout,env,false) end
  if pm then g.setBlendMode("alpha", "alphamultiply"); Shaders.send(cutout, "u_premul", 0) end
  g.setShader()
  return drawn
end

function Billboards:release()
  if self.blobMesh then pcall(self.blobMesh.release, self.blobMesh); self.blobMesh = nil end
  for i, m in ipairs(self.meshes) do
    if m.release then pcall(m.release, m) end
    self.meshes[i] = nil
  end
  self.cardUploads = nil
  self.count = 0
  -- W5 (owmons): a torn-down renderer reports no targets
  self.targetCount = 0
  if Billboards.current == self then Billboards.current = nil end
end

local _ = Mat4
return Billboards
