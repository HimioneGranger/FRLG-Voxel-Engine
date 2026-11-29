-- Explicit native standing rows. Source top projection never adds wall height.
-- Room admission and complete source witnesses are owned by InteriorWallProfile.
local M={}
function M.paper(ctx,p,list,ax,az,bx,bz,g,y0,y1,s0,nx,ny,nz,column)
 local rows=p.wallSourceRows;local first,last=rows[1],rows[2]
 local dx,dz=bx-ax,bz-az;local len=math.sqrt(dx*dx+dz*dz)
 if len<1e-9 or y1<=y0 then return end
 local sourceX=column or p.paperSourceX
 if (ctx.env.mapId=='FR_ROUTE_11_EAST_ENTRANCE_2F' or ctx.env.mapId=='FR_ROUTE_12_NORTH_ENTRANCE_2F' or ctx.env.mapId=='FR_ROUTE_16_NORTH_ENTRANCE_2F' or ctx.env.mapId=='FR_ROUTE_18_EAST_ENTRANCE_2F' or ctx.env.mapId=='FR_ROUTE_15_WEST_ENTRANCE_2F') then
  if column==4 then sourceX=9 elseif column==8 then sourceX=3 end
 end
 local endS=s0+len;local k=math.floor(s0+1e-9)
 while k<endS-1e-9 do
  local sa,sb=math.max(s0,k),math.min(endS,k+1)
  local xa,za=ax+dx*(sa-s0)/len,az+dz*(sa-s0)/len
  local xb,zb=ax+dx*(sb-s0)/len,az+dz*(sb-s0)/len
  for tileRow=math.floor(first/16),math.floor((last-1)/16)do
   local a,b=math.max(first,tileRow*16),math.min(last,(tileRow+1)*16)
   local top,bottom=g+ctx.WH*(last-a)/(last-first),g+ctx.WH*(last-b)/(last-first)
   local lo,hi=math.max(y0,bottom),math.min(y1,top)
   if hi>lo+1e-9 then
    local c=ctx:at(sourceX,tileRow);assert(c,'Missing projected wallpaper source')
    local mid=c.mid
    if column==nil and(ctx.env.mapId=='FR_CELADON_CITY_GAME_CORNER'or ctx.env.mapId=='FR_CELADON_CITY_GAME_CORNER_PRIZE_ROOM')then mid=tileRow==0 and 641 or 649 end
    if column==nil and ctx.env.mapId:match('^FR_CINNABAR_ISLAND_POKEMON_LAB_')then mid=tileRow==0 and 105 or 113 end
    local r=ctx.env.underRect(mid)
    local t=a+(top-hi)/(top-bottom)*(b-a)-tileRow*16
    local v=a+(top-lo)/(top-bottom)*(b-a)-tileRow*16
    local u,U=sa-k,sb-k
    if (column==nil or ctx.env.mapId=='FR_FUCHSIA_CITY_SAFARI_ZONE_ENTRANCE')and p.paperTexelColumn then u=(p.paperTexelColumn+.5)/16;U=u end
    local uv=ctx.env.subRect(r,u,t/16,U,v/16)
    ctx:vquad(list,xa,za,xb,zb,lo,hi,uv[1],uv[3],uv[2],uv[4],nx,ny,nz)
   end
  end
  k=k+1
 end
end
function M.bind(ctx,p)
 ctx.paper=function(self,...)return M.paper(self,p,...)end
end
return M
