-- Exact Route2 shared layout. Frame art is the native north aperture shifted three cells.
local V=...
local Gate=V.require('mesh/interiors/GatePassageWall')
local M={}
local ROOMS={FR_ROUTE_2_EAST_BUILDING=true,FR_ROUTE_2_VIRIDIAN_FOREST_NORTH_ENTRANCE=true,FR_ROUTE_2_VIRIDIAN_FOREST_SOUTH_ENTRANCE=true}
function M.admitted(ctx)return ROOMS[ctx.mapId or ctx.env.mapId]or false end
local function frame(ctx,L,left,right,z,nz,g)
 local donor={WH=ctx.WH,env=ctx.env}
 function donor:at(x,y)return ctx:at(x+3,y)end
 function donor:newVfn()return ctx:newVfn()end
 return Gate.frame(donor,L,left,right,z,nz,g)
end
function M.emit(ctx,p)
 local L=ctx.env.opaque;local z,g=2,.75;local rear=z-ctx.ins
 local function paper(a,b,zz,lo,hi,nz,col)ctx:paper(L,a,zz,b,zz,g,g+lo,g+hi,0,0,0,nz,col)end
 local opening,head=frame(ctx,L,6.5,8.5,z,1,g)
 for x=1,13 do
  local col=(x==1 or x==5 or x==9 or x==13 or x>=6 and x<=8)and 4 or x
  if x<6 or x>8 then paper(x,x+1,z,0,ctx.WH,1,col)
  elseif x==6 then paper(6,6.5,z,0,ctx.WH,1,4)
  elseif x==8 then paper(8.5,9,z,0,ctx.WH,1,4)end
 end
 paper(6.5,8.5,z,head,ctx.WH,1,4)
 paper(6.5,1,rear,0,ctx.WH,-1,4);paper(14,8.5,rear,0,ctx.WH,-1,4);paper(8.5,6.5,rear,opening,ctx.WH,-1,4)
 ctx:paper(L,1,rear,1,z,g,g,g+ctx.WH,0,-1,0,0);ctx:paper(L,14,z,14,rear,g,g,g+ctx.WH,0,1,0,0)
 local cap=ctx:capUv();if cap then ctx:hquad(L,1,rear,14,z,g+ctx.WH,cap)end
 ctx.stats.profileNorthColumns=13;ctx.stats.profileGatePassages=1;ctx.stats.profileGateNorthOpening={6.5,8.5,g,g+opening,z}
end
function M.buildSlot(ctx,slot,st)
 if not M.admitted(ctx)or slot.kind~='gap'or slot.face~='S'or slot.x0~=7 or slot.x1~=8 then return false end
 local grp=ctx:group('door',slot.plane,'Route2NativePassage');local L=grp.list;local first=#L
 local opening,head,left,right=frame(ctx,L,slot.x0,slot.x1,slot.z,-1,slot.g)
 ctx:paper(L,slot.x1,slot.z,slot.x0,slot.z,slot.g,slot.g+head,slot.g+ctx.WH,0,0,0,-1)
 local tris=(#L-first)/3;slot.built=true;slot.style='native-open-passage';slot.styleFrom='Route2 native north aperture'
 slot.door={face='S',p=slot.z,g=slot.g,openings={{left,right}},list='roomShell',group=grp.id,tris=tris}
 st.built=st.built+1;st.byStyle[slot.style]=(st.byStyle[slot.style]or 0)+1;st.shellTris=st.shellTris+tris
 return true
end
return M
