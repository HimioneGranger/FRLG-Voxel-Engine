-- Gen3 VR item ownership, physical containers and native tablet teaching.
-- Installed into the shared kit's module tables; no loose compatibility mod.
local Host=...
local State=Host.require('compat/PhysicalInventoryState')
local Visuals=Host.require('compat/PhysicalInventoryVisuals')
local M={};local live
function M.happy(mon)
 if not live then return end
 local V=live.V;local found=V.mod.find('wilds_of_hoenn');local ex=found and found.exports
 if not(ex and ex.followerInteraction and ex.enginePatch)then return end
 if ex.nativeProviderEnabled and ex.nativeProviderEnabled()~=true then return end
 local interaction=ex.followerInteraction
 if interaction:companionMon()~=mon then return end
 local untilAt=love.timer.getTime()+2.2
 if not live.happyRestore or live.happyInteraction~=interaction then
  if live.happyRestore then live.happyRestore()end
  local old=interaction.moodKind
  local fn=function(self,...)
   local current=old(self,...)
   if current then return current end
   if live and live.happyMon==self:companionMon()and love.timer.getTime()<live.happyUntil then return 'hearts'end
  end
  interaction.moodKind=fn;live.happyInteraction=interaction
  live.happyRestore=function()if interaction.moodKind==fn then interaction.moodKind=old end end
 end
 live.happyMon=mon;live.happyUntil=untilAt
 if ex.enginePatch.playCry then pcall(ex.enginePatch.playCry,mon.species)end
