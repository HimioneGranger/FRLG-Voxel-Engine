-- Small transparent interior panes. Static meshes, drawn after opaque fixtures.
local M={}
local shader
local code=[[
#ifdef VERTEX
uniform highp mat4 u_mvp;
vec4 position(mat4 transform_projection, vec4 p){return u_mvp*p;}
#endif
#ifdef PIXEL
vec4 effect(vec4 c,Image t,vec2 uv,vec2 px){return vec4(.58,.77,.82,.20);}
#endif
]]
function M.new(panes)
 if not panes or #panes==0 then return nil end
 local result={}
 for _,p in ipairs(panes)do
  local v={};local center={0,0,0}
  for _,i in ipairs{1,2,3,1,3,4}do v[#v+1]=p.points[i]end
  for _,q in ipairs(p.points)do for j=1,3 do center[j]=center[j]+q[j]/4 end end
  result[#result+1]={mesh=love.graphics.newMesh({{'VertexPosition','float',3}},v,'triangles','static'),center=center}
 end
 return result
end
function M.release(panes)
 for _,p in ipairs(panes or{})do p.mesh:release()end
end
function M.draw(scene,env,counters)
 local items={}
 for _,r in ipairs(scene.visible or{})do for _,p in ipairs(r.interiorGlass or{})do
  local c=p.center;local dx=c[1]+(r.ox or 0)-(env.camX or 0);local dy=c[2]-(env.camY or 0);local dz=c[3]+(r.oz or 0)-(env.camZ or 0)
  items[#items+1]={p=p,mvp=r.mvp,d=dx*dx+dy*dy+dz*dz}
 end end
 if #items==0 then return end
 table.sort(items,function(a,b)return a.d>b.d end)
 local g=love.graphics;shader=shader or g.newShader(code)
 g.push('all')
 g.setShader(shader);g.setDepthMode('lequal',false);g.setMeshCullMode('none');g.setBlendMode('alpha','alphamultiply');g.setColor(1,1,1,1)
 for _,v in ipairs(items)do shader:send('u_mvp','row',v.mvp);g.draw(v.p.mesh);counters.calls=counters.calls+1;counters.tris=counters.tris+2 end
 g.pop()
end
return M
