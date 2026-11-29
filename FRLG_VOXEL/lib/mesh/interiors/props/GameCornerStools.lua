-- Game Corner native stools. Height and hidden pedestal depth reconstructed.
local M={}
function M.admitted(ctx)
 return ctx.mapId=='FR_CELADON_CITY_GAME_CORNER'and ctx.pair=='building__rom_082d4cec'and ctx.env.require('data/InteriorWallProfile').forEnv(ctx.env)~=nil
end
function M.classify(ctx)
 if not M.admitted(ctx)then return end
 for _,x in ipairs{1,4,7,10,13,16}do for y=6,11 do
  local c=ctx:at(x,y);if y<=10 then ctx:claim(x,y,657,.44)else ctx:set(c,'groundMid',657)end
  ctx:set(c,'gameCornerFixture',true);ctx:set(c,'suppressDecal',true)
 end end
end
function M.emit(ctx,H)
 if not M.admitted(ctx)then return end
 local face,box,donor,g=H.face,H.box,H.donor,H.g
 local dark,blue,side,metal=donor(66,97),donor(71,101),donor(69,106),donor(71,110)
 local bright=donor(69,110)
 local function oct(x,z,X,Z,lo,hi,trim,top,clip)
  local p={{x+clip,z},{X-clip,z},{X,z+clip},{X,Z-clip},{X-clip,Z},{x+clip,Z},{x,Z-clip},{x,z+clip}}
  local c={(x+X)/2,hi,(z+Z)/2}
  for i,a in ipairs(p)do local b=p[i%8+1]
   face({c,{a[1],hi,a[2]},{b[1],hi,b[2]},c},{0,1,0},top)
   local low={(x+X)/2,lo,(z+Z)/2};face({low,{a[1],lo,a[2]},{b[1],lo,b[2]},low},{0,-1,0},trim)
   face({{a[1],lo,a[2]},{b[1],lo,b[2]},{b[1],hi,b[2]},{a[1],hi,a[2]}},{b[2]-a[2],0,a[1]-b[1]},trim)
  end
 end
 for _,x in ipairs{1,4,7,10,13,16}do for y=6,10 do
  local west=x==4 or x==10 or x==16
  local cx=x+.5;local z=y+.18;local Z=y+.86
  oct(cx-.25,y+.24,cx+.25,y+.80,g,g+.065,dark,metal,.10)
  oct(cx-.10,y+.40,cx+.10,y+.64,g+.065,g+.365,metal,bright,.04)
  oct(x+.10,z,x+.90,Z,g+.355,g+.375,dark,dark,.055)
  oct(x+.10,z,x+.90,Z,g+.375,g+.443,side,side,.055)
  oct(x+.10,z,x+.90,Z,g+.443,g+.463,dark,dark,.055)
  oct(x+.125,z+.025,x+.875,Z-.025,g+.463,g+.465,blue,blue,.04)
  local bx=west and x+.10 or x+.78
  box(bx,z,bx+.12,Z,g+.42,g+.84,dark)
  -- Blue padded front/rear; dark frame remains around all four edges.
  for _,xx in ipairs{bx-.001,bx+.121}do
   face({{xx,g+.465,z+.035},{xx,g+.465,Z-.035},{xx,g+.805,Z-.035},{xx,g+.805,z+.035}},{xx<bx and -1 or 1,0,0},blue)
  end
 end end
end
return M
