-- Save-linked, static RGB + depth cube. Render scene geometry only, never the display.
local V=...
local M=V.require('render/Mat4')
local D={};D.__index=D
-- Capture four colour samples per depth quad. Keep the original instance
-- count and accept old 112px saves without rewriting them.
local GRID=112
local N=GRID*2
local K='field_scan_v1/latest'
local LENGTH=N*N*6*4
local function unpackScan(data,key)
 if type(data)~='string' or (#data~=LENGTH+96 and #data~=GRID*GRID*24+96)
   or data:sub(33,96)~=key or love.data.hash('sha256',data:sub(33))~=data:sub(1,32) then return end
 return data:sub(97)
end
local function drop(t)
 if t and t.release then pcall(t.release,t) end
end
local function clean(t)
 if t then for _,v in pairs(t)do drop(v) end end
end
local function receipt(r)
 return type(r)=='table' and type(r.key)=='string' and #r.key==64 and r.key:match('^[0-9a-f]+$')
end
local function target(w,h,fmt)
 local v=love.graphics.newCanvas(w,h,{format=fmt,readable=true,msaa=0,dpiscale=1})
 v:setFilter('nearest','nearest');return v
end
local function guard(fn,...)
 local g=love.graphics
 g.push('all')
 local ok,res=pcall(fn,...)
 g.pop()
 if not ok then error(res,0) end
 return res
end
local function reset()
 local g=love.graphics
 g.origin();g.setScissor();g.setStencilTest();g.setColorMask(true,true,true,true)
 g.setShader();g.setColor(1,1,1,1);g.setMeshCullMode('none')
 g.setDepthMode('lequal',true);g.setBlendMode('replace','premultiplied')
end
local packShader=[[
#pragma language glsl3
uniform highp Image rangeTex;
vec4 effect(vec4 tint,Image img,vec2 uv,vec2 screen){
 highp float z=Texel(rangeTex,uv).r;
 highp float d=3.84/(48.0-z*47.92);
 float code=z>=0.999998?0.0:clamp((1.0+log2(d/0.08)*27.0)/255.0,1.0/255.0,1.0);
 return vec4(Texel(img,uv).rgb,code);
}
]]
-- Reconstruct each pixel as a depth-positioned surfel, with an independent
-- off-axis projection for each eye. Never move or rotate the viewer.
local vertex=[[
#pragma language glsl3
uniform highp mat4 uVP;
uniform highp Image snapshot;
uniform highp float elapsed;
uniform highp float edge;
uniform highp vec3 gate;
uniform highp float postcard;
varying vec3 pigment;
varying vec3 detail;
vec4 position(mat4 unused,vec4 v){
 detail=vec3(0.);
 // Direct texture coordinates across one quad preserve the full title image.
 if(postcard>.5){
  float open=smoothstep(0.,.8,elapsed);
  vec2 extent=mix(vec2(.60,.90),vec2(2.24,1.49),open);
  detail=vec3(v.xy,extent.x/extent.y/1.5);
  pigment=vec3(0.);
  return uVP*vec4(gate+vec3(v.xy*extent,0.),1.);
 }
 float id=float(love_InstanceID);
 float face=floor(id/(edge*edge));
 float k=id-face*(edge*edge);
 vec2 ij=vec2(mod(k,edge),floor(k/edge));
 vec2 uv=(ij+0.5)/edge;
 vec4 pixel=Texel(snapshot,(uv+vec2(mod(face,3.0),floor(face/3.0)))/vec2(3.,2.));
 float empty=1.-step(0.001,pixel.a);
 float depth=mix(0.128*exp2((floor(pixel.a*255.+.5)-1.)/27.),78.,empty);
 float noise=fract(52.982*fract(dot(ij+face,vec2(.06711056,.00583715))));
 vec2 base=(uv*2.-1.)*vec2(1.,-1.);
 float height=face<4.?base.y:(face<5.?1.:-1.);
 float t=elapsed*1.22-(height*.39+.39)-.23*noise;
 float fill=smoothstep(0.,.48,t);
 float scan=exp(-abs(t-.14)*11.);
 float rim=1.-step(.5,min(mod(ij.x,8.),mod(ij.y,8.)));
 float lum=dot(pixel.rgb,vec3(.24,.64,.12));
 vec3 ink=vec3(.055,.70,.88);
 vec3 echo=ink*(.12+.64*lum+.19*rim);
 vec3 body=mix(echo,pixel.rgb,fill*.91)+vec3(.38,1.,.96)*scan*.89;
 float sweep=1.-smoothstep(0.,.045,abs(fract(elapsed*.32-height*.4)-.5));
 body+=ink*sweep*.15;
 vec3 sky=vec3(.018,.045,.091)+vec3(.03,.11,.16)*(1.-abs(height))+
   ink*(.055*rim+.12*scan+.38*step(.997,noise));
 float textureWeight=(1.-empty)*fill*.94;
 detail=vec3((uv+v.xy*vec2(1.,-1.)*.499/edge+vec2(mod(face,3.),floor(face/3.)))/vec2(3.,2.),textureWeight);
 pigment=mix(body,sky,empty)-pixel.rgb*(1.-empty)*fill*.91;
 float size=mix(.67,1.025,fill)+.12*scan;
 vec3 r=vec3(base+v.xy*mix(size,1.02,empty)/edge,-1.);
 vec3 dir=face<1.?r:face<2.?vec3(-r.z,r.y,r.x):face<3.?vec3(-r.x,r.y,-r.z):
          face<4.?vec3(r.z,r.y,-r.x):face<5.?vec3(r.x,-r.z,r.y):vec3(r.x,r.z,-r.y);
 // Continue's pulled ellipse stays fixed in tracking space. Expand the
 // aperture, never the player's pose. Older saves retain the title image.
 if(gate.z<-.01){
  float open=smoothstep(0.,.8,elapsed);
  vec2 offset=dir.xy*(-gate.z/max(.01,-dir.z))-gate.xy;
  float dist=min(10.,length(offset/vec2(.60,.90)));
  float radius=1.+9.5*open*open;
  float band=abs(dist-radius);
  float reveal=1.-smoothstep(radius,radius+.07,dist);
  detail.z*=reveal;
  pigment=mix(vec3(.012,.029,.062),pigment,reveal)
      +ink*(1.-smoothstep(.02,.125,band))*(1.-open);
 }
 return uVP*vec4(dir*depth,1.);
}
]]
local fragment=[[
#pragma language glsl3
varying vec3 pigment;
varying vec3 detail;
uniform highp Image snapshot;
uniform highp float postcard;
vec4 effect(vec4 tint,Image tex,vec2 uv,vec2 pos){
 if(postcard>.5){
  float radius=length(detail.xy);
  if(radius>1.) discard;
  vec3 color=Texel(snapshot,.5+detail.xy*vec2(.5*detail.z,-.5)).rgb;
  return vec4(color+vec3(.055,.7,.88)*smoothstep(.97,1.,radius),1.);
 }
 return vec4(pigment+Texel(snapshot,detail.xy).rgb*detail.z,1.);
}
]]
-- Compile once during the existing preparation work. Do not retain eye images
-- or depth attachments in the long-lived shader objects.
local programs={}
function D.prepare(index)
 if not programs.blank then programs.blank=target(1,1,'rgba8') end
 if not programs[index] then
  if index==1 then programs[1]=love.graphics.newShader(packShader)
  else programs[2]=love.graphics.newShader(fragment,vertex) end
 end
 return true
end
local quarter=math.pi*.5
local angles={M.identity(),M.rotY(quarter),M.rotY(quarter*2),M.rotY(-quarter),M.rotX(-quarter),M.rotX(quarter)}
local project=M.flipY(M.perspective(quarter,1,.08,48))
function D.new(storage,log)
 return setmetatable({storage=storage,log=log},D)
end
function D:cancel()
 if self.job then
  if programs[1] then pcall(programs[1].send,programs[1],'rangeTex',programs.blank) end
  clean(self.job.gpu);self.job=nil
 end
end
function D:finish()
 if self.portal then drop(self.portal.image);self.portal=nil end
 if self.view then
  if programs[2] then pcall(programs[2].send,programs[2],'snapshot',programs.blank) end
  clean(self.view.gpu);self.view=nil
 end
end
function D:reset()self:cancel();self:finish();self.waiting=nil end
function D:arm(event,r,last)
 self:cancel()
 local key=receipt(event.previewReceipt)
 local game=event.game
 if not (key and game and game.session and r and r.scene and last and last.eye and
   last.game==game and last.session==game.session and last.map==game.session.map and
   last.map==r.scene.rootId and r.view.prepared and r.camera.mode=='first') then return end
 local p=last.eye.pose
 local x,y,z=r.camera:eyeWorld(p)
 local a=r.camera:worldLookYaw(p)
 self.job={key=key,game=game,session=game.session,map=last.map,scene=r.scene,
   x=x,y=y,z=z,yaw=a,gpu={},step=0}
end
local function capture(j)
 local g,t=love.graphics,j.gpu
 reset()
 if j.step==1 then
  D.prepare(1)
  t.depth=target(N,N,'depth24')
  t.color=target(N,N,'rgba8')
  t.sheet=target(N*3,N*2,'rgba8')
  return
 end
 local face=j.step-1
 local vp=M.chain(project,angles[face],M.rotY(-j.yaw),M.translate(-j.x,-j.y,-j.z))
 local env={camX=j.x,camZ=j.z,camY=j.y,eye={j.x,j.y,j.z},roomMode='first',
  far=48,vp=vp,light={sun={.2,.8,.5},fill={0,1,0},terms={.8,.2,0,0}},
  fog={37,48,1},fogColor={.08,.22,.31},shadows=false}
 g.setCanvas({t.color,depthstencil=t.depth});g.clear(0,0,0,1,true,true)
 assert(j.scene:draw(env))
 g.setCanvas(t.sheet);g.origin();programs[1]:send('rangeTex',t.depth)
 g.setShader(programs[1]);g.setDepthMode()
 g.setBlendMode('replace','premultiplied')
 g.draw(t.color,((face-1)%3)*N,math.floor((face-1)/3)*N)
end
function D:tick(game,r)
 local j=self.job
 if not j then return end
 if game~=j.game or game.session~=j.session or game.session.map~=j.map or not r or
    j.scene~=r.scene or r.scene.rootId~=j.map or game.phase~='field' then return self:cancel() end
 j.step=j.step+1
 if j.step<=7 then return guard(capture,j) end
 if j.step==8 then
  local raw=j.gpu.sheet:newImageData()
  j.bytes=raw:getString();drop(raw);assert(#j.bytes==LENGTH)
  programs[1]:send('rangeTex',programs.blank)
  clean(j.gpu);j.gpu=nil;return
 end
 local bytes=j.key..j.bytes
 assert(self.storage:writeBytes(game,K,love.data.hash('sha256',bytes)..bytes)==true)
 self:cancel();self.log('[FieldScan] saved six faces')
end
local function copyImage(image)
 local g=love.graphics
 reset()
 local w,h=image:getDimensions()
 local c=target(w,h,'rgba8')
 g.setCanvas(c);g.setDepthMode();g.draw(image)
 return c
end
function D:pull(boot,image,renderer)
 self:reset()
 local key=receipt(boot.continueInfo and boot.continueInfo.previewIdentity)
 if not (key and image and renderer.origin) then return end
 self.portal={key=key,selected=boot.previewGame,origin=renderer.origin,
  yaw=renderer.yaw or 0,image=guard(copyImage,image)}
end
function D:resume(e)
 -- Park the same view during Quest Log. Never draw a scan over the recap
 -- or read the live storage scope until the real session is ready.
 if e.game and e.game.phase=='quest_log' and self.view and self.portal
    and self.view.game==e.game and self.portal.key==receipt(e.previewReceipt) then
  self.waiting=e;self.view.parked=true
  self.log('[FieldScan] recap started')
  return
 end
 if self.view and self.portal and e.game and e.game.phase=='field' and e.game==self.view.game
  and e.save and e.game.session==e.save and self.portal.key==receipt(e.previewReceipt) then
  self.view.session=e.save;self.view.map=e.save.map
  if self.view.parked then
   self.view.parked=nil;self.waiting=nil
   self.view.nextLabel=nil
   self.log('[FieldScan] recap ended, reusing scan')
  end
  drop(self.portal.image);self.portal=nil
  return
 end
 self:reset()
 local game=e.game
 local key=receipt(e.previewReceipt)
 if not (key and game and e.save and e.save==game.session) then return end
 -- Quest Log playback precedes the creation of the live storage scope.
 if game.phase=='quest_log' then self.waiting=e;return end
 if game.phase~='field' then return end
 local pixels=unpackScan(self.storage:readBytes(game,K),key)
 if pixels then self.view={game=game,session=e.save,map=e.save.map,gpu={},pixels=pixels} end
end
-- A tracking-space readout. The same canvas feeds both eyes. No synthetic
-- countdown: use actual resource counts, pending map jobs and the warm stage.
local labelVertex=[[
#pragma language glsl3
uniform highp mat4 labelVP;
vec4 position(mat4 unused,vec4 v){
 vec2 xy=vec2(v.x/640.-.5,.5-v.y/128.);
 return labelVP*vec4(xy.x*1.56,-.71+xy.y*.312,-2.18,1.);
}
]]
local function status(s,boot,ld,o)
 local g,t=love.graphics,s.gpu
 if not t.label then
  t.label=target(640,128,'rgba8')
  t.label:setFilter('linear','linear')
  t.font=g.newFont(32)
  t.hint=g.newFont(24)
  t.project=g.newShader(labelVertex)
 end
 local title,hint,progress
 if boot then
  if boot.done then title='Opening save'
  elseif boot.finished then title='Ready';hint='Release buttons to continue'
  else
   title='Preparing resources'
   progress=boot.scanProgress
   if progress then hint='Press B to skip preparation' end
  end
 elseif ld and ld.stage=='warm' then title='Preparing the first view'
 elseif o and o.rootReady and (o.due or 0)>0 then title='Loading nearby areas'
 else title='Restoring the map' end
 if not hint and not boot and o and (o.due or 0)>0 then
  hint=string.format('%d area%s remaining',o.due,o.due==1 and '' or 's')
 end
 local tick=math.floor(love.timer.getTime()*15)
 if s.nextLabel==tick and title==s.title and s.hint==hint then return end
 s.nextLabel,s.title,s.hint=tick,title,hint
 g.setCanvas(t.label);g.setDepthMode();g.setShader();g.setBlendMode('alpha')
 g.clear(0,0,0,0)
 g.setColor(.018,.065,.103,.94);g.rectangle('fill',0,0,640,128,24,24)
 g.setColor(.94,1,1,1);g.setFont(t.font)
 if progress then title=title..'   '..math.floor(progress*100)..'%' end
 g.printf(title,0,hint and 12 or 29,640,'center')
 if hint then
  g.setFont(t.hint);g.setColor(.64,.87,.98,1);g.printf(hint,0,55,640,'center')
 end
 g.setColor(.10,.24,.32,1);g.rectangle('fill',32,98,576,8,4,4)
 g.setColor(.19,.94,.89,1)
 if progress then g.rectangle('fill',32,98,576*progress,8,4,4)
 else g.rectangle('fill',32+232*(1.-math.cos(tick*.20)),98,112,8,4,4) end
 g.setColor(1,1,1,1)
end
local function draw(s,eyes,boot,ld,o)
 local g,t=love.graphics,s.gpu
 reset()
 if not t.tile then
  D.prepare(2)
  if not t.image then
  local side=#s.pixels==LENGTH and N or GRID
  local pixels=love.image.newImageData(3*side,2*side,'rgba8',s.pixels)
  t.image=g.newImage(pixels);drop(pixels);s.pixels=nil
  end
  t.image:setFilter('nearest','nearest')
  programs[2]:send('snapshot',t.image);programs[2]:send('edge',GRID)
  t.tile=g.newMesh({{'VertexPosition','float',2}},{{-1,-1},{1,-1},{-1,1},{1,1}},'strip','static')
  s.out={}
  local a,b=eyes[1].pose,eyes[2].pose
  s.base=M.rotY(s.anchor and s.anchor.yaw or M.quatYaw(a.quat))
  s.center={}
  for i=1,3 do s.center[i]=(a.pos[i]+b.pos[i])*.5 end
  local gate={0,0,0}
  if s.anchor then
   local o=s.anchor.origin
   local x,y,z=M.transformPoint(M.transpose(s.base),o[1]-s.center[1],o[2]-s.center[2],o[3]-s.center[3])
   gate={x-.85,y+1.42,math.min(-.1,z-2.9)}
  end
  programs[2]:send('gate',gate)
  programs[2]:send('postcard',s.flat and 1 or 0)
  s.started=love.timer.getTime()
 end
 status(s,boot,ld,o)
 programs[2]:send('elapsed',love.timer.getTime()-s.started)
 for i=1,2 do
  local e=eyes[i]
  local f,p=e.fov,e.pose.pos
  local q=e.pose.quat
  local proj=M.flipY(M.fovProjection(f.angleLeft,f.angleRight,f.angleUp,f.angleDown,.04,160))
  local vp=M.chain(proj,M.transpose(M.fromQuat(q[1],q[2],q[3],q[4])),
    M.translate(s.center[1]-p[1],s.center[2]-p[2],s.center[3]-p[3]),s.base)
  programs[2]:send('uVP','row',vp)
  if not t[i] then
   local scale=math.min(1,1280/math.max(e.w,e.h))
   t[i]=target(math.max(1,math.floor(e.w*scale)),math.max(1,math.floor(e.h*scale)),'rgba8')
   s.out[i]=t[i]
  end
  g.setCanvas({t[i],depth=true});g.clear(.012,.029,.062,1,true,true)
  g.setShader(programs[2])
  g.setDepthMode('lequal',true);g.setBlendMode('replace','premultiplied')
  g.drawInstanced(t.tile,s.flat and 1 or 6*GRID*GRID)
  g.setDepthMode();g.setBlendMode('alpha','premultiplied')
  t.project:send('labelVP','row',vp)
  g.setShader(t.project);g.draw(t.label)
 end
 return s.out
end
function D:boot(game,eyes,boot)
 local p=self.portal
 if not p then return end
 if not self.view then
  local ok,data=pcall(function()return self.storage:selected(p.selected):readBytes(K)end)
  local s={game=game,gpu={},anchor=p}
  s.pixels=ok and unpackScan(data,p.key)
  if not s.pixels then
   s.flat=true;s.gpu.image=p.image;p.image=nil
  end
  self.view=s
  self.log('[FieldScan] Continue portal '..(s.flat and 'preview' or 'depth'))
 end
 local ok,out=pcall(guard,draw,self.view,eyes,boot)
 if ok then return out end
 self:finish();self.log('[FieldScan] portal fallback '..tostring(out))
end
function D:draw(game,eyes,ld,o)
 local s=self.view
 if not s or s.parked or not s.session or game.phase~='field' then return end
 if game~=s.game or s.session~=game.session or s.map~=s.session.map then return self:finish() end
 local ok,canvases=pcall(guard,draw,s,eyes,nil,ld,o)
 if not ok then self:finish();self.log('[FieldScan] panel fallback '..tostring(canvases));return end
 return canvases
end
return D

