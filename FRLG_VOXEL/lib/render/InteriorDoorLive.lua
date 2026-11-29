-- Room-local native door material. Only GPU blits; never reads GPU pixels.
-- The source atlas stays live for palette/animation updates. The authored door
-- occupies a proven unused slot, preserved from the private initial clone.
local M={stats={canvases=0,blits=0}}
function M.new(atlas)
 local art=atlas and atlas.interiorDoor
 local pc=atlas and atlas.standardSilphPCPatch
 local slots={}
 if art and art.slotPixelRect then slots[#slots+1]=art.slotPixelRect end
 if pc then slots[#slots+1]=pc end
 if #slots==0 or not atlas.image then return nil end
 return {patched=atlas.image,slot=slots[1],slots=slots}
end
function M.refresh(state,source,frame)
 if not state then return source end
 if not source then return state.patched end
 local w,h=source:getDimensions()
 local pw,ph=state.patched:getDimensions()
 if w~=pw or h~=ph then return source,"door source dimensions changed; geometry rebuild required"end
 if state.canvas and state.source==source and state.frame==frame and frame~=nil then return state.canvas end
 if state.canvas and(state.w~=w or state.h~=h)then M.release(state)end
 if not state.canvas then
  local ok,canvas=pcall(love.graphics.newCanvas,w,h,{format="rgba8",dpiscale=1})
  if not ok then return source,"door canvas allocation failed: "..tostring(canvas)end
  canvas:setFilter("nearest","nearest");state.canvas=canvas;state.w=w;state.h=h;M.stats.canvases=M.stats.canvases+1
 end
 local g=love.graphics
 g.push("all")
 local ok,err=pcall(function()
  g.setCanvas(state.canvas);g.origin();g.setShader();g.setScissor();g.setDepthMode();g.setStencilTest()
  g.setColorMask(true,true,true,true);g.setColor(1,1,1,1);g.setBlendMode("replace","premultiplied")
  g.draw(source,0,0)
  for _,q in ipairs(state.slots) do g.setScissor(q[1],q[2],q[3],q[4]);g.draw(state.patched,0,0) end
 end)
 g.pop()
 if not ok then return source,"door canvas composition failed: "..tostring(err)end
 state.source=source;state.frame=frame;M.stats.blits=M.stats.blits+1+#state.slots
 return state.canvas
end
function M.release(state)
 if state and state.canvas then state.canvas:release();state.canvas=nil;state.frame=nil;state.source=nil end
end
return M
