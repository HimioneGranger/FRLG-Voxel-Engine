local M={}

function M.admit(grid,w,h,room,atlas)
  if w~=20 or h~=12 then return false end
  for i,mid in ipairs(room.grid) do
    local row=grid[math.floor((i-1)/w)]
    local c=row and row[(i-1)%w]
    if mid>=0 and (not c or c.mid~=mid) then return false end
  end
  if not atlas or not atlas.texels then return false end
  for _,w in ipairs({{644,1,12959190},{644,81,15109219},{644,193,16248741},{652,210,8684684},{652,226,5395051},{652,242,8684684},{641,129,16250830},{841,65,8697294},{844,121,8092539}}) do
    local p=atlas.texels(w[1],"under")
    if not p or p[w[2]]~=w[3] then return false end
  end
  return true
end

function M.shell(ctx)
  local room=ctx.env.require("mesh/interiors/OneIslandLobby")
  if not M.admit(ctx.grid,ctx.W,ctx.H,room,ctx.env.atlas) then return end
  local ceiling
  for _,g in ipairs(ctx.groups) do
    if g.kind=="ceiling" and not ceiling then ceiling=g end
    if g.kind=="lamp" then
      local dy=2.75-(g.y0 or 2.73)
      for _,v in ipairs(g.list) do v[2]=v[2]+dy end
      g.y0=2.75
    else
      g.list={}
    end
  end
  if not ceiling then ceiling=ctx:group("ceiling",{y0=2.75},"One Island Network Center") end
  ceiling.y0=2.75
  local make=ctx:newVfn()
  local groups={}
  for _,q in ipairs(room.faces) do
    if q[2]~=0 then
      local list=ceiling.list
      if q[2]==1 then
        local nx,nz=q[3],q[5]
        local d=-nx*q[6]-nz*q[8]
        local key=string.format("%.4f:%.4f:%.4f",nx,nz,d)
        if not groups[key] then groups[key]=ctx:group("wall",{nx=nx,nz=nz,d=d},"One Island Network Center").list end
        list=groups[key]
      end
      local r=ctx.env.underRect(q[1])
      if q[21]==2 then
        local native=assert(ctx.env.atlas.interiorDoor,"Indigo reciprocal door atlas missing")
        assert(native.sourceMid==747 and native.sourceMap=="SEVII_ONE_ISLAND")
        r=native.rect
      end
      for i=6,16,5 do
        local u=r[1]+q[i+3]*(r[3]-r[1]);local v=r[2]+q[i+4]*(r[4]-r[2])
        list[#list+1]=make(q[i],q[i+1],q[i+2],u,v,q[3],q[4],q[5])
      end
    end
  end
  ctx.doors={}
  for k,y in pairs(ctx.ceilY or {}) do if type(y)=="number" then ctx.ceilY[k]=2.75 end end
end

return M
