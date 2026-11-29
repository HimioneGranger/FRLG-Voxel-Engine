-- Reception counter in the ground-floor lobby. Tile-local UVs preserve the
-- two white details. Native row = world depth minus height, in pixels.
local M={}
function M.admitted(ctx)
 if ctx.mapId~='FR_POKEMON_TOWER_1F' or ctx.pair~='building__rom_082d4efc' then return false end
 for dy,row in ipairs{{713,714,714,714,714,714},{721,722,722,723,722,722},{724},{712},{712},{720}} do
  for dx,mid in ipairs(row) do local p=ctx:at(14+dx,10+dy);if not p or p.mid~=mid then return false end end
 end
 return true
end
function M.classify(ctx,cells)
 for _,p in ipairs(cells) do ctx:claim(p.x,p.y,642,7/16);ctx:set(p,'suppressDecal',true) end
 for x=15,20 do ctx:set(ctx:at(x,11),'suppressDecal',true) end
end
function M.emit(ctx)
 local vertex=ctx:newVfn();local g=ctx:at(15,12).hgt
 local function quad(pts,mid,uv,n,over)
  local rect=(over and ctx.env.overRect or ctx.env.underRect)(mid)
  local buf=ctx:buffer(over and 'over' or 'opaque')
  for _,i in ipairs{1,3,2,1,4,3} do
   local p=pts[i];local u=(i==1 or i==4) and uv[1] or uv[3];local v=i<3 and uv[2] or uv[4]
   buf[#buf+1]=vertex(p[1]/16,g+p[2]/16,p[3]/16,rect[1]+u/16*(rect[3]-rect[1]),rect[2]+v/16*(rect[4]-rect[2]),n[1],n[2],n[3])
  end
 end
 local function panel(x0,x1,v0,v1,height,frontZ)
  for ty=math.floor(v0/16),math.ceil(v1/16)-1 do for tx=math.floor(x0/16),math.ceil(x1/16)-1 do
   local l,r=math.max(x0,16*tx),math.min(x1,16*tx+16);local a,b=math.max(v0,16*ty),math.min(v1,16*ty+16)
   local mid=ctx:at(tx,ty).mid
   local pts=height and {{l,height,a+height},{r,height,a+height},{r,height,b+height},{l,height,b+height}}
     or {{l,frontZ-a,frontZ},{r,frontZ-a,frontZ},{r,frontZ-b,frontZ},{l,frontZ-b,frontZ}}
   quad(pts,mid,{l-tx*16,a-ty*16,r-tx*16,b-ty*16},height and {0,1,0} or {0,0,1},ty==11)
  end end
 end
 panel(240,256,188,265,7);panel(256,336,188,201,7)
 panel(240,256,265,272,nil,272);panel(256,336,201,208,nil,208)
 -- Sample the same native face courses for the two sides and rear return.
 local function side(x,z0,z1,reverse)
  if reverse then z0,z1=z1,z0 end
  quad({{x,7,z0},{x,7,z1},{x,0,z1},{x,0,z0}},722,{8.5,9,8.5,16},{reverse and 1 or -1,0,0})
 end
 side(240,195,272,false);side(256,208,272,true);side(336,195,208,true)
 quad({{336,7,195},{240,7,195},{240,0,195},{336,0,195}},722,{8.5,9,8.5,16},{0,0,-1})
end
return M
