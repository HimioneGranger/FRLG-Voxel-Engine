-- Source-admitted room fixtures. No gameplay, collision, events or tile writes.
local M={}
local cache=setmetatable({},{__mode='k'})
function M.admitted(ctx)
 if ctx.mapId~='FR_VERMILION_CITY_GYM'or ctx.pair~='building__rom_082d4d34'then return false end
 if cache[ctx]~=nil then return cache[ctx]end
 local D=ctx.env.require('mesh/interiors/props/VermilionGymData');local a=ctx.env.atlas
 if not a or not a.texels then return false end
 for _,s in ipairs(D.cells)do local c=ctx:at(s[1],s[2]);if not c or c.mid~=s[3]then cache[ctx]=false;return false end end
 for key,allowed in pairs(D.gateAllowed)do
  local x,y=key:match('(%d+),(%d+)');local c=ctx:at(tonumber(x),tonumber(y));local ok=false
  for _,mid in ipairs(allowed)do if c and c.mid==mid then ok=true end end
  if not ok then cache[ctx]=false;return false end
 end
 for _,w in ipairs(D.witnesses)do for j,l in ipairs{'under','over'}do
  local t=a.texels(w[1],l);if not t and j==1 then cache[ctx]=false;return false end
  local h=17;for i=1,256 do h=(h*33+(t and t[i]or -1)+2)%2147483647 end
  if h~=w[j+1]then cache[ctx]=false;return false end
 end end
 cache[ctx]=true;return true
end
function M.classify(ctx)
 if not M.admitted(ctx)then return end
 local state={bins={},gates={},floor=ctx:at(5,9).hgt}
 local function own(x,y)
  local c=ctx:at(x,y)
  if c.role=='wall'then ctx:unwall(x,y,y,{as='claim',groundMid=641,h=2,allowInWall=true})
  else ctx:claim(x,y,641,.4375)end
  ctx:set(c,'suppressDecal',true);ctx:set(c,'vermilionFixture',true)
 end
 for _,y in ipairs{10,12,14}do for _,x in ipairs{1,3,5,7,9}do
  own(x,y);state.bins[#state.bins+1]={x,y}
 end end
 for _,x in ipairs{2,8}do
  own(x,6);own(x,7)
  local c=ctx:at(x,8);ctx:set(c,'groundMid',641);ctx:set(c,'suppressDecal',true)
 end
 for _,x in ipairs{3,7}do
  own(x,2)
  local c=ctx:at(x,3);ctx:set(c,'groundMid',641);ctx:set(c,'suppressDecal',true)
 end
 for x=4,6 do
  own(x,2)
  local c=ctx:at(x,3);ctx:set(c,'groundMid',641);ctx:set(c,'suppressDecal',true)
 end
 for y=6,7 do for x=3,7 do
  local mid=ctx:at(x,y).mid;own(x,y);state.gates[#state.gates+1]={x,y,mid}
 end end
 return state
end
function M.emit(ctx,state)
 local D=ctx.env.require('mesh/interiors/props/VermilionGymData')
 local list,newV=ctx:buffer('opaque'),ctx:newVfn();local uv={}
 for i,d in ipairs(D.donors)do
  local r=assert(ctx.env.underRect(d[1]));uv[i]={r[1]+(d[2]+.5)/16*(r[3]-r[1]),r[2]+(d[3]+.5)/16*(r[4]-r[2])}
 end
 local function mesh(m,dx,dy,dz,tag)
  for _,q in ipairs(m)do
   local pts={};for j=0,3 do
    local x=q[5+j*3]+dx
    -- Native beam glow occupies only part of its five projected tiles.
    -- Fit that visible span to the actual wall returns at X3 and X8.
    if tag=='gate'then x=3+(x-3.5625)*5/3.875 end
    pts[j+1]={x,q[6+j*3]+dy,q[7+j*3]+dz}
   end
   local a,b,c=pts[1],pts[2],pts[3];local ax,ay,az=b[1]-a[1],b[2]-a[2],b[3]-a[3];local bx,by,bz=c[1]-a[1],c[2]-a[2],c[3]-a[3]
   if (ay*bz-az*by)*q[2]+(az*bx-ax*bz)*q[3]+(ax*by-ay*bx)*q[4]<0 then pts={pts[1],pts[4],pts[3],pts[2]}end
   for _,j in ipairs{1,2,3,1,3,4}do local v=pts[j];local n=newV(v[1],v[2],v[3],uv[q[1]][1],uv[q[1]][2],q[2],q[3],q[4]);n.vermilionFixture=tag;list[#list+1]=n end
  end
 end
 for _,b in ipairs(state.bins)do mesh(D.meshes.bin,b[1],state.floor,b[2],'bin')end
 mesh(D.meshes.controls,0,state.floor,0,'controls');mesh(D.meshes.grilles,0,state.floor,0,'grilles')
 mesh(D.meshes.leaderRails,0,state.floor,0,'leaderRails')
 mesh(D.meshes.leaderPlatform,0,state.floor,0,'leaderPlatform')
 for _,g in ipairs(state.gates)do mesh(D.gateMeshes[tostring(g[3])],g[1],state.floor+2-(g[2]-6),D.gateZ,'gate')end
 ctx.stats.vermilionPuzzleBins=#state.bins
end
return M
