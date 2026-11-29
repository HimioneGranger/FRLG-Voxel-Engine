-- Back faces of a thin, closed hull draw the native character outline of the
-- Power Plant's rubble against the depth of the original three mineral solids.
local M={}
local shader
local code=[[
uniform highp mat4 u_mvp;
uniform highp vec4 eyePoint;
uniform highp vec3 nativeInk;
varying highp float facing;
#ifdef VERTEX
attribute vec3 FaceNormal;
attribute vec2 RockSite;
vec4 position(mat4 transform_projection, vec4 vertex) {
  vec3 p=vertex.xyz+vec3(RockSite.x,0.0,RockSite.y);
  // Every vertex of a triangle has the normal of its own face, hence this
  // side test is constant over the primitive. It also works on flipped canvases.
  facing=dot(FaceNormal,eyePoint.xyz-eyePoint.w*p);
  return u_mvp*vec4(p,1.);
}
#endif
#ifdef PIXEL
vec4 effect(vec4 color,Image tex,vec2 uv,vec2 px) {
  if (facing>=0.0) discard;
  return vec4(nativeInk,1.);
}
#endif
]]

local function sitesFromFill(geom)
  local sites={}
  for i=3,#geom.opaque,3 do
    local site=geom.opaque[i].powerRockSite
    if site then sites[#sites+1]=site end
  end
  return sites
end

local function cachedSites(input,room,requireModule)
  if input.width~=50 or input.height~=40 or not input.cellAt then return {} end
  local grid={}
  for z=0,input.height-1 do
    local row={}
    for x=0,input.width-1 do row[x]=input.cellAt(x,z) end
    grid[z]=row
  end
  if requireModule('mesh/interiors/PowerPlantRuntime').admit(grid,input.width,input.height,room,input.atlas) then
    return room.rockSites
  end
  return {}
end

function M.attach(rec,input,geom,requireModule)
  if input.mapId~='FR_POWER_PLANT' or input.isBorder or input.pair~='building__rom_082d4e9c' then return end
  local room=requireModule('mesh/interiors/PowerPlant')
  local sites=geom and sitesFromFill(geom) or cachedSites(input,room,requireModule)
  if #sites==0 then return end
  local hull=requireModule('render/PowerRockHull')
  local verts=hull.vertices
  local g=love.graphics
  local format={{'VertexPosition','float',3},{'FaceNormal','float',3}}
  local outline={count=#sites,triangles=#sites*#verts/3}
  if g.getSupported().instancing then
    outline.mesh=g.newMesh(format,verts,'triangles','static')
    outline.sites=g.newMesh({{'RockSite','float',2}},sites,'points','static')
    outline.mesh:attachAttribute('RockSite',outline.sites,'perinstance')
  else
    format[#format+1]={'RockSite','float',2}
    local all={}
    for _,site in ipairs(sites) do
      for _,v in ipairs(verts) do
        all[#all+1]={v[1],v[2],v[3],v[4],v[5],v[6],site[1],site[2]}
      end
    end
    outline.mesh=g.newMesh(format,all,'triangles','static')
  end
  outline.ink=hull.ink
  rec.rockOutline=outline
end

function M.release(outline)
  if not outline then return end
  outline.mesh:release()
  if outline.sites then outline.sites:release() end
end

-- Rows X, Y and W determine the eye in local space. For an orthographic
-- camera their common point is at infinity. Computing it from this eye's
-- actual MVP includes its stereo offset and off-axis projection.
local function eyePoint(m)
  local xx,xy,xz=m[1],m[2],m[3]
  local yx,yy,yz=m[5],m[6],m[7]
  local wx,wy,wz=m[13],m[14],m[15]
  local ax,ay,az=yy*wz-yz*wy,yz*wx-yx*wz,yx*wy-yy*wx
  local bx,by,bz=wy*xz-wz*xy,wz*xx-wx*xz,wx*xy-wy*xx
  local cx,cy,cz=xy*yz-xz*yy,xz*yx-xx*yz,xx*yy-xy*yx
  local det=xx*ax+xy*ay+xz*az
  if math.abs(det)>1e-10 then
    return {-(m[4]*ax+m[8]*bx+m[16]*cx)/det,
            -(m[4]*ay+m[8]*by+m[16]*cy)/det,
            -(m[4]*az+m[8]*bz+m[16]*cz)/det,1}
  end
  local sign=cx*m[9]+cy*m[10]+cz*m[11]>0 and -1 or 1
  local len=math.sqrt(cx*cx+cy*cy+cz*cz)
  return {sign*cx/len,sign*cy/len,sign*cz/len,0}
end

function M.draw(rec,counters)
  local outline=rec.rockOutline
  local g=love.graphics
  shader=shader or g.newShader(code)
  g.push('all')
  g.setShader(shader)
  g.setDepthMode('less',false)
  g.setMeshCullMode('none')
  g.setColor(1,1,1,1)
  shader:send('u_mvp','row',rec.mvp)
  shader:send('eyePoint',eyePoint(rec.mvp))
  shader:send('nativeInk',outline.ink)
  if outline.sites then g.drawInstanced(outline.mesh,outline.count) else g.draw(outline.mesh) end
  g.pop()
  counters.calls=counters.calls+1
  counters.tris=counters.tris+outline.triangles
end
return M
