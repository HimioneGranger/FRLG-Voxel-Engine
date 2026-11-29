local M={}
local probes={{720,35,12403249},{713,242,15100762},{713,91,11912662},{714,175,5395051},{715,193,16237824},{723,35,65436},{753,153,10284965},{752,131,15724485},{717,252,12976078},{750,136,16777215},{742,225,14081758},{751,244,10284965},{724,183,9185561}}
function M.match(w,h,room,cellAt,atlas)
  if w~=16 or h~=12 or not atlas or not atlas.texels then return false end
  for i,key in ipairs(room.grid) do
    local mid=math.floor(key/65536)
    local c=cellAt((i-1)%16,math.floor((i-1)/16))
    if mid==0 or mid==8 then
      if c and c.mid~=0 and c.mid~=8 then return false end
    elseif not c or c.mid~=mid or
      (c.coll or c.collision or 0)*256+(c.elev or c.elevation or 0)~=key%65536 then return false end
  end
  for _,probe in ipairs(probes) do
    local pixels=atlas.texels(probe[1],"under")
    if not pixels or pixels[probe[2]]~=probe[3] then return false end
  end
  return true
end
function M.admit(grid,w,h,room,atlas)
  return M.match(w,h,room,function(x,z)return grid[z] and grid[z][x] end,atlas)
end
function M.shell(ctx)
  local room=ctx.env.require("mesh/interiors/WirelessUnionRoom")
  if not M.admit(ctx.grid,ctx.W,ctx.H,room,ctx.env.atlas) then return end
  local ceiling
  for _,g in ipairs(ctx.groups) do
    if g.kind=="ceiling" and not ceiling then ceiling=g end
    if g.kind=="lamp" then
      local dy=2.5-(g.y0 or 2.73)
      local moved={}
      for _,v in ipairs(g.list) do
        if not moved[v] then v[2]=v[2]+dy;moved[v]=true end
      end
      g.y0=2.5
    else
      g.list={}
    end
  end
  if not ceiling then ceiling=ctx:group("ceiling",{y0=2.5},"Union Room") end
  ceiling.y0=2.5
  local make=ctx:newVfn()
  local groups={}
  for _,q in ipairs(room.faces) do
    if q[2]~=0 then
      local list=ceiling.list
      if q[2]==1 then
        local nx,nz=q[3],q[5]
        local d=-nx*q[6]-nz*q[8]
        local key=string.format("%.4f:%.4f:%.4f",nx,nz,d)
        if not groups[key] then groups[key]=ctx:group("wall",{nx=nx,nz=nz,d=d},"Union Room").list end
        list=groups[key]
      end
      local r=ctx.env.underRect(q[1])
      for i=6,16,5 do
        local u=r[1]+q[i+3]*(r[3]-r[1]);local v=r[2]+q[i+4]*(r[4]-r[2])
        list[#list+1]=make(q[i],q[i+1],q[i+2],u,v,q[3],q[4],q[5])
      end
    end
  end
  ctx.doors={}
  for k,y in pairs(ctx.ceilY or {}) do if type(y)=="number" then ctx.ceilY[k]=2.5 end end
end

return M
