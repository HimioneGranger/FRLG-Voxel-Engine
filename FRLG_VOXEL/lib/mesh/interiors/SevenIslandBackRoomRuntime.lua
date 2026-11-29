local M={}

function M.admit(grid,w,h,room,atlas)
  if w~=12 or h~=10 then return false end
  for i,mid in ipairs(room.grid) do
    local row=grid[math.floor((i-1)/w)]
    local c=row and row[(i-1)%w]
    if mid>=0 and (not c or c.mid~=mid) then return false end
  end
  if not atlas or not atlas.texels then return false end
  for _,w in ipairs({{264,137,8092539},{272,245,8092539},{273,152,11377779},{300,106,5929909},{309,223,14079636}}) do
    local p=atlas.texels(w[1],"under")
    if not p or p[w[2]]~=w[3] then return false end
  end
  return true
end

function M.shell(ctx)
  local room=ctx.env.require("mesh/interiors/SevenIslandBackRoom")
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
  if not ceiling then ceiling=ctx:group("ceiling",{y0=2.5},"Seven Island Room 2") end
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
        if not groups[key] then groups[key]=ctx:group("wall",{nx=nx,nz=nz,d=d},"Seven Island Room 2").list end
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
