-- Small polished-stone reflection pass for the executive office display.
local M={}
local shader
local code=[[
varying highp vec3 localPoint;
#ifdef VERTEX
uniform highp mat4 u_mvp;
vec4 position(mat4 transform_projection,vec4 p){
  localPoint=p.xyz;
  return u_mvp*p;
}
#endif
#ifdef PIXEL
uniform highp vec3 eyeLocal;
uniform vec3 lightDir;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 px){
  vec3 delta=localPoint-vec3(9.5,1.9,12.375);
  vec3 n=normalize(delta);
  vec3 viewDir=normalize(eyeLocal-localPoint);
  vec3 halfDir=normalize(normalize(lightDir)+viewDir);
  float nv=max(dot(n,viewDir),0.0);
  float nh=max(dot(n,halfDir),0.0);
  // Broad polished-stone reflection, with a finer lobe and subtle mineral grain.
  float grain=sin(delta.x*91.0+delta.z*38.0)*sin(delta.y*71.0-delta.x*24.0);
  float spec=(.16*pow(nh,12.0)+.25*pow(nh,48.0))*(1.0+.045*grain);
  float rim=.028*pow(1.0-nv,3.0);
  return vec4(.96,.97,1.0,clamp(spec+rim,0.0,.48));
}
#endif
]]
function M.attach(rec,input,requireModule)
  if input.mapId~="FR_SILPH_CO_11F" or input.isBorder or input.pair~="building__rom_082d4ecc" then return end
  local verts=requireModule("render/SilphStoneVertices")

  rec.stoneMesh=love.graphics.newMesh({{"VertexPosition","float",3}},verts,"triangles","static")
end
function M.draw(rec,env,counters)
  local g=love.graphics
  shader=shader or g.newShader(code)
  g.push("all")
  g.setShader(shader);g.setDepthMode("lequal",false);g.setMeshCullMode("none")
  g.setBlendMode("alpha","alphamultiply");g.setColor(1,1,1,1)
  shader:send("u_mvp","row",rec.mvp)
  shader:send("eyeLocal",{env.camX-(rec.ox or 0),env.stoneEyeY or env.camY or 1.7,env.camZ-(rec.oz or 0)})
  shader:send("lightDir",{-.48,.85,.38})
  g.draw(rec.stoneMesh);g.pop()
  counters.calls=counters.calls+1;counters.tris=counters.tris+rec.stoneMesh:getVertexCount()/3
end
return M

