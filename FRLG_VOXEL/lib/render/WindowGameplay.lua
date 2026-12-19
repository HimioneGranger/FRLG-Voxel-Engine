-- Field rendering only. The game continues to own NPCs, warps, input, clock and collision.
local V=...
local g,clock=love.graphics,love.timer.getTime
local P={}
local function read(n)return (assert(V.mod:read('assets/windowlab/'..n),n)) end
local function mod(n,...)return assert(load(read(n..'.lua'),'@windowlab/'..n..'.lua'))(...) end
-- The standalone engine has no local scene catalog. Keep the ordinary
-- wall and glass pass available without opening any room resources.
local found,index=pcall(V.mod.read,V.mod,'assets/windowlab/index.lua')
if not found or not index then
 local function idle() end
 return {warm=idle,prepare=idle,record=idle,draw=function() return 0 end,release=idle}
end
local byMap=mod('index')
local function log(s)print('[WindowGame022] '..s)end
local function fresh()
 return {count=0,prep=0,peak=0,wp=0,wm=0,scene=0,total=0,n=0,slow=0,doors=0,panes=0,room=0,upper=0,street=0,actors=0,calls=0,base=0,tri=0,gap=0,gaps=0}
end
local function report(a)
 local m=a.m
 if m.n==0 then return end
 log(string.format('map=%s frames=%d eyes=%d intervalN=%d gapsOver16.67ms=%d prepareSumMS=%.3f prepareMaxMS=%.3f sceneEyeSumMS=%.3f windowEyeSumMS=%.3f windowEyeMaxMS=%.3f renderEyeSumMS=%.3f eyeOver5.56ms=%d sceneCalls=%d sceneTris=%d windowCalls=%d doors=%d panes=%d roomEyes=%d upperEyes=%d streetEyes=%d actorSubmissions=%d',
 a.key,m.count,m.n,m.gap,m.gaps,m.prep,m.peak,m.scene,m.wp,m.wm,m.total,m.slow,m.base,m.tri,m.calls,m.doors,m.panes,m.room,m.upper,m.street,m.actors))
 a.m=fresh()
end
local function runtime()
 local A={g=g,M=mod('mat4'),Json=mod('Json'),read=read,mod=mod}
 local function slice()coroutine.yield()end
 A.slice=slice
 A.Json.slice=slice
 slice()
 A.sites=assert(A.Json.decode(read('catalog.json'),5000000))
 slice()
 mod('geo/Geo')(A)
 slice()
 local W=mod('Window',A)
 slice()
 local day=mod('assets/day')
 slice()
 A.rain=mod('Rain',A)
 return {A=A,W=W,day=day}
end
-- Desktop may first enter a town after a long walk. Compile window
-- programs once under initial loading cover, in separate coroutine slices.
-- If a map becomes ready early, its normal job continues this same work.
function P.warm(view)
 local a=view._windows
 if not a then a={m=fresh()};view._windows=a end
 if a.r or a.warmError or a.job then return end
 if not a.warming then
  a.warming=coroutine.create(runtime)
  a.warmTotal,a.warmPeak=0,0
 end
 local t=clock()
 repeat
  local ok,r=coroutine.resume(a.warming)
  local ms=(clock()-t)*1000
  if not ok then
   a.warmError=tostring(r);a.warming=nil
   log('desktop warm error '..a.warmError)
   return
  end
  if coroutine.status(a.warming)=='dead' then
   a.r=r;a.warming=nil
   log(string.format('desktop warm totalMS=%.2f peakMS=%.2f',a.warmTotal+ms,math.max(ms,a.warmPeak)))
   return
  end
  if ms>=.7 then a.warmTotal=a.warmTotal+ms;a.warmPeak=math.max(ms,a.warmPeak);return end
 until false
end
local function release(ctx)
 if not ctx then return end
 local r=ctx.r
 r.W.release(ctx)
 r.A.releaseBase(ctx.cachedTown)
 r.A.releaseBase(ctx.b)
