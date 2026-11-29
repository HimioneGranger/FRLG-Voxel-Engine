-- Four exact-admitted elevators. Source13..48 is upright;8..13 is cap.
local M={}
local ROOMS={FR_CELADON_CITY_DEPARTMENT_STORE_ELEVATOR=true,FR_ROCKET_HIDEOUT_ELEVATOR=true,FR_SILPH_CO_ELEVATOR=true,FR_TRAINER_TOWER_ELEVATOR=true}
function M.admitted(ctx)return ROOMS[ctx.mapId or ctx.env.mapId]or false end
function M.paper(ctx,p,L,ax,az,bx,bz,g,y0,y1,s0,nx,ny,nz,column)
 local len=math.sqrt((bx-ax)^2+(bz-az)^2);if len<1e-9 then return end
 local source=column or 4;local finish=s0+len
 for k=math.floor(s0),math.ceil(finish)-1 do
  for px=0,15 do
   local a,b=math.max(s0,k+px/16),math.min(finish,k+(px+1)/16)
   if b>a then
    for py=13,47 do
     local top,bot=g+ctx.WH*(48-py)/35,g+ctx.WH*(47-py)/35
     local lo,hi=math.max(bot,y0),math.min(top,y1)
     if hi>lo then
      local sx=column and px or 12;local sy=py;local col=source
      -- Restore backing only under the separated native handrail. The control
      -- panel's backing is restored by the admitted plain north column0.
      local global=col*16+sx
      if py>=36 and py<40 and global>=11 and global<69 then sy=35 end
      local c=ctx:at(col,math.floor(sy/16));local r=ctx.env.underRect(c.mid)
      local uv=ctx.env.subRect(r,(sx+.5)/16,(sy%16+.5)/16,(sx+.5)/16,(sy%16+.5)/16)
      ctx:vquad(L,ax+(bx-ax)*(a-s0)/len,az+(bz-az)*(a-s0)/len,ax+(bx-ax)*(b-s0)/len,az+(bz-az)*(b-s0)/len,lo,hi,uv[1],uv[3],uv[2],uv[4],nx,ny,nz)
     end
    end
   end
  end
 end
end
function M.bind(ctx,p)if M.admitted(ctx)then ctx.paper=function(self,...)return M.paper(self,p,...)end end end
function M.emit(ctx)
 if not M.admitted(ctx)then return end
 local L=ctx.env.opaque;local g=.75;local z=3;local function height(py)return g+ctx.WH*(48-py)/35 end
 local function sample(x,y)
  local c=ctx:at(math.floor(x/16),math.floor(y/16));local r=ctx.env.underRect(c.mid)
  return ctx.env.subRect(r,(x%16+.5)/16,(y%16+.5)/16,(x%16+.5)/16,(y%16+.5)/16)
 end
 local function front(x0,y0,x1,y1,depth)
  for y=y0,y1-1 do for x=x0,x1-1 do
   local uv=sample(x,y);ctx:vquad(L,x/16,z+depth,(x+1)/16,z+depth,height(y+1),height(y),uv[1],uv[3],uv[2],uv[4],0,0,1)
  end end
 end
 local function box(x0,x1,y0,y1,depth,uv)
  ctx:vquad(L,x0,z,x0,z+depth,y0,y1,uv[1],uv[3],uv[2],uv[4],-1,0,0)
  ctx:vquad(L,x1,z+depth,x1,z,y0,y1,uv[1],uv[3],uv[2],uv[4],1,0,0)
  ctx:hquad(L,x0,z,x1,z+depth,y1,uv);ctx:hquad(L,x1,z,x0,z+depth,y0,uv,0,-1,0)
 end
 -- Shallow control housing: full native button face, no controls on returns.
 front(2,23,10,41,.06);box(2/16,10/16,height(41),height(23),.06,sample(3,30))
 -- Gold rail: one source front plus its pale upward lip. Depth is inferred.
 front(11,37,69,40,.10);box(11/16,69/16,height(40),height(37),.10,sample(20,38))
 ctx:hquad(L,11/16,z,69/16,z+.10,height(37)+.0001,sample(20,36))
 ctx.stats.elevatorControlPanel=1;ctx.stats.elevatorHandrail=1
end
return M
