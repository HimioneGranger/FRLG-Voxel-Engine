-- Route12 native north-south gate. Reuse approved passage construction;
-- donor columns are shifted one cell relative to Route5/6, not scaled art.
local V=...
local Gate=V.require('mesh/interiors/GatePassageWall')
local M={}
function M.admitted(ctx)return ctx.mapId=='FR_ROUTE_12_NORTH_ENTRANCE_1F' end
local function donor(ctx)
 local d={env=ctx.env,WH=ctx.WH}
 function d:at(x,y)return ctx:at(x+1,y)end
 function d:newVfn()return ctx:newVfn()end
 return d
end
function M.paper(ctx,L,ax,az,bx,bz,g,y0,y1,s0,nx,ny,nz,column)
 local dx,dz=bx-ax,bz-az;local len=math.sqrt(dx*dx+dz*dz)
 if len<1e-9 or y1<=y0 then return end
 local k=math.floor(s0);local final=s0+len
 while k<final-1e-9 do local sa,sb=math.max(s0,k),math.min(final,k+1)
  for _,band in ipairs{{5,16},{16,24},{24,30}}do
   local a,b=band[1],band[2];local row=math.floor(a/16)
   local top,bot=g+ctx.WH*(30-a)/25,g+ctx.WH*(30-b)/25
   local lo,hi=math.max(y0,bot),math.min(y1,top)
   if hi>lo then
    local x=column or 3;local u,U=sa-k,sb-k
    if a>=24 and (x==2 or x==8)then x=3;u=8.5/16;U=u end
    local c=assert(ctx:at(x,row));local r=ctx.env.underRect(c.mid)
    local t=a+(top-hi)/(top-bot)*(b-a)-row*16;local v=a+(top-lo)/(top-bot)*(b-a)-row*16
    local uv=ctx.env.subRect(r,u,t/16,U,v/16)
    ctx:vquad(L,ax+dx*(sa-s0)/len,az+dz*(sa-s0)/len,ax+dx*(sb-s0)/len,az+dz*(sb-s0)/len,lo,hi,uv[1],uv[3],uv[2],uv[4],nx,ny,nz)
   end
  end
  k=k+1
 end
end
function M.bind(ctx)ctx.paper=function(self,...)return M.paper(self,...)end end
function M.emit(ctx,p)
 local L=ctx.env.opaque;local g,z=.75,2;local left,right=4.5,6.5
 for x=0,10 do
  if x<4 or x>6 then M.paper(ctx,L,x,z,x+1,z,g,g,g+ctx.WH,0,0,0,1,x)end
 end
 -- Native windows are pixel-identical (20x13 crop); the left one belongs
 -- to the source OVER layer. Restore that exact crop on the standing wall.
 for _,xs in ipairs{{146,160},{160,166}}do for _,ys in ipairs{{10,16},{16,23}}do
  local x0,x1,y0,y1=xs[1],xs[2],ys[1],ys[2]
  local cx,cy=math.floor(x0/16),math.floor(y0/16)
  local c=ctx:at(cx,cy);local r=ctx.env.underRect(c.mid)
  local q=ctx.env.subRect(r,(x0-cx*16)/16,(y0-cy*16)/16,(x1-cx*16)/16,(y1-cy*16)/16)
  ctx:vquad(L,(x0-136)/16,z+.002,(x1-136)/16,z+.002,g+ctx.WH*(30-y1)/25,g+ctx.WH*(30-y0)/25,q[1],q[3],q[2],q[4],0,0,1)
 end end
 -- Continuous clean wallpaper around the native aperture, not another wall.
 local opening,head,innerLeft,innerRight=Gate.frame(donor(ctx),L,left,right,z,1,g)
 M.paper(ctx,L,4,z,left,z,g,g,g+ctx.WH,0,0,0,1)
 M.paper(ctx,L,right,z,7,z,g,g,g+ctx.WH,0,0,0,1)
 M.paper(ctx,L,left,z,right,z,g,g+head,g+ctx.WH,0,0,0,1)
 local back=z-ctx.ins
 M.paper(ctx,L,innerLeft,back,0,back,g,g,g+ctx.WH,0,0,0,-1)
 M.paper(ctx,L,11,back,innerRight,back,g,g,g+ctx.WH,0,0,0,-1)
 M.paper(ctx,L,innerRight,back,innerLeft,back,g,g+opening,g+ctx.WH,0,0,0,-1)
 M.paper(ctx,L,0,back,0,z,g,g,g+ctx.WH,0,-1,0,0)
 M.paper(ctx,L,11,z,11,back,g,g,g+ctx.WH,0,1,0,0)
 local cap=ctx:capUv();if cap then ctx:hquad(L,0,back,11,z,g+ctx.WH,cap)end
 ctx.stats.profileGatePassages=1;ctx.stats.profileNorthColumns=11
end
function M.buildSlot(ctx,slot,st)
 if not M.admitted(ctx)or slot.kind~='gap'or slot.face~='S'or slot.x0~=5 or slot.x1~=6 then return false end
 local group=ctx:group('door',slot.plane,'Route12NativeGateDoor');local L=group.list;local first=#L
 local opening,head,left,right=Gate.frame(donor(ctx),L,slot.x0,slot.x1,slot.z,-1,slot.g)
 M.paper(ctx,L,slot.x1,slot.z,slot.x0,slot.z,slot.g,slot.g+head,slot.g+ctx.WH,0,0,0,-1)
 local tris=(#L-first)/3;slot.built=true;slot.style='native-open-passage';slot.styleFrom='approved gate passage'
 slot.door={face='S',p=slot.z,g=slot.g,openings={{left,right}},list='roomShell',group=group.id,tris=tris}
 st.built=st.built+1;st.byStyle[slot.style]=(st.byStyle[slot.style]or 0)+1;st.shellTris=st.shellTris+tris
 return true
end
return M
