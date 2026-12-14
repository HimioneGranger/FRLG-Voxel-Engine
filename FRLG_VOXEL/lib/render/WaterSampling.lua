-- Atlas-safe minification for native open-water tiles. Terrain stays in
-- its original mesh/height; selected tiles get their own isolated mip chains.
-- Atlas-wide mipmaps would blend roofs/shore art into neighbouring tiles.
local V=...
local M={smoothFog=true,secondarySampling=true}
local tiles={}
-- Identity is only needed to spot replacement atlases within a render frame.
local sources=setmetatable({},{__mode='kv'})
local masks=setmetatable({},{__mode='k'})
local states=setmetatable({},{__mode='k'})
-- Native border donors measured at Water Labyrinth, Tanoby and Kanto coasts.
-- Root maps may choose another dominant tile; both sides need one sampler.
local borderDonors={
 ['general__rom_082d5064']={0,224},
 ['general__rom_082d507c']={160,208},
 ['general__rom_082d4b3c']={16,240},
 ['pallet_outdoor']={96,80},
 ['general__rom_082d4b6c']={80,144},
}
local glsl=[[
#ifdef PIXEL
uniform float u_nativeWaterOn;
uniform float u_nativeWaterCoast;
uniform float u_coastalSea;
uniform float u_waterSmooth;
uniform Image u_nativeWaterMask;
uniform float u_nativeWaterY;
uniform vec4 u_nativeWaterRect;
uniform Image u_nativeWaterTile;
uniform float u_nativeWaterBorderOn;
uniform vec4 u_nativeWaterBorderRect;
uniform Image u_nativeWaterBorderTile;
bool coastalWaterPixel(vec2 uv) {
 return u_nativeWaterOn>0.5 && u_nativeWaterCoast>0.5 && v_up>0.99 && abs(v_y-u_nativeWaterY)<0.015 && TEX_HI(u_nativeWaterMask,uv).r>0.5;
}
// Native coastal water and the existing sea fan must use one optical curve.
// Land, walls and horizon artwork keep their original fog path.
// Homogeneous maritime attenuation, using the same distance scale as the
// accepted coastal atmosphere. Normalization reaches the directional sky at
// the physical sea extent; there is no separate knee at the terrain cutoff.
highp float waterOptical(highp float d, highp float nearDistance,
                         highp float endDistance) {
 highp float span=380.0-nearDistance;
 highp float travel=clamp(d-nearDistance,0.0,span);
 highp float lengthScale=max(2.0*endDistance,1.0);
 return (1.0-exp(-travel/lengthScale))/(1.0-exp(-span/lengthScale));
}
// A shared smooth optical curve for native coastal water and the sea fan.
// The terrain/horizon paths and live fog anchors/colors remain unchanged.
highp float coastalWaterFog() {
 highp float d=length(v_darkXZ-u_radialFog.xy)*u_radialFog.z+u_radialFog.w;
 highp float nearRun=max(u_fog.y-u_fog.x,.001);
 highp float farRun=max(380.0-u_fog.y,.001);
 highp float original=.8*clamp((d-u_fog.x)/nearRun,0.0,1.0)
                     +.2*clamp((d-u_fog.y)/farRun,0.0,1.0);
 if(u_waterSmooth<.5 || u_fog.y<=u_fog.x || u_fog.y>=380.0)return original;
 return waterOptical(d,u_fog.x,u_fog.y);
}
vec4 nativeWaterSample(Image atlas,vec2 uv) {
 vec4 original=TEX_HI(atlas,uv);
 if(u_nativeWaterOn<0.5)return original;
 vec2 localUV=(uv-u_nativeWaterRect.xy)/(u_nativeWaterRect.zw-u_nativeWaterRect.xy);
 // Evaluate the filtered fetch before the per-fragment rectangle test so
 // adjacent fragments have valid derivatives at atlas-cell boundaries.
 vec4 filtered=TEX_HI(u_nativeWaterTile,localUV);
 vec2 borderUV=vec2(-1.0);
 vec4 borderFiltered=original;
 // This branch is uniform for the draw. Fetch before either per-fragment
 // rectangle test, preserving derivatives across neighbouring atlas cells.
 if(u_nativeWaterBorderOn>0.5) {
  borderUV=(uv-u_nativeWaterBorderRect.xy)/(u_nativeWaterBorderRect.zw-u_nativeWaterBorderRect.xy);
  borderFiltered=TEX_HI(u_nativeWaterBorderTile,borderUV);
 }
 if(v_up>0.99 && all(greaterThanEqual(localUV,vec2(0.0))) && all(lessThanEqual(localUV,vec2(1.0))))return filtered;
 if(u_nativeWaterBorderOn>0.5 && v_up>0.99 && all(greaterThanEqual(borderUV,vec2(0.0))) && all(lessThanEqual(borderUV,vec2(1.0))))return borderFiltered;
 return original;
}
#endif
]]
function M.decorate(source)
 local needle='vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc)\n{'
 local a,b=assert(source:find(needle,1,true))
 source=source:sub(1,a-1)..glsl..source:sub(a)
 source=source:gsub('highp float frFogAmount=fogAmount%(%)%;', 'bool frCoastalWater=u_coastalSea>0.5 || coastalWaterPixel(v_uv);\n  highp float frFogAmount=frCoastalWater ? coastalWaterFog() : fogAmount();')
 source=source:gsub('if%(u_fogTerminal.z>0.5%)fogTerminalCoverage', 'if(u_fogTerminal.z>0.5 && !frCoastalWater)fogTerminalCoverage')
 local from='mediump vec4 c = TEX_HI(tex, v_uv) * color;'
 local x,y=assert(source:find(from,1,true))
 return source:sub(1,x-1)..'mediump vec4 c = nativeWaterSample(tex, v_uv) * color;'..source:sub(y+1)
