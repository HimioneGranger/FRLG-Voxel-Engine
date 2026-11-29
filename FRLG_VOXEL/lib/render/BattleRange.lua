-- Outdoor battle draw envelope. No meshes, spawn counts or LOD change.
-- Distances are horizontal metres from the fixed arena centre. Every eye
-- and every head direction share the same circle; movement may expand it.
local M = { CLEAR_METRES = 12, FADE_METRES = 8, CULL_MARGIN_METRES = 2 }
local function finite(n)
  return type(n) == "number" and n == n and n > -math.huge and n < math.huge
end
local function protect(radius, cx, cz, metres, x, z, margin)
  if not (finite(x) and finite(z)) then return radius end
  local dx, dz = x - cx, z - cz
  return math.max(radius, math.sqrt(dx * dx + dz * dz) * metres + margin)
end
local POINT_KEYS = { "own", "foe", "seat" }
function M.resolve(battle, outdoor, metres, eyeX, eyeZ, fog, out)
  if not (outdoor and type(battle) == "table" and finite(battle.cullX)
      and finite(battle.cullZ) and finite(metres) and metres > 0) then return nil end
  local cx, cz = battle.cullX, battle.cullZ
  local protected = 0
  -- Keep four metres of surroundings beyond the moved/room-scale eye in
  -- every direction. Battler slots include the doubles offset and effects.
  protected = protect(protected, cx, cz, metres, eyeX, eyeZ, 4)
  local stage = battle.stage
  if type(stage) == "table" then
    for _, key in ipairs(POINT_KEYS) do
      local point = stage[key]
      if type(point) == "table" then protected = protect(protected, cx, cz, metres, point.x, point.z, key == "seat" and 4 or 3) end
    end
    local platform = stage.platform
    if type(platform) == "table" then
      protected = protect(protected, cx, cz, metres, platform.x, platform.z, math.max(0, tonumber(platform.radius) or 0) * metres + 3)
    end
  end
  local start = math.max(M.CLEAR_METRES, protected)
  local finish = start + M.FADE_METRES
  -- Existing heavier weather/range haze remains heavier. Haze disabled in
  -- the field does not expose a hard circular edge in the battle arena.
  if fog and (tonumber(fog[3]) or 0) > 0 then
    start = math.min(start, fog[1])
    finish = math.min(finish, fog[2])
  end
  finish = math.max(start + .001, finish)
  out = out or { fog = {} }
  local f = out.fog
  f[1], f[2], f[3] = start, finish, 1
  out.full = math.max(finish + M.CULL_MARGIN_METRES, protected + M.CULL_MARGIN_METRES)
  out.cells = out.full / metres
  return out
end
return M
