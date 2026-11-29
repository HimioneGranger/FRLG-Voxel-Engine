-- Optional private sprite provider for the FRLG/Emerald battle cards.
-- This adapter only changes a draw descriptor. Native battle state and effects
-- remain owned by the engine. No imported pixels live in this module.
--
-- Provider contracts (exports.apiVersion; separate from the manifest's
-- engine "api" field):
--   1  fixed 64x64 frames, groundOffset 32 (provider 1.x)
--   2  original resolution: the animation's stable union size, at most
--      256x256, groundOffset = height / 2 (provider 2.x)
-- A frame that breaks its contract keeps the native picture.
local Imported = {}
local ID = "GEN5_PRIVATE_SPRITES"
Imported.MAX_SIZE = 256

local function safeCall(t, name, ...)
  if not (t and type(t[name]) == "function") then return nil end
  local ok, a, b, c = pcall(t[name], ...)
  if ok then return a, b, c end
end

local function provider(V)
  local handle = V and safeCall(V.mod, "find", ID)
  return handle and handle.exports
end

local function dimension(n)
  return type(n) == "number" and n == n and n % 1 == 0 and n >= 1 and n <= Imported.MAX_SIZE
end

-- The provider contract version this receiver accepts, or nil.
local function contract(api)
  if not (api and type(api.frame) == "function") then return nil end
  if api.apiVersion == 1 then return 1 end
  if api.apiVersion == 2 and (api.api == nil or api.api == 2) then return 2 end
  return nil
end

-- Width and height of a frame that keeps its contract, else nil.
function Imported.checkFrame(version, frame)
  if not (type(frame) == "table" and frame.image) then return nil end
  local w, h = frame.width, frame.height
  if version == 1 then
    if w == 64 and h == 64 and frame.groundOffset == 32 then return 64, 64 end
    return nil
  end
  if version ~= 2 or not (dimension(w) and dimension(h)) or frame.groundOffset ~= h / 2 then return nil end
  local image = frame.image
  local okD, iw, ih = pcall(function() return image:getDimensions() end)
  if not (okD and iw == w and ih == h) then return nil end
  return w, h
end

local function requestFor(engine, request)
  local okP, Pokemon = pcall(engine, "src.core.game3.pokemon")
  if not okP or not Pokemon then return nil end
  local sp, shiny, personality = request.species, nil, nil
  if request.ui and request.ui.picArgs then
    sp, shiny, personality = safeCall(request.ui, "picArgs", request.battler, sp)
  end
  if not sp then return nil end
  local dex = safeCall(Pokemon, "national", sp)
  -- Personality-dependent pictures and alternate forms retain native art until
  -- their exact form mapping is imported. Never show a different form silently.
  if not dex or dex == 201 or dex == 327 or dex == 351 or dex == 386 then
    return nil
  end
  local mon = request.battler and request.battler.mon
  if shiny == nil then shiny = safeCall(Pokemon, "isShiny", mon) == true end
  personality = personality or (mon and mon.personality)
  local gender = safeCall(Pokemon, "gender", sp, personality)
  return {
    dex = dex, side = request.side == "player" and "back" or "front",
    shiny = shiny == true, gender = gender == "F" and "female" or "male",
    form = 0, battleId = request.battle, battlerId = request.id, mon = mon,
  }, sp
end

-- Returns image, restCy[, size]. size = { width, height } only for an
-- imported picture; the caller centres it with width / 2, height / 2.
function Imported.resolve(V, engine, request, nativeImage, nativeY)
  if not (V and V.mod and type(V.mod.find) == "function")
      or request.substitute or request.ghost or (request.form or 0) ~= 0 then
    return nativeImage, nativeY
  end
  local api = provider(V)
  local version = contract(api)
  if not version then return nativeImage, nativeY end
  local prepared, sp = requestFor(engine, request)
  if not prepared then return nativeImage, nativeY end
  local frame = safeCall(api, "frame", prepared)
  local width, height = Imported.checkFrame(version, frame)
  if not width then return nativeImage, nativeY end
  local elevation = 0
  if request.side == "enemy" then
    local okC, coords = pcall(engine, "src.core.game3.battle.pic_coords")
    if okC and coords then
      local okE, e = pcall(function() return coords.elev and coords.elev[sp] end)
      if okE then elevation = tonumber(e) or 0 end
    end
  end
  -- Feet on the slot's ground line (raised by the native elevation): the
  -- centre sits half the picture's own height above it, at original size.
  local ground = request.baseY + (request.side == "player" and 36 or 32)
  return frame.image, ground - frame.groundOffset - elevation, { width = width, height = height }
end

-- Read-only first-pose warming during the existing battle wipe/fadeout.
-- Exactly one available battler per invocation; no draw or clock advancement.
function Imported.prepareBattleFirst(V, engine, source, seen)
  local api=provider(V)
  if not contract(api) or type(api.prepareFirst) ~= "function" then return end
  local st=source:state()
  if not st then return end
  local ui,anim=source:mod("ui"),source:mod("anim")
  local double=source:isDouble(st)
  for _,id in ipairs(source:ids(st)) do
    if not seen[id] then
      local b=double and st.battlers and st.battlers[id] or nil
      b=b or (id==0 and st.player or id==1 and st.enemy)
      if type(b)=="table" and not (id==0 and st.safari) then
        local side=id%2==0 and "player" or "enemy"
        local key=double and id or side
        local shown=safeCall(anim,"shownBattler",key,b)
        if type(shown)=="table" then b=shown end
        local pres=source:presentRaw(id)
        local sp=b.species or (b.mon and (b.mon.species or b.mon.speciesId))
        if b.expTransform then sp=(pres and pres.transformSpecies) or (not (pres and pres.pendingTransform) and b.expTransform.species) or sp end
        local form=tonumber(safeCall(ui,"castformForm",side,b)) or 0
        if form==0 and safeCall(ui,"showsGhost",side,st)~=true and not (pres and pres.substitute) then
          local request=requestFor(engine,{species=sp,battler=b,ui=ui,side=side,battle=st,id=id})
          if request then safeCall(api,"prepareFirst",request);seen[id]=true;return end
        end
      end
    end
  end
end

-- The host owns the painted loading phase and chooses nearby/party sprites.
function Imported.prepareStep(V, requests)
  local api = provider(V)
  if not contract(api) or type(api.prepareStep) ~= "function" then return true, 0, 0 end
  local ok, done, count, total, info = pcall(api.prepareStep, requests)
  if not ok then return true, 0, 0, {error=tostring(done)} end
  return done, count, total, info
end

return Imported
