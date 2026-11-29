-- Native rear artwork projected onto one flush plane, not around furniture.
local M={}
local rooms={FR_CELADON_CITY_GAME_CORNER={18,14},FR_CELADON_CITY_GAME_CORNER_PRIZE_ROOM={9,9},FR_TWO_ISLAND_JOYFUL_GAME_CORNER={12,9}}
function M.admitted(ctx)return rooms[ctx.env.mapId]~=nil end
function M.emit(ctx,p)
 local size=rooms[ctx.env.mapId];local W,D=size[1],size[2];local joy=ctx.env.mapId=='FR_TWO_ISLAND_JOYFUL_GAME_CORNER';local prize=W==9
 local rear=2;local L=ctx.env.opaque;local g=.75;local H=g+ctx.WH;local cap=ctx:capUv();local P=ctx.env.require('mesh/interiors/ProjectedWallpaper')
 local function face(x,z,X,Z,nx,nz,col)
  if col~=nil and col~=-1 then P.paper(ctx,p,L,x,z,X,Z,g,g,H,0,nx,0,nz,col);return end
  for row=6,29 do
   local mid=joy and(row<16 and 742 or 743)or(row<16 and 641 or 649)
   local r=ctx.env.subRect(ctx.env.underRect(mid),0,(row%16)/16,1,(row%16+1)/16)
   local len=math.sqrt((X-x)^2+(Z-z)^2)
   for k=0,math.ceil(len)-1 do local a,b=k/len,math.min(k+1,len)/len
    ctx:vquad(L,x+(X-x)*a,z+(Z-z)*a,x+(X-x)*b,z+(Z-z)*b,g+ctx.WH*(29-row)/24,g+ctx.WH*(30-row)/24,r[1],r[3],r[2],r[4],nx,0,nz)
   end
  end
 end
 for x=0,W-1 do
  local col=x
  if joy then if x==2 or x==8 or x==10 or x==11 then col=-1 end
  elseif prize then if x==0 or x==1 or x==2 or x==6 or x==7 or x==8 then col=-1 end
  else if x==0 or x==1 or x==2 or x==3 or x==7 or x==8 or x==9 then col=-1 end end
  face(x,rear,x+1,rear,0,1,col)
 end
 face(W,rear-.06,0,rear-.06,0,-1);ctx:hquad(L,0,rear-.06,W,rear,H,cap)
 for _,x in ipairs{0,W}do
  local nx=x==0 and 1 or -1;face(x,rear,x,D,nx,0)
  face(x-nx*.06,D,x-nx*.06,rear-.06,-nx,0);ctx:hquad(L,math.min(x,x-nx*.06),rear-.06,math.max(x,x-nx*.06),D,H,cap)
 end
 for _,q in ipairs(p.ownedWallCells)do if q[2]>=2 then ctx:hquad(L,q[1],q[2],q[1]+1,q[2]+1,g,ctx.env.underRect(joy and 736 or 657))end end
 ctx.stats.gameCornerThinWall=1
end
return M
