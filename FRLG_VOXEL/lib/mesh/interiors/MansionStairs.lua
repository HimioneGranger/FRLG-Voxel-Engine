local M={}
-- Local coordinates are native pixels from two rows above the warp.
local function profile(c)
 if c and c.beh==108 and (c.mid==733 or c.mid==815 or c.mid==867) then return "up" end
 if c and c.beh==111 and c.mid==722 then return "down" end
end
function M.find(env,W,H,at)
 local flights={}
 if env.pair~="building__rom_082d4f2c" or not env.mapId:match("^FR_POKEMON_MANSION_") then return flights end
 for y=2,H-2 do for x=0,W-1 do
  local anchor=at(x,y)
  local kind=profile(anchor)
  if kind then
   local down=kind=="down"
   local left,top=x-(down and 2 or 0),y-2
   local rows=down and {{720,721,722},{728,729,730}} or
      {{725,726,727},{anchor.mid,734,735},{anchor.mid+8,742,743}}
   local cells,ids={},{}
   local valid=true
   for j=0,3 do
    ids[j+1]={}
    for i=0,2 do
     local c=at(left+i,top+j);ids[j+1][i+1]=c and c.mid
     local row=rows[j-(down and 1 or 0)]
     if row then
      if not c or c.mid~=row[i+1] then valid=false else cells[#cells+1]=c end
     end
    end
   end
   if valid then flights[#flights+1]={x=left,y=top,anchor=anchor,cells=cells,ids=ids,
     profile={name="mansion_"..kind,mansion=true,route11=true,w=3,h=4,down=down}} end
  end
 end end
 return flights
end
function M.bounds(a,ox,oz)
 local x,z=a.x+(ox or 0),a.y+(oz or 0)
 local down=a.profile.down
 return {x0=x+(down and 0 or .5),x1=x+(down and 39/16 or 3),
  z0=z+2,z1=z+4,openingZ0=z+2,openingZ1=z+4}
end
function M.emit(a,ctx)
 local g=ctx.ground or .75
 local function point(x,h,z)
  return {a.x+(ctx.originX or 0)+x/16,g+h/16,a.y+(ctx.originZ or 0)+z/16}
 end
 -- Project the native artwork onto a horizontal or vertical rectangular
 -- face. Split at both atlas seams before sampling its rectangle.
 local function paint(x0,x1,v0,v1,geo,n)
  local x=x0
  while x<x1 do
   local u=math.min(x1,(math.floor(x/16)+1)*16)
   local v=v0
   while v<v1 do
    local w=math.min(v1,(math.floor(v/16)+1)*16)
    local mid=a.ids[math.floor(v/16)+1][math.floor(x/16)+1]
    local uv={(x%16+.02)/16,(v%16+.02)/16,((x%16)+(u-x)-.02)/16,((v%16)+(w-v)-.02)/16}
    ctx.emitQuad({geo(x,v),geo(u,v),geo(u,w),geo(x,w)},mid,"under",uv,n)
    v=w
   end
   x=u
  end
 end
 local function solid(points,x,v,n)
  local mid=a.ids[math.floor(v/16)+1][math.floor(x/16)+1]
  local u,t=(x%16+.5)/16,(v%16+.5)/16
  ctx.emitQuad(points,mid,"under",{u,t,u,t},n)
 end
 local function top(x,r,z,b,h,s,t)
  paint(x,r,s,t,function(u,v)return point(u,h,z+(b-z)*(v-s)/(t-s))end,{0,1,0})
 end
 local function front(x,r,z,lo,hi,s,t)
  paint(x,r,s,t,function(u,v)return point(u,hi-(hi-lo)*(v-s)/(t-s),z)end,{0,0,1})
 end
 local function endFace(x,z,b,lo,hi,s,v,n)
  solid({point(x,hi,z),point(x,hi,b),point(x,lo,b),point(x,lo,z)},s,v,{n,0,0})
 end
 if a.profile.down then
  -- The east landing and front coping are level. The stairs drop to the west.
  for i=0,8 do
   local x=3+i*4;local r=math.min(x+4,39);local h=math.min(0,(i-6)*2)
   local s=32-h
   top(x,r,32,60,h,s,s+5)
   if i>0 and i<=6 then endFace(x,32,60,h-2,h,x,s+5,-1) end
  end
  front(0,39,64,0,8,56,64)
  top(0,39,61,64,8,53,56)
  solid({point(0,8,61),point(39,8,61),point(39,-12,61),point(0,-12,61)},2,57,{0,0,-1})
  endFace(0,32,64,-12,8,1,26,-1)
  top(0,3,32,61,8,24,53)
  endFace(3,32,61,-12,8,2,56,1)
  solid({point(0,0,32),point(39,0,32),point(39,-12,32),point(0,-12,32)},6,35,{0,0,1})
  endFace(39,61,64,0,8,37,57,1)
 else
  -- Ten four-pixel treads rise eastward by two pixels per step.
  for i=0,9 do
   local x,r=8+4*i,12+4*i
   local h=2*i
   local s=32-h
   -- The first five artwork rows show the outlined back edge. On the
   -- horizontal run use the unobstructed tread lane, clear of the handrail.
   top(x,r,32,37,h+.01,s,s+5)
   top(x,r,37,60,h+.01,s+8,s+9)
   if i>0 then endFace(x,32,60,h-2,h,x,s+5,-1) end
   front(x,r,64,0,h+6,64-h-6,64)
   local function railSide(z,n)
    solid({point(x,h+10,z),point(r,h+12,z),point(r,h+8,z),point(x,h+6,z)},9,54,{0,0,n})
    solid({point(x,h+6,z),point(r,h+8,z),point(r,h+7,z),point(x,h+5,z)},9,56,{0,0,n})
   end
   railSide(63,1);railSide(60,-1)
   solid({point(x,h+10,60),point(r,h+12,60),point(r,h+12,63),point(x,h+10,63)},9,53,{0,1,0})
   -- Close the visible return toward the treads and the end of each rail increment.
   solid({point(x,h+5,60),point(r,h+7,60),point(r,h,60),point(x,h,60)},x+1,54-h,{0,0,-1})
   if i==0 then endFace(x,60,63,0,h+10,x,52-h,-1) end
   top(x,r,63,64,h+6,57-h,58-h)
   if i==9 then endFace(r,32,64,0,h,x+1,45,1);endFace(r,60,64,h,h+12,x+1,36,1) end
  end
 end
end
return M
