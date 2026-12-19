-- Optional hosted simulation for KANTO_RUSH. Stock layers retain their hands.
local Bridge = {}
Bridge.__index = Bridge
-- Match the stock HostApi sustained-flat invalidation interval.
local STALL_SECONDS = 2
local transient = {
  building = true, ["frame-not-submitted"] = true,
  ["eye-swapchain-unavailable"] = true, ["eye-blit-failed"] = true,
}

local function held(c)
  return not c or c.a or c.aRight or c.x or c.b or c.catchHold or c.fire or c.start
    or c.toggle or c.stickClickL or c.stickClickR
    or (c.triggerR or 0) > .30 or (c.triggerL or 0) > .30 or (c.gripR or 0) > .30 or (c.gripL or 0) > .30
    or (c.moveX or 0)^2 + (c.moveY or 0)^2 > .035 or (c.lookX or 0)^2 + (c.lookY or 0)^2 > .06
end

function Bridge.new(log)
  return setmetatable({log = log}, Bridge)
end

function Bridge:leave(reason, hard)
  local notify = self.owned or self.activeNow or (hard and self.observed)
  if self.owned then self.release = true end
  self.owned, self.activeNow, self.claim, self.layerControls = false, false, nil, nil
  self.prepared, self.preparedActors = false, nil
  self.session, self.mapId, self.stalled = nil, nil, nil
  if hard or notify then self.observed = nil end
  if hard then self.rootId = nil end
  if notify and self.api and type(self.api.leave) == "function" then
    local ok, why = pcall(self.api.leave, reason)
    if not ok then self.log("KANTO_RUSH leave failed: " .. tostring(why)) end
  end
end

function Bridge:begin(api, game)
  if self.api ~= api or self.game ~= game then
    self:leave(api and "game-changed" or "disabled", true)
    if self.api ~= api then self.failed = nil end
    self.api, self.game = api, game
  end
  self.claim, self.layerControls, self.prepared, self.preparedActors, self.activeNow = nil, nil, false, nil, false
end

function Bridge:removeAfterError(why)
  self.failed = self.api
  self.log("KANTO_RUSH renderer callback failed: " .. tostring(why))
  self:leave("renderer-callback", true)
end

function Bridge:isActive()
  if not self.api or self.api == self.failed or type(self.api.active) ~= "function" then return false end
  local ok, active = pcall(self.api.active)
  if not ok then self:removeAfterError(active); return false end
  self.activeNow = active == true
  return self.activeNow
end

function Bridge:holdRoom()
  return self.owned or self.release or self:isActive()
end

function Bridge:matchesField(game, rootId)
  if game ~= self.game then return false end
  if not self.owned then return true end
  local session = game and game.session
  return session ~= nil and session == self.session and session.map == self.mapId
    and (rootId == nil or self.rootId == nil or rootId == self.rootId)
end

function Bridge:prepare(ctx)
  if not self.api or self.api == self.failed then return ctx.actors end
  if self.prepared then return self.preparedActors or ctx.actors end
  if not ctx.view.outdoor or not ctx.controls then
    self:leave(ctx.controls and "field" or "tracking", true)
    return ctx.actors
  end
  local rootId = ctx.scene.rootId
  if self.rootId and self.rootId ~= rootId then self:leave("map-changed", true) end
  self.rootId = rootId
  local api = self.api
  if type(api.observe) == "function" then
    self.observed = true
    local ok, why = pcall(api.observe, ctx)
    if not ok then self:removeAfterError(why); return ctx.actors end
  end
  if not self:isActive() then
    if self.owned then self:leave("inactive") end
    return ctx.actors
  end
  if self.release then return ctx.actors end
  self.owned, self.prepared = true, true
  self.session, self.mapId = ctx.session, ctx.session and ctx.session.map
  if type(api.prepare) ~= "function" then
    self:removeAfterError("missing renderer.prepare")
    return ctx.actors
  end
  local ok, result = pcall(api.prepare, ctx)
  if not ok then self:removeAfterError(result); return ctx.actors end
  if type(result) ~= "table" then return ctx.actors end
  self.claim = type(result.claim) == "table" and result.claim or nil
  if type(result.layerControls) == "table" then
    local merged = {}
    for key, value in pairs(ctx.controls) do merged[key] = value end
    for key, value in pairs(result.layerControls) do merged[key] = value end
    self.layerControls = merged
  end
  self.preparedActors = type(result.actors) == "table" and result.actors or ctx.actors
  return self.preparedActors
end

function Bridge:layerInput(raw)
  if not raw or not self.layerControls then return raw end
  return self.layerControls
end

function Bridge:applyClaim(host)
  if self.claim then host.claims:claim("KANTO_RUSH", self.claim) end
end

function Bridge:finish(controls, world, reason, sameField, dt)
  if not self.owned then return end
  if not controls then self:leave(reason or "tracking", true); return end
  if not sameField then self:leave("field", true); return end
  if world and self.prepared then self.stalled = nil; return end
  if reason and not transient[reason] then self:leave(reason); return end
  -- When XR skips projection or the field is building, hold the input lease
  -- without ticking the encounter. A stuck renderer must release it eventually.
  local delta = tonumber(dt) or 0
  self.stalled = (self.stalled or 0) + math.min(.1, math.max(1 / 240, delta))
  if self.stalled >= STALL_SECONDS - 1e-6 then self:leave("render-stalled", true) end
end

function Bridge:blockInput(controls)
  if self.owned then return true end
  if self.release and not held(controls) then self.release = false end
  return self.release == true
end

return Bridge
