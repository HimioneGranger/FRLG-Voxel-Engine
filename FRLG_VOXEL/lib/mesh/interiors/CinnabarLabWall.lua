local M={}
function M.admitted(ctx)return ctx.env.mapId:match('^FR_CINNABAR_ISLAND_POKEMON_LAB_')~=nil end
function M.emit(ctx,p)
 local entry=ctx.env.mapId:match('ENTRANCE$')~=nil
 local cornerReturns=ctx.env.mapId:match('LOUNGE$') or ctx.env.mapId:match('EXPERIMENT_ROOM$')
 local L=ctx.env.opaque;local O=ctx.env.over;local g=.75;local H=g+ctx.WH
 local function strip(x,z,X,Z,col,sourceY,nx,nz,plain)
  local len=math.sqrt((X-x)^2+(Z-z)^2)
  for k=0,math.ceil(len)-1 do for row=6,29 do
   local c=ctx:at(col,math.floor((sourceY+row)/16));local mid=plain and(row<16 and 105 or 113)or c.mid
   local layers=plain and{'under'}or{'under','over'}
   for _,layer in ipairs(layers)do
    local rr=(layer=='over'and ctx.env.overRect or ctx.env.underRect)(mid)
    if rr then
    local r=ctx.env.subRect(rr,0,((sourceY+row)%16)/16,1,((sourceY+row)%16+1)/16)
    local a,b=k/len,math.min(k+1,len)/len
    ctx:vquad(layer=='over'and O or L,x+(X-x)*a,z+(Z-z)*a,x+(X-x)*b,z+(Z-z)*b,g+ctx.WH*(29-row)/24,g+ctx.WH*(30-row)/24,r[1],r[3],r[2],r[4],nx,0,nz)
    end
   end
  end end
 end
 local function segment(x,z,X,Z,nx,nz,col,sy,plain)
  strip(x,z,X,Z,col or 2,sy or 0,nx,nz,plain)
  strip(X-nx*.06,Z-nz*.06,x-nx*.06,z-nz*.06,2,0,-nx,-nz,true)
  ctx:hquad(L,math.min(x,X)-math.abs(nx)*.06,math.min(z,Z)-math.abs(nz)*.06,math.max(x,X)+math.abs(nx)*.002,math.max(z,Z)+math.abs(nz)*.002,H,ctx:capUv())
 end
 local width=entry and 28 or 15
 for x=0,(entry and 9 or 15)-1 do
  local plain=not entry or x==1 or x==7
  if ctx.env.mapId:match('LOUNGE$')and(x==5 or x==7 or x==9)then plain=false end
  segment(x,1,x+1,1,0,1,x,0,plain)
 end
 segment(0,1,0,10,1,0,2,0,true)
 if entry then
  segment(9,1,9,5,-1,0,2,0,true)
  for x=9,27 do segment(x,5,x+1,5,0,1,x,64,not(x==12 or x==18 or x==24))end
  segment(28,5,28,10,-1,0,2,0,true)
 else segment(15,1,15,10,-1,0,2,0,true)end
 -- Native pillar feet project eight pixels below the adjacent wall foot.
 -- Carry full-height courses around a half-tile return, not upright cap art.
 local posts={}
 if entry then posts={{9.5,10.5,5},{15.5,16.5,5},{21.5,22.5,5},{27.5,28,5}}
 elseif cornerReturns then posts={{0,.5,1},{14.5,15,1}}end
 for _,b in ipairs(posts)do
  local x,X,z=b[1],b[2],b[3];local Z=z+.5
  strip(x,Z,X,Z,2,0,0,1,true)
  strip(x,z,x,Z,2,0,-1,0,true)
  strip(X,Z,X,z,2,0,1,0,true)
  ctx:hquad(L,x,z,X,Z,H,ctx:capUv())
 end
 if entry then
  -- Original projected post feet are no longer ground artwork.
  for _,x in ipairs{9,10,15,16,21,22,27}do ctx:hquad(L,x,6,x+1,7,g+.006,ctx.env.underRect(129))end
 elseif cornerReturns then
  for _,x in ipairs{0,14}do ctx:hquad(L,x,2,x+1,3,g+.006,ctx.env.underRect(129))end
 end
 -- Restore floor only in the deprojected native wall foot, preserving void.
 for _,q in ipairs(p.ownedWallCells)do
  local x,y=q[1],q[2];local start=entry and x>=9 and 5 or 1
  if y>=start and y<10 then ctx:hquad(L,x,y,x+1,y+1,g,ctx.env.underRect(129))end
 end
 ctx.stats.cinnabarLabShell=1
end
return M
