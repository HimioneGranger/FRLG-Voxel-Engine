-- Hard admissions and placements for the shared Silph terminal geometry.
local V=...
local rooms=V.require("mesh/interiors/StandardPCSites")
local M={}
local rotations={S=0,E=math.pi/2,N=math.pi,W=-math.pi/2}
local contexts=setmetatable({},{__mode="k"})

function M.check(id,pair,w,h,cellAt)
 local room=rooms[id]
 if not room or room.pair~=pair or room.width~=w or room.height~=h then return nil end
 for _,s in ipairs(room.sites) do
  local c=cellAt(s[11],s[12])
  if s[10]~="floor" or s[5]~=0 or s[13]~=98 or not c or c.mid~=98 then return nil end
 end
 return room.sites
end

function M.sites(ctx)
 local hit=contexts[ctx]
 if hit~=nil then return hit or nil end
 local e=ctx.env
 local sites=e and e.atlas and e.atlas.standardSilphPCPalette and
     M.check(ctx.mapId,ctx.pair,ctx.W,ctx.H,function(x,y)return ctx:at(x,y)end)
 contexts[ctx]=sites or false
 return sites
end

function M.at(ctx,pinX,pinY)
 for _,s in ipairs(M.sites(ctx) or {}) do
  if s[11]==pinX and s[12]==pinY then return s end
 end
end

-- The public terminal at the end of Trainer Tower's counter shares a furniture
-- group with the nurse. Keep the group intact. Move only the old terminal's
-- cap down to the missing floor tile and retire its upright face.
local function restoreTowerFoot(opaque,site,ground,underRect,newV)
 local x,z=site[11],site[12]
 local from,floorTile=underRect(site[13]),underRect(644)
 local function owned(v)
  return v[1]>=x and v[1]<=x+1 and v[3]>=z and v[3]<=z+1
     and v[4]>=from[1] and v[4]<=from[3] and v[5]>=from[2] and v[5]<=from[4]
 end
 local function floorVertex(v)
  local u=floorTile[1]+(v[1]-x)*(floorTile[3]-floorTile[1])
  local t=floorTile[2]+(v[3]-z)*(floorTile[4]-floorTile[2])
  return newV(v[1],ground,v[3],u,t,0,1,0)
 end
 local keep=0
 for i=1,#opaque,3 do
  local a,b,c=opaque[i],opaque[i+1],opaque[i+2]
  local terminal=owned(a) and owned(b) and owned(c) and math.max(a[2],b[2],c[2])>ground
  if terminal and a[7]>0.99 then
   a,b,c=floorVertex(a),floorVertex(b),floorVertex(c)
  elseif terminal then
   a=nil
  end
  if a then
   opaque[keep+1],opaque[keep+2],opaque[keep+3]=a,b,c
   keep=keep+3
  end
 end
 for i=#opaque,keep+1,-1 do opaque[i]=nil end
end

-- The two irregular Center interiors use a public terminal painted into the
-- top wall course. The Trainer Tower's terminal foot is baked into its blue
-- floor. Both donor tiles match the neighboring exposed artwork exactly.
local function restoreColumn(id,sites,opaque,underRect)
 local upper=id=="SEVII_ONE_ISLAND_POKECENTER" or id=="FR_INDIGO_PLATEAU_POKEMON_CENTER_1F"
 local tower=id=="FR_TRAINER_TOWER_LOBBY"
 if not (upper or tower) then return end
 local from=underRect(upper and 645 or 717)
 local to=underRect(644)
 local origin
 for _,s in ipairs(sites) do if s[13]==98 then origin=s end end
 if not origin then return end
 local x,z=origin[11],origin[12]+(upper and -1 or 1)
 for i=1,#opaque,3 do
  local a,b,c=opaque[i],opaque[i+1],opaque[i+2]
  local u,v=(a[4]+b[4]+c[4])/3,(a[5]+b[5]+c[5])/3
  local cx,cz=(a[1]+b[1]+c[1])/3,(a[3]+b[3]+c[3])/3
  if cx>=x and cx<=x+1 and cz>=z and cz<=z+1 and u>=from[1] and u<=from[3] and v>=from[2] and v<=from[4] then
   for j=i,i+2 do
    local vtx=opaque[j]
    -- Quad buffers may share vertices. Copy this record before changing UVs.
    local out={};for k,value in pairs(vtx)do out[k]=value end
    out[4]=to[1]+(to[3]-to[1])*(vtx[4]-from[1])/(from[3]-from[1])
    out[5]=to[2]+(to[4]-to[2])*(vtx[5]-from[2])/(from[4]-from[2])
    opaque[j]=out
   end
  end
 end
end

function M.finish(input,w,h,grid,opaque,newV,atlas,underRect,overRect)
 if input.isBorder or not atlas.standardSilphPCPalette then return end
 local sites=M.check(input.mapId,input.pair,w,h,function(x,y)return grid[y] and grid[y][x]end)
 if not sites then return end
 restoreColumn(input.mapId,sites,opaque,underRect)
 local standard=V.require("mesh/interiors/StandardSilphPC")
 local receipt={count=0,triangles=0,sites={}}
 for _,s in ipairs(sites) do
  local x,y=s[11],s[12]
  local site={x=s[3],z=s[4],y=(grid[y][x].hgt or .75)+s[5],scale=s[14] or 1,yaw=assert(rotations[s[2]])}
  if s[1]=='trainer-tower-public' then restoreTowerFoot(opaque,s,site.y,underRect,newV) end
  local before=#opaque
  standard.emit(opaque,newV,atlas,underRect,overRect,site)
  site.triangles=(#opaque-before)/3
  assert(site.triangles>0 and site.triangles%1==0,"invalid standard PC emission")
  site.family=s[1];site.facing=s[2];site.pinX=x;site.pinY=y
  receipt.count=receipt.count+1
  receipt.triangles=receipt.triangles+site.triangles
  receipt.sites[#receipt.sites+1]=site
 end
 return receipt
end
return M