end
function M.status()return live and {active=true,aux=live.state.aux and live.state.aux.id,inserted=live.state.insert~=nil}or {active=false}end
local function copy(t)local o={};for k,v in pairs(t or {})do o[k]=v end;return o end
local function p(m,v)return {m[1]*v[1]+m[2]*v[2]+m[3]*v[3]+m[4],m[5]*v[1]+m[6]*v[2]+m[7]*v[3]+m[8],m[9]*v[1]+m[10]*v[2]+m[11]*v[3]+m[12]}end
function M.install(V)
 if live then return live.undo end
 local Mat=V.require('Gen2GearCompat').matrix(V.require('Mat4'));local Rig=V.require('VRRig');local Grip=V.require('PhysicalItemGrip')
 local Models=V.require('PhysicalItemModels');local modelCache={}
 local function itemModel(id)if modelCache[id]==nil then modelCache[id]=Models.build(id)or false end;return modelCache[id]or nil end
 local Contents=V.require('BackpackContents')
 local Controller=V.require('QuestBackpackControl');local View=V.require('BackpackItemsView')
 local Rows=Host.require('compat/Gen3ContentsCompat')
 local Runtime=require('src.core.game3.runtime');local Bag=require('src.core.game3.bag')
 local Items=require('src.core.game3.items_data');local Pokemon=require('src.core.game3.pokemon');local Map=require('src.core.game3.map')
 local G3=Host.require('Game3Capture');local clock=function()return love.timer.getTime()end
 local K={state=State.new(),mist={},restores={},auxContents={},V=V};live=K
 local function wrap(t,k,make)
  local old=t[k];if type(old)~='function'then return end
  local fn=make(old);t[k]=fn;K.restores[#K.restores+1]=function()if t[k]==fn then t[k]=old end end
 end
 local function session()return Runtime.getSession()end
 local function ready()return G3.fieldReady(Runtime._game)and not G3.worldBusy()end
 local function stock(h)
  local s=session();if not(s and s.bag)then return false end
  if State.kind(h.id)then
   local c=Items.CONTAINERS[h.id=='TM_CASE'and'TM_CASE'or'BERRY_POUCH']
   return c and Bag.has(s.bag,c.item,1)==true or false
  end
  return Bag.has(s.bag,h.itemId or h.id,1)==true
 end
 local function claim(side,stick)
  local e=V.mod.find('FRLG_VOXEL');local api=e and e.exports and e.exports.vrHost
  if api and api.input and api.input.claim then
   local mask={[side=='left'and'gripL'or'gripR']=true,[side=='left'and'triggerL'or'triggerR']=true}
   if stick then mask[side=='left'and'moveStick'or'lookStick']=true end
   api.input.claim('FRLG_VOXEL.physicalItems',mask)
  end
 end
 local function pulse(side,ok)
  V.require('InteractionHaptics').pulse(side,ok and .22 or .08,ok and .06 or .025)
 end
 local function reserve(base,auxOnly)
  local out=copy(base)
  if K.state.aux then out[K.state.aux.hand]=true end
  if not auxOnly and K.controller and K.controller.contents.held then out[K.controller.contents.held.hand]=true end
  return out
 end
 local rowMeta={}
 local tmRows
 local function matchesCase(slots)
  if not tmRows or #slots~=#tmRows then return false end
  for i=1,#slots do
   local slot=slots[i]
   if slot.id~=tmRows[i].itemId or (slot.qty or slot.count)~=tmRows[i].count then return false end
  end
  return true
 end
 local function rawRows(kind)
  local s=session();if not(s and s.bag)then return {}end
  local pocket=kind=='tm'and'TM_CASE'or'BERRY_POUCH'
  -- Native pocket order, including HMs-first. Bootstrap old bags once, then
  -- avoid native listPocket's full descriptions/ROM-text walk every VR frame.
  local slots=s.bag.pockets and s.bag.pockets[pocket]
  if not slots then slots=Bag.listPocket(s.bag,pocket)or {}end
  if kind=='tm' and matchesCase(slots) then return tmRows end
  local out={}
  for _,row in ipairs(slots)do if (tonumber(row.qty or row.count)or 0)>0 then
   local id=row.id;local meta=rowMeta[id]
   if not meta then
    local name=Items.displayName(id);local info=Items.info(id)
    local key=(info and info.key)or tostring(name):upper():gsub('[%s%-]+','_')
    if kind=='tm'then
     local move=Pokemon.moveName(Pokemon.moveFromTmItem(id))
     if move and move~=''then name=name..'  '..move end
    end
    meta={id=key,itemId=id,name=name,
     icon=kind=='tm'and'tm-normal'or tostring(name):lower():gsub(' ','-'),
     physicalKind=kind=='tm'and(Items.isHm(id)and'usb'or'sd')or'berry'};rowMeta[id]=meta
   end
   if kind=='tm' and not meta.code then
    meta.code=meta.name:match('^%S+') or meta.name
    meta.move=meta.name:match('^%S+%s+(.+)$') or ''
   end
   local record=copy(meta);record.count=row.qty or row.count;out[#out+1]=record
  end end
  if kind=='tm' then tmRows=out end
  return out
 end
 -- Read native slots in profile order. Never regroup by use or mutate the bag.
 local Use=require('src.core.game3.item_use')
 local HostItems=require('src.core.game3.items')
 local function container(id)
  for key,c in pairs(Items.CONTAINERS) do if c.item==id then return key end end
 end
 local function classify(id)
  local key=Items.pocketOf(id)
  if key~='ITEMS' then return key,container(id) and 'case' or 'bag' end
  local field=Items.fieldUseKind(id)
  if field=='repel' then return key,'repel' end
  if not Use.isFlute(id) and Use.needsPartyTarget(id) then
   local k=Items.medicineKind(id)
   if (field=='heal' or field=='status') and (k=='status' or k=='heal' or k=='full_restore') then
    return key,'follower'
   end
   return key,'party'
  end
  return key,'bag'
 end
 local cache={}
 local function same(s)
  local rows=cache.rows
  if not rows or cache.session~=s or cache.bag~=s.bag or not s.bag.pockets
     or #rows.pockets~=#Items.BAG_POCKET_ORDER then return false end
  for i,key in ipairs(Items.BAG_POCKET_ORDER) do
   local src=s.bag.pockets[key]
   local pocket=rows.pockets[i]
   if pocket.key~=key or (src and #src or 0)~=pocket.count then return false end
   for j=1,pocket.count do
    local r=rows[pocket.first+j-1]
    if r.itemId~=src[j].id or r.count~=src[j].qty then return false end
   end
  end
  return true
 end
 local function visibleStock(h)
  local s=session()
  local pockets=s and s.bag and s.bag.pockets
  local list=pockets and h.itemId and pockets[Items.pocketOf(h.itemId)]
  if list then
   for _,v in ipairs(list) do if v.id==h.itemId and v.qty>0 then return true end end
  end
  return false
 end
 local function entry(slot,key)
  local item=slot.id
  local name=Items.displayName(item)
  local info=Items.info(item)
  local id=container(item) or HostItems.resolveHostId(item) or (info and info.key)
     or name:gsub('é','e'):upper():gsub('[^%w]+','_')
  local _,action=classify(item)
  if id=='TM_CASE' then name='TM Case' elseif id=='BERRY_POUCH' then name='Berry Pouch' end
  return {id=id,itemId=item,pocketName=key,packAction=action,name=name,
   count=slot.qty,icon=Contents.iconFor(id)}
 end
 wrap(Rows,'snapshot',function(old)return function(bagRows)
  local s=session()
  if not (s and s.bag and type(bagRows)=='function') then return {},false end
  if same(s) then return cache.rows,true end
  if not s.bag.pockets then Bag.listPocket(s.bag,'ITEMS') end
  if not s.bag.pockets then return {},false end
  local out={pages={},pockets={},byKey={}}
  for index,key in ipairs(Items.BAG_POCKET_ORDER) do
   local first=#out+1
   for _,slot in ipairs(s.bag.pockets[key] or {}) do
    if slot.id and (tonumber(slot.qty) or 0)>0 then out[#out+1]=entry(slot,key) end
   end
   local n=#out-first+1
   local total=math.max(1,math.ceil(n/6))
   local pocket={key=key,first=first,count=n,firstPage=#out.pages+1,total=total}
   out.pockets[index]=pocket;out.byKey[key]=pocket
   for num=1,total do
    local start=(num-1)*6
    out.pages[#out.pages+1]={key=key,name=Items.POCKET_LABEL[key] or key,index=index,
     first=first+start,n=math.min(6,n-start),number=num,total=total}
   end
  end
  cache={rows=out,session=s,bag=s.bag}
  return out,true
 end end)
 wrap(Contents,'refresh',function(old)return function(self,game,bagHand,accessible,tracking)
  local held=self.held
  self.held=nil
  old(self,game,bagHand,accessible,tracking)
  -- A held prop outlives a stowed bag. Numeric identity survives reordering.
  if State.validHeld(held,tracking,visibleStock) then
   for _,row in ipairs(self.rows) do
    if row.itemId==held.itemId then
     held.count=row.count;self.held=held;break
    end
   end
  end
 end end)
 wrap(Contents,'grab',function(old)return function(self,slot,...)
  local ok=old(self,slot,...)
  if ok and self.held then
   local row=self:visible()[slot]
   self.held.itemId=row.itemId;self.held.packAction=row.packAction
   self.held.physicalKind=State.kind(self.held.id);self.held.open=false
  end
  return ok
 end end)
 -- Generic inventory actions use an input-step edge, never a draw callback.
 -- Follower sprays, berries and inserted media retain their own contact rules.
 local function observeUse(held,context,tracking)
  local action=held and held.packAction
  local hand=held and held.hand
  local desktop=context.controls and context.controls.desktop
  if not (action=='case' and desktop) and (action~='repel' and action~='party' and action~='bag') or not tracking[hand]
    or (context.reservedHands or {})[hand] or not ready() then
   K.press=nil;K.request=nil;return
  end
  if K.press~=held then K.press=held;K.armed=false;K.request=nil end
  local trigger=tonumber((context.controls or {})[hand=='left' and 'triggerL' or 'triggerR'])
  if not trigger or trigger~=trigger then K.press=nil;K.request=nil;return end
  if trigger<.35 then K.armed=true end
  if trigger>.75 and K.armed then
   K.armed=false
   K.request={held=held,desktop=desktop,session=session(),map=Map.current,at=clock()}
  end
 end
 local function feedback(hand,ok,message)
  pulse(hand,ok)
  if K.showBag then K.notice=message;K.noticeUntil=clock()+1.55;return end
  local mod=V.mod.find('FRLG_CATCH')
  local catching=mod and mod.exports and mod.exports.catching
  local hud=catching and catching.hud
  if hud and hud.showFeedback then hud:showFeedback(message,2) end
 end
 local function useStep()
  local request=K.request;K.request=nil
  if not request then return end
  local h=request.held
  local bag=K.controller and K.controller.contents
  local s=session()
  local age=clock()-request.at
  if not s or s~=request.session or s.map~=request.map or Map.current~=request.map
    or age<0 or age>.25 or not bag or bag.held~=h or K.press~=h or K.state.insert or K.state.aux
    or not ready() or not stock(h) then return end
  local pocket,action=classify(h.itemId)
  if action~=h.packAction then return end
  if action=='repel' then
   local ok=Use.useField(s,s.bag,h.itemId)
   if ok then
    K:spray(h)
    if K.context and K.context.controls and K.context.controls.desktop then
     K.finish={held=h,untilAt=clock()+.21}
    end
    bag:release(h.hand)
   end
   feedback(h.hand,ok,ok and (h.name..' used.') or 'Repel is still active.')
  elseif action=='party' and s.party and #s.party>0 then
   local menu=require('src.ui.game3.party_menu')
   if menu.isOpen and menu.isOpen() then return end
   -- The party menu validates targets, confirms special effects and pays
   -- the cost itself. Putting down the visual prop consumes no inventory.
   bag:release(h.hand)
   menu.show(s.party,s.moveOverlay,{session=s,bag=s.bag,item=h.itemId,mode='use'})
  elseif action=='case' and request.desktop and container(h.itemId)==h.id then
   local menu=h.id=='TM_CASE' and require('src.ui.game3.tm_case') or require('src.ui.game3.berry_pouch')
   if menu.isOpen() then return end
   bag:release(h.hand)
   menu.show(s,s.bag,{})
  elseif action=='bag' then
   local menu=require('src.ui.game3.bag_menu')
   if menu.isOpen() then return end
   bag:release(h.hand)
   menu.show(s.bag,{session=s,pocket=pocket})
   local list=menu.list()
   for i,v in ipairs(list) do
    if v.id==h.itemId then
     menu.cursor=i;menu.scroll=math.max(0,math.min(i-4,#list+1-6));break
    end
   end
  else
   feedback(h.hand,false,'Open BAG for this item.')
  end
 end
 function K:reset()
  cache={};K.finish=nil;K.notice=nil;K.showBag=nil;K.press=nil;K.request=nil;K.armed=false;K.auxLinked=false
  self.state:reset();self.auxContents.held=nil;self.tablet=nil;self.controller=nil;self.context=nil;self.mist={}
 end
 local function handRoot(context,side)
  local h=context.hands and context.hands[side]
  if not(h and h.tracked and h.pose)then return end
  return Mat.mul(context.worldFromLocal,Rig.poseMatrix(h.pose))
 end
 -- Measured with the fitted skinned glove. Centers in controller metres,
 -- label up, contacts forward. The pinch is across the short rear edge.
 local mediaFits={}
 local function cardFrame(side,kind)
  local fit=V.gloveFit
  local pair=mediaFits[side]
  if not pair or pair.fit~=fit or pair.rev~=(fit and fit.revision) then
   local sign=side=='left' and 1 or -1
   local correction=Mat.identity()
   if fit and fit.gripMatrix then
    -- Remove only the calibration used to measure the grip. Follow the
    -- player's saved glove rotation and translation on both hands.
    local inv=Mat.mul(Mat.rotateX(math.rad(70)),Mat.rotateY(sign*math.rad(5)))
    correction=Mat.mul(fit:gripMatrix(side,{0,0,.05},.90),inv)
   end
   pair={fit=fit,rev=fit and fit.revision,
    sd=Mat.mul(correction,Mat.translate(sign*.063,-.0231,-.062)),
    usb=Mat.mul(correction,Mat.translate(sign*.063,-.0271,-.064))}
   mediaFits[side]=pair
  end
  return pair[kind]
 end
 local function mediaPose(model,kind)
  -- Avoid a stale tablet pointing or supporting pose taking precedence.
  model.holding=false;model.pointing=false;model.closedFist=false
  model.thumbPose=nil;model.thumbGrip=nil;model.gripStyle=nil;model.miniCradle=nil
  model.gripRotationX=nil;model.gripRotationY=nil
  model.gloveShape=kind=='ready' and 'card_ready' or kind=='usb' and 'hm_pinch' or 'tm_pinch'
 end
 local function root(context,held)
  local h=handRoot(context,held.hand);if not h then return end
  local kind=held.physicalKind or State.kind(held.id)
  -- Rest the case on the supporting hand. Hold media at the short end.
  if kind=='tm_case' then return Mat.mul(h,Mat.translate(held.hand=='left' and .096 or -.096,.023,-.079)) end
  if kind=='sd' or kind=='usb' then return Mat.mul(h,cardFrame(held.hand,kind)) end
  if kind then return Mat.mul(h,Mat.translate(0,-.018,-.055))end
  local model=itemModel(held.id)
  return model and Grip.root(h,model,held.hand,K.controller and Grip.rotation(held.hand,K.controller.fits))or Mat.mul(h,Mat.translate(0,0,-.07))
 end
 -- Exactly the same shell transform used by QuestDeviceRenderer.
 local function tabletRoot(context)
  local t=K.tablet
  if not(t and t.mode=='tablet' and clock()-K.tabletAt<.25) then return end
  local holder=t.tabletSide or 'right'
  local h=handRoot(context,holder)
  local a=t.tabletAnchor
  if not (h and a) then return end
  local shell=Mat.mul(Mat.mul(Mat.mul(Mat.mul(h,Mat.translate(a[1],a[2],a[3])),Mat.rotateZ(t.tabletRotationZ or 0)),
   Mat.rotateX(t.tabletRotationX or 0)),Mat.rotateY(t.tabletRotationY or 0))
  return shell,holder
 end
 K.root=root;K.tabletRoot=tabletRoot
 -- Both hand configurations use the same reader-local coordinates.
 local function reader(context)
  local shell,holder=tabletRoot(context)
  if not shell then return end
  return holder=='left' and Mat.mul(shell,Mat.rotateY(math.pi)) or shell,holder
 end
 local function source(held)
  return held and Items.isTm(held.itemId) and held.physicalKind==(Items.isHm(held.itemId) and 'usb' or 'sd')
 end
 local function insertion(context,held)
  if not source(held) then return end
  local t,holder=reader(context)
  if not t or held.hand==holder then return end
  local h=root(context,held)
  if not h then return end
  local isUsb=held.physicalKind=='usb'
  local at=p(t,{-.121,.013,isUsb and .035 or -.035})
  local tip=p(h,{0,0,isUsb and -.036 or -.0315})
  local scale=math.sqrt(t[1]^2+t[5]^2+t[9]^2)
  local hs=math.sqrt(h[3]^2+h[7]^2+h[11]^2)
  if scale<1e-6 or hs<1e-6 then return end
  local alignment=(-h[3]*t[1]-h[7]*t[5]-h[11]*t[9])/(scale*hs)
  -- Keep the two 70 mm-spaced ports distinct. Tolerate wrist roll.
  -- Forgive small sideways errors, but wait until the tip reaches the lip.
  local gap=((at[1]-tip[1])*t[1]+(at[2]-tip[2])*t[5]+(at[3]-tip[3])*t[9])/(scale*scale)
  if alignment>.64 and gap<=.010 and State.near(tip,at,.024*scale)then return at end
 end
 K.insertion=insertion
 -- Horizontal moves one card, vertical moves one tray. A fresh flick
 -- wraps, sustained input stops at an end. Require centre on opening.
 local function caseScroll(held,rows,x,y,dt,locked)
  local nav=held.caseNav
  if not nav then nav={};held.caseNav=nav end
  local n=#rows
  local i=math.min(n,math.max(1,K.state.index.tm or 1))
  if nav.rows~=rows then
   nav.rows=rows
   if K.caseId and (not rows[i] or rows[i].itemId~=K.caseId) then
    for j=1,n do if rows[j].itemId==K.caseId then i=j;break end end
   end
   nav.column=nil;nav.direction=nil;nav.ready=false
  end
  x,y=tonumber(x) or 0,tonumber(y) or 0
  local ax,ay=math.abs(x),math.abs(y)
  local fresh=false
  local old=i
  if n<2 or locked or ax~=ax or ay~=ay then
   nav.ready=false;nav.direction=nil
  elseif math.max(ax,ay)<.30 then
   nav.ready=true;nav.direction=nil
  elseif nav.direction then
   local along=nav.tray and -y or x
   if along*nav.direction<.48 then
    nav.direction=nil
   else
    -- Do not replay missed repeats after a long frame.
    nav.age=nav.age+math.min(.075,math.max(0,dt or 0))
   end
  elseif nav.ready and math.max(ax,ay)>.65 then
   nav.tray=ay>ax
   nav.direction=(nav.tray and -y or x)>0 and 1 or -1
   nav.ready=false;nav.age=0;nav.nextAt=.34;fresh=true
  end
  if nav.direction and (fresh or nav.age>=nav.nextAt) then
   local pages=math.ceil(n/3)
   local limit=nav.tray and pages or n
   local current=nav.tray and math.ceil(i/3) or i
   local dest=current+nav.direction
   if not fresh and (dest<1 or dest>limit) then
    nav.direction=nil
   else
    dest=(dest-1)%limit+1
    if nav.tray then
     nav.column=nav.column or (i-1)%3+1
     i=math.min(n,3*(dest-1)+nav.column)
    else
     i=dest;nav.column=nil
    end
    if not fresh then
     nav.nextAt=nav.nextAt+(nav.age<.85 and .18 or nav.tray and .11 or .095)
    end
   end
  end
  K.state.index.tm=math.max(1,i)
  K.caseId=rows[i] and rows[i].itemId
  return rows[i],fresh and i~=old
 end

 wrap(Controller,'update',function(old)return function(self,context,...)
  K.controller=self;K.context=context
  local controls=context.controls or {};local tracking={};local edges={}
  K.previous=K.previous or {left=1,right=1}
  for _,side in ipairs({'left','right'})do
   local model=context.hands and context.hands[side] and context.hands[side].model
   if model and (model.gloveShape=='tm_pinch' or model.gloveShape=='hm_pinch' or model.gloveShape=='card_ready') then model.gloveShape=nil end
   tracking[side]=context.hands and context.hands[side]and context.hands[side].tracked==true
   local v=tonumber(controls[side=='left'and'gripL'or'gripR'])or 0
   edges[side]={press=v>=.65 and K.previous[side]<.65,release=v<=.35 and K.previous[side]>.35}
   K.previous[side]=tracking[side]and v or 1
  end
  local s=session()
  if K.session~=s or K.map~=(s and s.map)then K:reset();self.contents:reset('context_changed');K.session=s;K.map=s and s.map;rowMeta={};tmRows=nil;K.caseId=nil;K.state.index.tm=1;K.controller=self;K.context=context end
  if K.state.aux and not State.validHeld(K.state.aux,tracking,stock)then K.state.aux=nil end
  local ctx=copy(context);ctx.reservedHands=reserve(context.reservedHands)
  local scene=old(self,ctx,...)
  if not scene then K:reset();return end
  if K.auxContents.held==nil and K.auxLinked then K.state.aux=nil;K.auxLinked=false end
  local held=self.contents.held
  -- Grip release returns an unconsumed prop to storage, independent of bag state.
  if held and edges[held.hand].release then self.contents:release(held.hand);held=nil end
  local aux=K.state.aux
  if aux and edges[aux.hand].release then K.state.aux=nil;aux=nil end
  -- Transfer a card/berry to the newly free hand before taking out the tablet.
  if aux and not held then
   local other=aux.hand=='left'and'right'or'left';local h=handRoot(context,other);local ar=root(context,aux)
   if h and source(aux) then h=Mat.mul(h,cardFrame(other,aux.physicalKind)) end
   local scale=ar and math.sqrt(ar[1]^2+ar[5]^2+ar[9]^2)or 1
   if edges[other].press and not(context.reservedHands or {})[other]and h and ar and State.near(p(h,{0,0,0}),p(ar,{0,0,0}),.12*scale)then aux.hand=other;pulse(other,true)end
  end
  if held then
   local kind=held.physicalKind
   local trigger=controls[held.hand=='left'and'triggerL'or'triggerR']
   if not controls.desktop and kind=='tm_case'and K.state:squeeze(held.hand,trigger)then held.open=not held.open;held.caseNav=nil;pulse(held.hand,true)end
   local browse=not controls.desktop and (kind=='berry_pouch' or (kind=='tm_case' and held.open))
   claim(held.hand,browse)
   if browse then
    local list=rawRows(kind=='tm_case'and'tm'or'berry')
    local axis=controls[held.hand=='left'and'moveX'or'lookX']
    local row
    if kind=='tm_case' then
     local other=held.hand=='left' and 'right' or 'left'
     local fresh
     row,fresh=caseScroll(held,list,axis,controls[held.hand=='left' and 'moveY' or 'lookY'],context.dt,
        aux or edges[other].press or not tracking[held.hand])
     if fresh then pulse(held.hand,true) end
    else
     local step=K.state:flick(held.hand,axis)
     row=K.state:select('berry',list,step)
     if step then pulse(held.hand,true)end
    end
    scene.physicalSelection=row;scene.physicalRows=list
    local other=held.hand=='left'and'right'or'left'
    local hr=handRoot(context,other)
    local cr=root(context,held)
    local scale=cr and math.sqrt(cr[1]^2+cr[5]^2+cr[9]^2) or 1
    local machine=kind=='tm_case'
    scene.caseHover=nil
    if machine then
     scene.caseFirst=1+3*math.floor((K.state.index.tm-1)/3)
    end
    if row and not aux and other~=scene.state.hand and (machine or edges[other].press)
       and not(context.reservedHands or {})[other] and hr and cr then
     local pick
     if machine then
      -- Aim with the same point used to hold the media. The nearest
      -- occupied well wins. A gap in the tray cannot dispense a card.
      local best=(.055*scale)^2
      local near=false
      for slot=1,3 do
       local index=scene.caseFirst+slot-1
       local card=list[index]
       if card then
        local frame=cardFrame(other,card.physicalKind)
        local tip=p(hr,{frame[4],frame[8],frame[12]})
        local x,y,z=Visuals.caseSlot(slot,card==row,card.physicalKind)
        local at=p(cr,{x,y,z})
        local dx,dy,dz=tip[1]-at[1],tip[2]-at[2],tip[3]-at[3]
        local d=dx*dx+dy*dy+dz*dz
        local across=dx*cr[1]+dy*cr[5]+dz*cr[9]
        if d<(.095*scale)^2 then near=true end
        if d<best and math.abs(across)<=.029*scale*scale then
         pick=index;best=d
        end
       end
      end
      if not edges[other].press then
       scene.caseHover=pick
       local model=context.hands[other].model
       if near and model then mediaPose(model,'ready') end
       pick=nil
      end
      if pick then K.state.index.tm=pick;K.caseId=list[pick].itemId;held.caseNav.column=nil;scene.physicalSelection=list[pick] end
     elseif State.near(p(hr,{0,0,0}),p(cr,{0,.12,0}),.12*scale) then
      pick=K.state.index.berry
     end
     if pick then aux=State.take(list[pick],other,list[pick].physicalKind);K.state.aux=aux;pulse(other,true) end
    end
   end
   scene.itemHandRoot=handRoot(context,held.hand)
   scene.itemRoot=scene.itemHandRoot and Mat.mul(scene.itemHandRoot,Mat.mul(Mat.translate(0,0,-.07),Mat.rotateX(-math.pi/2)))
   if context.hands[held.hand].model then Grip.poseHand(context.hands[held.hand].model,held.id)end
  end
  if aux then
   claim(aux.hand,false);K.auxContents.held=aux;K.auxLinked=true
   scene.physicalMedicineContents=K.auxContents;scene.physicalMedicineRoot=root(context,aux)
   local model=context.hands[aux.hand].model
   if model then
    Grip.poseHand(model,aux.id)
    if source(aux) then mediaPose(model,aux.physicalKind) end
   end
   local dock=source(aux)and insertion(context,aux)
   if not dock then K.state.socketBlocked=false end
   if dock and ready()and not K.state.pending and not K.state.socketBlocked then
    K.state.socketBlocked=true;K.state.pending={held=aux,session=s,map=Map.current,at=clock()}
   end
  else K.auxContents.held=nil;K.auxLinked=false;K.state.socketBlocked=false end
  K.showBag=scene.state.itemsAccessible
  if K.notice and clock()<K.noticeUntil and not held then scene.packMessage=K.notice end
  if K.finish then
   local side=K.finish.held.hand
   if held or aux or not tracking[side] or clock()>=K.finish.untilAt or edges[side].release then
    K.finish=nil
   else
    scene.finishing=K.finish.held
    local h=context.hands[side]
    if h.model then Grip.poseHand(h.model,scene.finishing.id) end
   end
  end
  observeUse(held,context,tracking)
  scene.desktopPack=context.controls and context.controls.desktop
  scene.physicalKit=K;scene.physicalAux=aux;scene.physicalRoot=held and root(context,held)
  return scene
 end end)
 wrap(Controller,'invalidate',function(old)return function(self,...)K:reset();K.previous={left=1,right=1};return old(self,...)end end)
 -- Other hand systems receive both item reservations. Originals always see copies.
 for _,name in ipairs({'FishingRodComponent','FishingPlay','PouchView','KantoGearComponent'})do
  local ok,t=pcall(V.require,name)
  if ok and t then wrap(t,'update',function(old)return function(self,ctx,...)
   local c=copy(ctx);c.reservedHands=reserve(ctx and ctx.reservedHands);return old(self,c,...)
  end end)end
 end
 local Wear=V.require('QuestWearableInteraction')
 wrap(Wear,'update',function(old)return function(self,controls,hands,reserved,...)
  local scene=old(self,controls,hands,reserve(reserved),...)
  K.tablet=scene;K.tabletAt=clock();return scene
 end end)
 -- Prevent a held item from also auto-pointing/touching the tablet.
 local Belt=V.require('PartyBeltComponent')
 wrap(Belt,'update',function(old)return function(self,context,scene,pouch,reserved,...)
  return old(self,context,scene,pouch,reserve(reserved),...)
 end end)
 local function mesh(view,key,kind,open)
  view.physicalModels=view.physicalModels or {}
  local model=view.physicalModels[key]
  if not model then model=Visuals.build(kind,open);for _,part in ipairs(model.parts)do part.mesh=view:own(view.backend.mesh(part.vertices,part.indices))end;view.physicalModels[key]=model end
  return model
 end
 local function emit(view,out,model,at)
  for _,part in ipairs(model.parts)do out[#out+1]={mesh=part.mesh,model=at,material=part.material}end
 end
 local function billboard(at,context)
  local views=context and context.views;local pose=views and views[1]and views[1].pose
  local eye=pose and (pose.pos or pose.position)
  if not eye then return Mat.mul(at,Mat.rotateX(-math.pi/2))end
  eye=p(context.worldFromLocal,eye)
  local z={eye[1]-at[4],eye[2]-at[8],eye[3]-at[12]};local len=math.sqrt(z[1]^2+z[2]^2+z[3]^2)
  if len<1e-8 then return at end;for i=1,3 do z[i]=z[i]/len end
  local scale=math.sqrt(at[1]^2+at[5]^2+at[9]^2)
  local x={z[3],0,-z[1]};local xl=math.sqrt(x[1]^2+x[3]^2)
  if xl<1e-6 then x={1,0,0}else x={x[1]/xl,0,x[3]/xl}end
  local y={z[2]*x[3]-z[3]*x[2],z[3]*x[1]-z[1]*x[3],z[1]*x[2]-z[2]*x[1]}
  return {x[1]*scale,y[1]*scale,z[1]*scale,at[4],x[2]*scale,y[2]*scale,z[2]*scale,at[8],x[3]*scale,y[3]*scale,z[3]*scale,at[12],0,0,0,1}
 end
 local function quad(view,out,at,w,h,texture)
  out[#out+1]={mesh=view.mesh,model=Mat.mul(at,Mat.scale(w,h,1)),texture=texture,material={color={1,1,1,1}}}
 end
 local function drawHeld(view,out,held,at,context,slot)
  local kind=held.physicalKind
  if kind and kind~='berry'then
   emit(view,out,mesh(view,kind..tostring(held.open),kind,held.open),at)
   if kind=='sd'or kind=='usb'then quad(view,out,Mat.mul(at,Mat.mul(Mat.translate(0,kind=='usb' and .0072 or .004,.0005),Mat.rotateX(-math.pi/2))),.031,.016,view:label('media:'..(slot or 'hand'),held.name:match('^%S+') or held.name))end
  elseif kind=='berry'then
   quad(view,out,billboard(at,context),.075,.075,view:icon(held.icon)or view:label('fruit',held.name))
  else
   local model=view.models[held.id]
   if model==nil then model=itemModel(held.id)or false;view.models[held.id]=model;if model then for _,part in ipairs(model.parts)do part.mesh=view:own(view.backend.mesh(part.vertices,part.indices))end end end
   if model then
    for _,part in ipairs(model.parts)do out[#out+1]={mesh=part.mesh,model=at,material=part.material,texture=part.label and view:icon(held.icon)or nil}end
   else quad(view,out,Mat.mul(at,Mat.rotateX(-math.pi/2)),.075,.075,view:icon(held.icon)or view:label('held',held.name))end
  end
 end
 -- One cached lid texture for both eyes. Only redraw when the tray,
 -- selection or held item changes. Keep the three labels in slot order.
 local function caseLCD(view,rows,base,selected,carried)
  local e=view.caseLCD
  local g=love.graphics
  if not e then
   e={texture=view:own(g.newCanvas(512,256))}
   e.texture:setFilter('linear','linear')
   view.caseLCD=e
  end
  local inHand=carried and carried.itemId
  if rows==e.rows and e.base==base and e.selected==selected and e.inHand==inHand then return e.texture end
  g.push('all')
  local ok,why=pcall(function()
   g.setCanvas(e.texture);g.origin();g.setShader();g.setScissor();g.setDepthMode()
   g.setBlendMode('alpha');g.setFont(view.font)
   g.clear(.04,.095,.16,1)
   local function write(text,x,y,w,size)
    local scale=math.min(size,w/math.max(1,view.font:getWidth(text)))
    g.print(text,x,math.floor(y-view.font:getHeight()*scale/2),0,scale,scale)
   end
   local page=math.ceil(base/3)
   local count=math.max(1,math.ceil(#rows/3))
   g.setColor(.52,.85,1,1)
   write('TM CASE',18,24,155,1.25)
   if count>1 then
    local label='TRAY '..page..' / '..count
    local width=view.font:getWidth(label)
    write(label,492-width,24,230,1)
   end
   g.setColor(.20,.34,.46,1);g.rectangle('fill',16,46,480,5)
   g.setColor(1,.83,.22,1);g.rectangle('fill',16,46,math.ceil(480*page/count),5)
   if #rows==0 then write('Empty',196,150,150,1.6) end
   for slot=1,3 do
    local card=rows[base+slot-1]
    if card then
     local y=88+(slot-1)*65
     if card==selected then
      g.setColor(1,.83,.27,1);g.rectangle('fill',8,y-30,496,60,6,6)
      g.setColor(.055,.10,.16,1)
     else
      g.setColor(.60,.82,.97,1)
     end
     write(card.code,20,y,100,1.34)
     if card~=selected then g.setColor(.96,.98,1,1) end
     local carriedHere=inHand==card.itemId
     local qty=carriedHere and 'OUT' or card.physicalKind=='sd' and 'x'..card.count or ''
     write(card.move,134,y,qty~='' and 270 or 350,1.48)
     if qty~='' then write(qty,416,y,78,1.10) end
    end
   end
  end)
  g.pop()
  if not ok then error(why) end
  e.rows=rows;e.base=base;e.selected=selected;e.inHand=inHand
  return e.texture
 end
 local function drawCase(view,out,scene)
  local rows=scene.physicalRows or {}
  local base=scene.caseFirst or 1
  local selected=scene.physicalSelection
  local carried=scene.physicalAux
  for slot=1,3 do
   local card=rows[base+slot-1]
   if card then
    local active=selected==card
    local taken=carried and carried.itemId==card.itemId
    local x,y,z,angle=Visuals.caseSlot(slot,active,card.physicalKind)
    local cr=scene.physicalRoot
    if not taken then
     local holder=Mat.mul(cr,Mat.mul(Mat.translate(x,y,z),Mat.rotateX(angle)))
     drawHeld(view,out,card,holder,K.context,slot)
    end
    local hover=scene.caseHover==base+slot-1
    if active or hover then
     local marker=Mat.mul(cr,Mat.mul(Mat.translate(x,.0115,.050),Mat.rotateX(-math.pi/2)))
     out[#out+1]={mesh=view.mesh,model=Mat.mul(marker,Mat.scale(.030,.005,1)),material={color=hover and {.53,1,1,1} or {1,.83,.15,1}}}
    end
   end
  end
  local hinge=Mat.mul(scene.physicalRoot,Mat.translate(0,Visuals.seam,Visuals.hingeZ))
  local lid=Mat.mul(hinge,Mat.rotateX(Visuals.lidAngle))
  local screen=Mat.mul(lid,Mat.mul(Mat.translate(0,.001-Visuals.seam,-Visuals.hingeZ),Mat.rotateX(math.pi/2)))
  quad(view,out,screen,.15,.075,caseLCD(view,rows,base,selected,carried))
 end
 wrap(View,'packets',function(old)return function(view,scene)
  local held=scene.contents.held;scene.packCarried=held;scene.contents.held=nil
  local ok,out=pcall(old,view,scene);scene.contents.held=held;scene.packCarried=nil;if not ok then error(out)end
  local context=K.context;if not context then return out end
  if scene.finishing then
   local at=root(context,scene.finishing)
   if at then drawHeld(view,out,scene.finishing,at,context) end
  end
  if held and scene.physicalRoot then
   if held.physicalKind=='berry_pouch'
       and scene.physicalRows and #scene.physicalRows==0 then
    quad(view,out,billboard(Mat.mul(scene.physicalRoot,Mat.translate(0,.07,.065)),context),.16,.032,
     view:label('physical:empty','Empty'))
   end
   drawHeld(view,out,held,scene.physicalRoot,context)
   if held.physicalKind=='tm_case' and held.open then
    drawCase(view,out,scene)
   elseif scene.physicalSelection and not (scene.physicalAux and scene.physicalAux.itemId==scene.physicalSelection.itemId) then
    local row=scene.physicalSelection;local r=Mat.mul(scene.physicalRoot,Mat.translate(0,.12,0))
    quad(view,out,billboard(r,context),.075,.075,view:icon(row.icon))
    quad(view,out,billboard(Mat.mul(scene.physicalRoot,Mat.translate(0,.07,.065)),context),.20,.035,
     view:label('physical:selected',row.name..' x'..row.count))
   end
  end
  local aux=scene.physicalAux;if aux then local r=root(context,aux);if r then drawHeld(view,out,aux,r,context)end end
  local t=reader(context)
  if t then
   local ins=K.state.insert
   if ins and ins.session==session()then
    local card=ins.held;local z=card.physicalKind=='usb'and .035 or -.035
    emit(view,out,mesh(view,card.physicalKind,card.physicalKind),Mat.mul(t,Mat.mul(Mat.translate(-.132,.013,z),Mat.rotateY(-math.pi/2))))
   end
   emit(view,out,mesh(view,'ports','ports'),Mat.mul(t,Mat.translate(-.114,.013,0)))
   for _,v in ipairs({{-.035,'SD'},{.035,'USB'}})do
    quad(view,out,Mat.mul(t,Mat.mul(Mat.translate(-.114,.0201,v[1]),Mat.mul(Mat.rotateX(-math.pi/2),Mat.rotateZ(math.pi/2)))),.030,.009,view:label('port:'..v[2],v[2]))
   end
  end
  for i=#K.mist,1,-1 do
   local puff=K.mist[i];local age=clock()-puff.at
   if age>.48 then table.remove(K.mist,i)else
    if not view.physicalMistTexture then
     local data=love.image.newImageData(32,32)
     for y=0,31 do for x=0,31 do
      local rad=math.sqrt(((x-15.5)/16)^2+((y-15.5)/16)^2)
      data:setPixel(x,y,1,1,1,math.max(0,1-rad)^2)
     end end
     view.physicalMistTexture=view:own(love.graphics.newImage(data));data:release()
     view.physicalMistTexture:setFilter('linear','linear')
    end
    for j=1,24 do
     local f=(math.sin(j*127.1)*43758.5453)%1;local phase=(age-f*.14)/.34
     if phase>=0 and phase<=1 then
      local dist=(.025+.36*phase)*puff.scale
      local spread=(.008+.055*phase)*puff.scale;local ang=j*2.39996
      local radial=math.sqrt((math.sin(j*311.7)*96321.912)%1)
      local pos={}
      for k=1,3 do pos[k]=puff.point[k]+puff.direction[k]*dist end
      -- Spread around the nozzle direction, not around fixed screen axes.
      local d=puff.direction;local right={d[3],0,-d[1]};local rl=math.sqrt(right[1]^2+right[3]^2)
      if rl<.001 then right={1,0,0}else right={right[1]/rl,0,right[3]/rl}end
      local up={d[2]*right[3],d[3]*right[1]-d[1]*right[3],-d[2]*right[1]}
      for k=1,3 do pos[k]=pos[k]+(right[k]*math.cos(ang)+up[k]*math.sin(ang))*spread*radial end
      local radius=(.016+.027*phase)*puff.scale
      local at=Mat.mul(Mat.translate(pos[1],pos[2],pos[3]),Mat.scale(radius,radius,radius))
      out[#out+1]={mesh=view.mesh,model=billboard(at,context),texture=view.physicalMistTexture,material={color={.84,.93,1,.48*(1-phase)}},physicalMist=true}
     end
    end
   end
  end
  -- The existing backend writes opaque depth. Scope mist to read-only depth.
  if not view.physicalDrawWrapped then
   wrap(view.backend,'draw',function(draw)return function(packet,...)
    if not packet.physicalMist then return draw(packet,...)end
    local mode,write=love.graphics.getDepthMode();love.graphics.setDepthMode('lequal',false)
    local ok,why=pcall(draw,packet,...);love.graphics.setDepthMode(mode,write);if not ok then error(why)end
   end end)
   view.physicalDrawWrapped=true
   K.restores[#K.restores+1]=function()view.physicalDrawWrapped=false end
  end
  return out
 end end)
 function K:spray(held)
  if not(self.context and self.controller)then return end
  local model=itemModel(held.id);if not(model and model.nozzleDirection)then return end
  local at=root(self.context,held);if not at then return end
  local scale=math.sqrt(at[1]^2+at[5]^2+at[9]^2)
  local dir={-at[3]/scale,-at[7]/scale,-at[11]/scale}
  local def=Models.definitions[held.id];local size=def and def[3]or 1
  local tip=model.nozzleTip or (model.family=='canister'and{0,.026*size,-.048*size}or(model.family=='framed'and{0,.052*size,-.032*size}or{0,.059*size,-.047*size}))
  self.mist[#self.mist+1]={at=clock(),point=p(at,tip),direction=dir,scale=scale}
  if #self.mist>3 then table.remove(self.mist,1)end
 end
 function K:step()
  useStep()
  local token=self.state.pending;self.state.pending=nil
  if not token then return end
  if token.held~=self.state.aux or clock()-token.at>.25 or session()~=token.session or Map.current~=token.map
   or not ready()or not stock(token.held)or not self.context or not insertion(self.context,token.held)then return end
  local Menu=require('src.ui.game3.party_menu')
  local s=token.session;if not(s.party and #s.party>0)then pulse(token.held.hand,false);return end
  -- Native party menu owns compatibility, overwrite prompts, consumption and HM reuse.
  token.closed=false;self.state.insert=token;self.state.aux=nil;self.auxContents.held=nil;self.auxLinked=false
  local ok,why=pcall(Menu.show,s.party,s.moveOverlay,{session=s,bag=s.bag,item=token.held.itemId,mode='use',onClose=function()token.closed=true end})
  if not ok then self.state.insert=nil;self.state.aux=token.held
   if Host.mod.log then Host.mod.log:warn('Physical TM teaching unavailable: %s',tostring(why))end
  end
 end
 local remove=Host.mod.hooks:wrap('input.step',function(nextFn,game,dt)K:step();return nextFn(game,dt)end)
 -- A canceled teaching operation returns the same card, never a duplicated inventory item.
 wrap(Controller,'update',function(old)return function(self,context,...)
  local ins=K.state.insert
  if ins and ins.closed then
   K.state.insert=nil
   local h=context.hands and context.hands[ins.held.hand]
   local grip=tonumber((context.controls or {})[ins.held.hand=='left' and 'gripL' or 'gripR']) or 0
   if grip>.35 and session()==ins.session and Map.current==ins.map and stock(ins.held)and h and h.tracked and not self.contents.held and not K.state.aux then K.state.aux=ins.held end
  end
  return old(self,context,...)
 end end)
 function K.undo()
  K:reset();if K.happyRestore then K.happyRestore()end;if type(remove)=='function'then remove()end
  for i=#K.restores,1,-1 do K.restores[i]()end
  if live==K then live=nil end
 end
 return K.undo
end
function M.spray(held)if live then live:spray(held)end end
return M
