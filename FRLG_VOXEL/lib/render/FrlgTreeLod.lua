-- Presentation-only transition between the two existing tree meshes.
-- One distance per tree root, shared by both eyes. No geometry/cache inputs.
local M={VERSION='fr-tree-lod 1'}
local ZERO={0,0,0,0}
local prefix=[[
uniform mediump vec4 u_treeLod;
varying mediump float v_treeLodDistance;
#ifdef VERTEX
uniform highp vec2 u_treeLodCamera;
attribute vec4 VertexCrownFit;
#endif
#ifdef PIXEL
// Fixed 4x4 ordered coverage, with complementary near/far masks. No temporal
// randomness or alpha blending, so the transition retains ordinary depth.
mediump float treeBayer2(mediump vec2 p) {
  return 2.0*p.x + 3.0*p.y - 4.0*p.x*p.y;
}
mediump float treeThreshold(highp vec2 screen) {
  highp vec2 p=floor(screen);
  return (4.0*treeBayer2(mod(p,2.0))
       + treeBayer2(mod(floor(p/2.0),2.0)) + 0.5)/16.0;
}
void treeLodCoverage(highp vec2 screen) {
  if (abs(u_treeLod.x)>0.5) {
    mediump float f=smoothstep(u_treeLod.y,u_treeLod.z,v_treeLodDistance);
    // Outside the blend band the coverage is uniform. Avoid the per-pixel
    // Bayer floor/mod work; retain the original test inside the band.
    if (f<=0.0) {
      if (u_treeLod.x< -0.5) discard;
      return;
    }
    if (f>=1.0) {
      if (u_treeLod.x>0.5) discard;
      return;
    }
    mediump float t=treeThreshold(screen);
    if ((u_treeLod.x>0.5 && t<f) || (u_treeLod.x< -0.5 && t>=f)) discard;
  }
}
#endif
]]
local function replaceOnce(source,needle,replacement)
  local first,last=source:find(needle,1,true)
  assert(first and not source:find(needle,last+1,true),'tree LOD shader seam changed: '..needle)
  return source:sub(1,first-1)..replacement..source:sub(last+1)
end
function M.decorate(source)
  assert(source:find('attribute vec3 VertexGrassOffset;',1,true),'tree LOD requires GrassDeform first')
  source=replaceOnce(source,'  vec3 grassPoint = vertex_position.xyz + grassOffset;',[[ 
  if (u_treeLod.w>0.5) {
    highp vec2 branch=vertex_position.xz;
    highp vec2 fit=mix(VertexCrownFit.xy,VertexCrownFit.zw,step(vec2(0.0),branch));
    // Only the upper branches extend over a Safari path. At the base
    // the leaves and trunk must stay clear of the logs on both LODs.
    if (u_treeLod.w>1.5) {
      // Cropped boundary pairs can be closer than the 0.75 pivot.
      // On those axes fit from the center so the rim cannot fold back.
      highp vec2 tight=step(vec2(1.0),fit);
      highp vec2 pivot=vec2(0.75)*(1.0-tight);
      fit*=(1.0-0.5*tight)*smoothstep(0.75,1.75,vertex_position.y);
      vertex_position.xz-=sign(branch)*max(abs(branch)-pivot,vec2(0.0))*fit;
    } else
    vertex_position.xz-=sign(branch)*max(abs(branch)-vec2(0.25),vec2(0.0))*fit;
  }
  vec3 grassPoint = vertex_position.xyz + grassOffset;]])
  source=replaceOnce(source,'  vec3 grassNormal = VertexNormal;',[[
  vec3 grassNormal = VertexNormal;
  if (u_treeLod.w>1.5 && VertexGrassShade<0.98 && vertex_position.y<0.9) {
    highp float which = mod(dot(floor(grassOffset.xz),vec2(3.0,5.0)),11.0);
    highp float signXZ = which < 5.0 ? -1.0 : 1.0;
    grassNormal.xz *= signXZ;
    grassPoint.xz = grassOffset.xz + vertex_position.xz * signXZ;
  }]])
  source=replaceOnce(source,'  v_uv = VertexTexCoord.xy;',[[
  v_treeLodDistance=0.0;
  if (abs(u_treeLod.x)>0.5)
    v_treeLodDistance=length(VertexGrassOffset.xz-u_treeLodCamera);
  v_uv = VertexTexCoord.xy;]])
  source=replaceOnce(source,'vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc)\n{',[[vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc)
{
  treeLodCoverage(sc);]])
  return prefix..source
end
function M.disable(shader)
  if shader and shader.hasUniform and shader:hasUniform('u_treeLod') then
    shader:send('u_treeLod',ZERO)
  end
end
return M
