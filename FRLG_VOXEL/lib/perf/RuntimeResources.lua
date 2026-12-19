-- One retained resource job per painted preparation frame. No save writes,
-- engine phase changes, spawned actors, or second loading screen.
local V=...
local R={};R.__index=R
R.JOBS=13
local function now() return love and love.timer and love.timer.getTime and love.timer.getTime() or os.clock() end
function R.new(log,game,selected)
  return setmetatable({log=log or function()end,game=game,selected=selected,index=1,attempts=0},R)
end
function R:_partyRequests()
  if self.requests then return self.requests end
  self.requests={}
  if self.selected~='continue' then return self.requests end
  -- Boot supplies a scalar-only snapshot of the already-loaded save.
  -- Never perform another SaveData.load/recovery/migration for warmup.
  local info=self.game and self.game.boot and self.game.boot.continueInfo
  local party=info and info.preparationParty
  if type(party)~='table' then
    self.log('Runtime resources: party snapshot unavailable before Continue; deferred to battle transition')
    return self.requests
  end
  local Pokemon=require('src.core.game3.pokemon')
  for i=1,math.min(6,#party) do
    local mon=party[i]
    if type(mon)=='table' and not (Pokemon.isEgg and Pokemon.isEgg(mon)) then
      local sp=Pokemon.speciesOf(mon);local dex=sp and Pokemon.national(sp)
      if dex and dex~=201 and dex~=327 and dex~=351 and dex~=386 then
        self.requests[#self.requests+1]={dex=dex,side='back',form=0,
          shiny=Pokemon.isShiny(mon)==true,
          gender=Pokemon.gender(sp,mon.personality)=='F' and 'female' or 'male'}
      end
    end
  end
  return self.requests
end
function R:_job()
  if self.index>=10 then
    if love.system.getOS()~='Android' then return true end
    if self.index>=12 then return V.require('quest/FieldScan').prepare(self.index-11) end
    if self.index==10 then
      -- Static map data only. No UI state, save, or destination selection.
      local extract=require('src.import.gba.region_map_extract')
      extract.ensureGenerated()
      require('src.ui.game3.region_map')
      return true
    end
    return V.require('render/Horizons').prepareStep()
  end
  if self.index==1 then return V.require('battle/BattleCards').prepareShaders() end
  if self.index==2 then
    local mod=V.mod.find('VR_INTERACTIONS_BACKPACK_LAB')
    local fn=mod and mod.exports and mod.exports.prepareRuntimeResources
    if type(fn)~='function' then return false,'backpack preparation unavailable' end
    return fn()
  end
  if self.index==3 then
    local compatibility=V.mod.exports and V.mod.exports.compatibility
    local lib=compatibility and compatibility.lib
    if not lib or type(lib.require)~='function' then return false,'VRITK preparation unavailable' end
    local fx=lib.require('compat/Gen3PartyActionFX')
    if not fx or type(fx.prepareAudio)~='function' then return false,'party audio preparation unavailable' end
    local done,_,_,why=fx.prepareAudio();return done,why
  end
  if self.index==4 then
    local requests=self:_partyRequests()
    if #requests==0 then return true end
    local done,_,_,info=V.require('battle/ImportedSprites').prepareStep(V,requests)
    return done,type(info)=='table' and info.error or nil
  end
  if self.index==5 then return V.require('battle/BattleCut').prepareShaders() end
  if self.index==6 then
    local mod=V.mod.find('FRLG_CATCH')
    local fn=mod and mod.exports and mod.exports.prepareRuntimeResources
    if type(fn)~='function' then return false,'catch preparation unavailable' end
    return fn()
  end
  local native=({[7]='ball_open',[8]='anim_pal',[9]='ui'})[self.index]
  return require('src.core.game3.battle.'..native).prepareShaders()
end
function R:step()
  if self.index>R.JOBS then return true,R.JOBS,R.JOBS end
  self.started=self.started or now();self.attempts=self.attempts+1
  local ok,done,why=pcall(self._job,self)
  local deferred=not ok or why~=nil or self.attempts>=(self.index==4 and 600 or 180) or now()-self.started>=15
  if deferred then
    self.log('Runtime resources job '..self.index..' deferred: '..tostring(not ok and done or why or 'bounded timeout'))
  end
  if done==true or deferred then self.index=self.index+1;self.started=nil;self.attempts=0 end
  return self.index>R.JOBS,self.index-1,R.JOBS
end
return R
