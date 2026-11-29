-- Exact-admitted Department Store shell. Native scene cap is not wall depth.
local M={}
function M.admitted(ctx)return ctx.env.mapId:match('^FR_CELADON_CITY_DEPARTMENT_STORE_[1-5]F$')~=nil end
function M.dividerEnd(ctx,c,x,y)
 if not M.admitted(ctx)or y~=4 then return false end
 local first=ctx.env.mapId=='FR_CELADON_CITY_DEPARTMENT_STORE_1F'
 if ctx.env.mapId=='FR_CELADON_CITY_DEPARTMENT_STORE_3F'and x==10 and c.mid==685 then return true end
 return x==(first and 3 or 2)and(c.mid==687 or c.mid==737)
end
function M.owns(ctx,c,x,y)return M.admitted(ctx)and not c.stairAssembly and(c.role=='wall'or M.dividerEnd(ctx,c,x,y))end
function M.emit(ctx,p)
 local e=ctx.env;local L=e.opaque;local g=.75;local H=g+ctx.WH;local cap=ctx:capUv()
 local ex=5;local signs={}
 for x=1,10 do local c=ctx:at(x,0);if c then if c.mid==644 then ex=x elseif c.mid==647 then signs[x]=true end end end
 local P=e.require('mesh/interiors/ProjectedWallpaper')
 -- All five admitted floors share the lavender/orange boundary at row80.
 local dividerZ=5
 local function face(ax,az,bx,bz,nx,nz,foyer)
  local q={};for k,v in pairs(p)do q[k]=v end
  if foyer then q.wallSourceRows={5,32};q.paperSourceX=4;q.paperTexelColumn=0 end
  P.paper(ctx,q,L,ax,az,bx,bz,g,g,H,0,nx,0,nz)
 end
 local function wall(a,z,b,Z,foyer)
  if foyer and Z==2 and z==1.94 then
   -- Door/sign source replaces its wall span; no coplanar backing or decal.
   for x=math.floor(a),math.ceil(b)-1 do
    if not(x>=ex and x<ex+3)and not signs[x]then face(math.max(a,x),Z,math.min(b,x+1),Z,0,1,true)end
   end
  elseif not foyer and a==0 and Z==dividerZ then
   -- Use each native divider column once (including3F posters); its
   -- projected standing face does not create a second wall farther south.
   for x=0,b-1 do
    local sourceX=((ctx.env.mapId=='FR_CELADON_CITY_DEPARTMENT_STORE_5F'or ctx.env.mapId=='FR_CELADON_CITY_DEPARTMENT_STORE_2F')and x==2)and 1 or x
    P.paper(ctx,p,L,x,Z,x+1,Z,g,g,H,0,0,0,1,sourceX)
   end
  elseif foyer and Z==dividerZ then
   -- This return terminates inside the divider/corner join. Its end face
   -- would overlap the divider wallpaper and flicker along the seam.
  else face(a,Z,b,Z,0,1,foyer)end
  face(b,z,a,z,0,-1,foyer);face(a,z,a,Z,-1,0,foyer);face(b,Z,b,z,1,0,foyer);ctx:hquad(L,a,z,b,Z,H,cap)
 end
 local first=ctx.env.mapId=='FR_CELADON_CITY_DEPARTMENT_STORE_1F'
 local joinedRight=true
 local left,right=first and 1.75 or 0,first and 10.25 or 13
 -- Native standing rear wall/door ends at source row32. The mat and
 -- lateral flights both start at z2; row16..32 is wall art, not floor depth.
 local rear=2
 wall(left,rear-.06,right,rear,true)
 wall(left-.06,rear,left,dividerZ,true);wall(right,rear,right+.06,dividerZ,true)
 wall(0,dividerZ-.06,first and 4 or 3,dividerZ)
 if joinedRight then wall(10,dividerZ-.06,13,dividerZ)else wall(10,4.9,13,5.05)end
 wall(-.06,dividerZ,0,15);wall(13,dividerZ,13.06,15)
 -- Room-facing courses reach the real wall top; narrow cap closes the rear.
 for _,q in ipairs(p.ownedWallCells)do local c=ctx:at(q[1],q[2]);if q[2]>=rear and M.owns(ctx,c,q[1],q[2])then
  local a,b=q[1],q[1]+1
  if first and q[2]<dividerZ then a,b=math.max(a,left),math.min(b,right)end
  if b>a then
   local r=e.underRect(q[2]<3 and 650 or q[2]<4 and 641 or q[2]==4 and joinedRight and 649 or q[2]<5 and 641 or 704)
   ctx:hquad(L,a,q[2],b,q[2]+1,g,e.subRect(r,a-q[1],0,b-q[1],1))
  end
 end end
 local endX=first and 3 or 2;local endCell=ctx:at(endX,4)
 if endCell and M.dividerEnd(ctx,endCell,endX,4)then ctx:hquad(L,endX,4,endX+1,5,g,e.underRect(joinedRight and 649 or 641))end
 if ctx.env.mapId=='FR_CELADON_CITY_DEPARTMENT_STORE_3F'then ctx:hquad(L,10,4,11,5,g,e.underRect(649))end
 -- Full native elevator leaf and header; the separate 1F/2F label stays floor art.
 local function panel(x,y,w,rows,z,bottom,top)
  for xx=0,w-1 do for yy=0,rows-1 do local c=ctx:at(x+xx,y+yy)
   if c then
    local a,b=math.max(5,yy*16),math.min(32,(yy+1)*16)
    local r=e.subRect(e.underRect(c.mid),0,(a-yy*16)/16,1,(b-yy*16)/16)
    local lo=bottom+(32-b)/27*(top-bottom);local hi=bottom+(32-a)/27*(top-bottom)
    ctx:vquad(L,x+xx,z,x+xx+1,z,lo,hi,r[1],r[3],r[2],r[4],0,0,1)
   end
  end end
 end
 panel(ex,0,3,2,rear,g,H)
 -- Signs share the native top-wall plane; no duplicate wall backing.
 for x in pairs(signs)do panel(x,0,1,2,rear,g,H)end
 ctx.stats.departmentThinWalls=1
end
return M