end
local function create(a,entry)
 if not a.r then a.r=runtime() end
 local r=a.r
 local ctx={r=r,sites={},inside=entry.inside,showActors=true,before={},after={},env={},grade={mul={},add={}},sky={},head={},eye={},active={}}
 local s=r.A.sites[entry.ids[1]]
 ctx.site,ctx.room,ctx.town=s,s.room,s.town
 if ctx.inside then
  ctx.cachedTown=r.A.build(s.town)
  -- Reuse only the small wallpaper patch, never the lower-floor actor pass.
  if s.family>0 then ctx.b=r.A.build(s.room,true) end
 end
 local list={}
 for _,id in ipairs(entry.ids)do
  local item=r.A.sites[id]
  local p=item.paneAnchor or item.exterior
  local dx,dz=p.x-a.x,p.z-a.z
  local sx,sz=math.sin(a.yaw),-math.cos(a.yaw)
  local ahead=dx*sx+dz*sz
  local off=dx*sz-dz*sx
  local cost=dx*dx+dz*dz
  local rank=cost+6.5*off*off+48*off*off/(.35+cost)
  if ahead<0 or cost>64 then rank=rank+512 end
  list[#list+1]={s=item,d=rank}
 end
 table.sort(list,function(x,y)return x.d<y.d end)
 for _,q in ipairs(list)do
  local partial={inside=ctx.inside,room=ctx.room,town=ctx.town,sites={q.s},b=ctx.b}
  r.W.prepare(partial)
  ctx.upperBefore,ctx.upperAfter=partial.upperBefore,partial.upperAfter
  ctx.active[#ctx.active+1]=assert(partial.active[1])
  a.current=ctx
  coroutine.yield()
 end
end
local function weather(a,ctx,hour)
 local w=a.weather
 if not w and V.mod.find then
  local h=V.mod.find('the_world_weather_quest_lite_private')
  local ex=h and h.exports
  local lib=ex and ex.lib
  if lib and lib.require then
   local ok,state=pcall(lib.require,'WeatherState')
   if ok and state and state.channel then
    w=state;a.weather=w
    local success,storm=pcall(lib.require,'QuestStorm')
    if success and storm and storm.flash then a.storm=storm end
   end
  end
 end
 local wet,flash=0,0
 if w then
  if ctx.inside then
   if a.lastTown==ctx.town then wet=a.lastWet or 0
   elseif w.id=='STORM' or w.id=='RAIN_HEAVY' then wet=1
   elseif type(w.id)=='string' and w.id:find('RAIN',1,true) then wet=.68 end
  else
   wet=math.min(1,math.max(0,tonumber(w.channel('rain')) or 0))
   a.lastTown,a.lastWet=ctx.town,wet
  end
  if a.storm and wet>0 then flash=.35*math.min(1,math.max(0,tonumber(a.storm.flash()) or 0)) end
 end
 ctx.minute=(hour*60)%1440
 local tm=a.r.day[math.floor(ctx.minute)+1]
 local grade=ctx.grade
 for i=1,3 do
  grade.mul[i]=tm[i]*(1-wet*.31)+flash*(.71+.22*i)
  grade.add[i]=tm[i+3]+flash*(.068+.045*i)
  ctx.sky[i]=tm[i+6]*(1-.29*wet)+tm[17]*(.010+.005*i)+flash*(.9+.19*i)
 end
 ctx.env[1],ctx.env[2],ctx.env[3]=tm[17],wet,flash
 grade.shadowFade=1-tm[17]
end
local function prepare(view,key,x,y,z,yaw,dt,hour,gated)
 local a=view._windows
 if not a then a={m=fresh()};view._windows=a end
 local start=clock()
 if a.warming then P.warm(view);if a.warming then a.draw=false;return end end
 if a.key~=key then
  report(a)
  release(a.current)
  a.current,a.job,a.last,a.failed=nil,nil,nil,nil
  a.lastLive=nil;a.loadStart=start
  a.key=key;a.m=fresh();a.mapped=byMap[key]~=nil
  local entry=byMap[key]
  if entry then a.job=coroutine.create(function()create(a,entry)end) end
 end
 a.draw=false
 local m=a.m
 m.count=m.count+1
 if a.last then
  m.gap=m.gap+1
  if start-a.last>1.5/90 then m.gaps=m.gaps+1 end
 end
 a.last=start
 if not gated and not a.failed and byMap[key] then
  a.x,a.z,a.yaw=x,z,yaw
  if a.job then
   repeat
    local ok,why=coroutine.resume(a.job)
    if not ok then error(why)end
    if coroutine.status(a.job)=='dead' then a.job=nil;log('ready map='..key..' sites='..#a.current.active..string.format(' loadedMS=%.1f',1000*(clock()-a.loadStart)))end
   until not a.job or clock()-start>.00070
  end
  local ctx=a.current
  if ctx then
   ctx.t=start
   ctx.head[1],ctx.head[2],ctx.head[3]=x,y,z
   local best=a.r.W.update(ctx,ctx.head,yaw,dt or 0)
   local near,cost=nil,math.huge
   for _,d in ipairs(ctx.active)do
    if d.visible then
     local p=d.anchor
     local c=(x-p.x)^2+(z-p.z)^2
     if c<cost then near,cost=d,c end
    end
   end
   if best~=a.lastLive then
    a.lastLive=best
    if best then
     local p=best.anchor
     log(string.format('selected map=%s room=%s distance=%.2f side=%s readySites=%d loadPending=%s tris=%d actorLimit=%d',key,best.site.room,math.sqrt((p.x-x)^2+(p.z-z)^2),best.reverse and 'rear' or 'front',#ctx.active,tostring(a.job~=nil),best.room.tris,best.site.actorLimit))
    else log('selected map='..key..' room=none')end
   end
   if near then
    ctx.site=(best or near).site
    a.draw=true
    weather(a,ctx,hour or 12)
    a.r.W.refresh(ctx)
   end
  end
 end
 local elapsed=(clock()-start)*1000
 m.prep=m.prep+elapsed;m.peak=math.max(m.peak,elapsed)
 if m.count>=451 or (m.count==46 and m.n>0) then report(a) end
end
local function fail(a,err)
 if a and not a.failed then
  log('disabled map='..tostring(a.key)..' error='..tostring(err))
  a.failed=true;a.draw=false;a.job=nil
 end
end
function P.prepare(view,...)
 local ok,why=pcall(prepare,view,...)
 if not ok then fail(view._windows,why)end
end
function P.draw(view,vp,x,y,z)
 local a=view._windows
 if not a or not a.draw then return 0 end
 local c,m=a.current,a.m
 c.eye[1],c.eye[2],c.eye[3]=x,y,z
 local start=clock()
 g.push('all')
 local ok,s=pcall(a.r.W.draw,c,vp,c.eye)
 g.pop()
 if not ok then fail(a,s);return 0 end
 local elapsed=(clock()-start)*1000
 m.wp=m.wp+elapsed;m.wm=math.max(m.wm,elapsed)
 m.calls=m.calls+s.calls;m.doors=m.doors+s.doors;m.panes=m.panes+s.windows
 m.actors=m.actors+s.npc+(s.upperNPC or 0)
 if s.live then m.room=m.room+1 end
 if s.upperTris then m.upper=m.upper+1 end
 if s.panePath=='world' then m.street=m.street+1 end
 return s.calls
end
function P.record(view,start,scene)
 local a=view._windows
 if not a then return end
 local m=a.m
 local t=(clock()-start)*1000
 m.n=m.n+1;m.total=m.total+t;m.scene=m.scene+scene*1000
 m.base=m.base+(view.scene.frameCalls or 0);m.tri=m.tri+(view.scene.frameTris or 0)
 if t>1000/180 then m.slow=m.slow+1 end
end
function P.release(view)
 local a=view._windows
 if a then report(a);release(a.current);view._windows=nil end
end
return P