end
local function borderOn(shader,s,value)
 if s.borderOn~=value then shader:send('u_nativeWaterBorderOn',value);s.borderOn=value end
end
local function on(shader,value)
 local s=states[shader];if not s then s={};states[shader]=s end
 if s.on~=value then shader:send('u_nativeWaterOn',value);s.on=value end
 -- Every missing/invalid/disabled record explicitly clears the secondary
 -- sampler flag; it must not survive a coast -> land/Sea/Sky transition.
 if value==0 then borderOn(shader,s,0)end
 return s
end
local function nativeTile(pair,src,x,y,w,h,frame)
 local key=pair..':'..x..','..y
 local t=tiles[key]
 if not t then
  local data=love.image.newImageData(16,16,'rgba8');data:paste(src,0,0,x,y,16,16)
  local image=love.graphics.newImage(data,{mipmaps=true})
  image:setFilter('linear','nearest',math.min(4,love.graphics.getSystemLimits().textureanisotropy or 1))
  image:setMipmapFilter('linear',0);image:setWrap('repeat','repeat')
  t={data=data,image=image,frame=frame,pixels=data:getString()};tiles[key]=t
  sources[t]=src
 end
 if t.frame~=frame or sources[t]~=src then
  -- The atlas can change through animation, palette edits or replacement.
  -- Compare the actual 16x16 donor, including alpha, before uploading mipmaps.
  t.data:paste(src,0,0,x,y,16,16)
  local pixels=t.data:getString()
  if pixels~=t.pixels then
   t.image:replacePixels(t.data)
   t.pixels=pixels
  end
  t.frame,sources[t]=frame,src
 end
 if t.w~=w or t.h~=h then
  t.w,t.h=w,h
  t.rect={x/w,y/h,(x+16)/w,(y+16)/h}
 end
 return t
end
function M.bind(shader,env,rec)
 if not shader:hasUniform('u_nativeWaterOn')then return end
 local state=states[shader];if not state then state={};states[shader]=state end
 local sea=env and env.coastalSea and 1 or 0
 if state.sea~=sea then shader:send('u_coastalSea',sea);state.sea=sea end
 local smooth=M.smoothFog and 1 or 0
 if state.smooth~=smooth then shader:send('u_waterSmooth',smooth);state.smooth=smooth end
 if not(rec and rec.water and rec.water.seaPx and rec.pair) or V.mod.options:get('contextual_horizons')==false then on(shader,0);return end
 local NT=require('src.core.game3.tileset_native');local ts=NT._pairs and NT._pairs[rec.pair]
 local src=ts and ts.imageData;local px=rec.water.seaPx
 if not src then on(shader,0);return end
 local w,h=src:getDimensions();local x,y=px[1],px[2]
 if x<0 or y<0 or x+16>w or y+16>h then on(shader,0);return end
 local frame=env.frame or love.timer.getTime()
 local t=nativeTile(rec.pair,src,x,y,w,h,frame)
 local s=on(shader,1)
 local H=V.require('render/Horizons');local coastal=H.stats.active and H.coastal(H.stats.map) and env.radialFog and env.radialFog[3]>0
 shader:send('u_nativeWaterCoast',coastal and rec.water.seaRects and 1 or 0)
 if coastal and rec.water.seaRects then
  local mask=masks[rec.water]
  if not mask then
   local mw,mh=math.ceil(w/16),math.ceil(h/16);local d=love.image.newImageData(mw,mh,'rgba8')
   for _,r in ipairs(rec.water.seaRects)do local xx,yy=math.floor(r[1]*w/16+.5),math.floor(r[2]*h/16+.5);if xx>=0 and yy>=0 and xx<mw and yy<mh then d:setPixel(xx,yy,1,1,1,1)end end
   mask=love.graphics.newImage(d);d:release();mask:setFilter('nearest','nearest');masks[rec.water]=mask
  end
  shader:send('u_nativeWaterMask',mask);shader:send('u_nativeWaterY',rec.water.seaY or -999)
 end
 if s.tile~=t then shader:send('u_nativeWaterTile',t.image);s.tile=t end
 if s.rect~=t.rect then shader:send('u_nativeWaterRect',t.rect);s.rect=t.rect end
 local donor=coastal and M.secondarySampling and borderDonors[rec.pair]
 local secondary
 if donor and (donor[1]~=x or donor[2]~=y) and donor[1]+16<=w and donor[2]+16<=h then
  for _,r in ipairs(rec.water.seaRects or {})do
   if math.floor(r[1]*w+.5)==donor[1] and math.floor(r[2]*h+.5)==donor[2]
     and math.floor(r[3]*w+.5)==donor[1]+16 and math.floor(r[4]*h+.5)==donor[2]+16 then
    secondary=nativeTile(rec.pair,src,donor[1],donor[2],w,h,frame);break
   end
  end
 end
 if secondary and s.borderTile~=secondary then shader:send('u_nativeWaterBorderTile',secondary.image);s.borderTile=secondary end
 if secondary and s.borderRect~=secondary.rect then shader:send('u_nativeWaterBorderRect',secondary.rect);s.borderRect=secondary.rect end
 borderOn(shader,s,secondary and 1 or 0)
 M.diagnostic={pair=rec.pair,px=px,frame=frame,secondaryPx=secondary and donor or nil,
  secondaryEnabled=secondary~=nil,mode='isolated native tile mipmaps; nearest magnification'}
end
function M.release()
 for _,t in pairs(tiles)do t.image:release();t.data:release()end
 for _,im in pairs(masks)do im:release()end;masks=setmetatable({},{__mode='k'})
 tiles={};sources=setmetatable({},{__mode='kv'});states=setmetatable({},{__mode='k'})
end
return M

