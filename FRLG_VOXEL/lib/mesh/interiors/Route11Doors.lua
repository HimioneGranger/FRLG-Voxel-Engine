-- The approved Route5/6 native gate passage, rotated onto Route11 side walls.
local V=...
local Gate=V.require('mesh/interiors/GatePassageWall')
local M={}
local SOURCE={{648,649,650},{656,657,658}}
function M.buildSlot(ctx,slot,st)
 if (ctx.mapId~='FR_ROUTE_7_EAST_ENTRANCE'and ctx.mapId~='FR_ROUTE_8_WEST_ENTRANCE')and ((ctx.mapId~='FR_ROUTE_11_EAST_ENTRANCE_1F'and ctx.mapId~='FR_ROUTE_18_EAST_ENTRANCE_1F')and ctx.mapId~='FR_ROUTE_15_WEST_ENTRANCE_1F'and ctx.mapId~='FR_ROUTE_16_NORTH_ENTRANCE_1F')or slot.kind~='gap'or(slot.face~='W'and slot.face~='E')then return false end
 if ctx.mapId=='FR_ROUTE_16_NORTH_ENTRANCE_1F'then
  if not((slot.z0==3 and slot.z1==4)or(slot.z0==12 and slot.z1==13))then return false end
 elseif ctx.mapId=='FR_ROUTE_7_EAST_ENTRANCE'or ctx.mapId=='FR_ROUTE_8_WEST_ENTRANCE'then
  if slot.z0~=5 or slot.z1~=6 then return false end
 elseif slot.z0~=6 or slot.z1~=7 then return false end
 local grp=ctx:group('door',slot.plane,'Route11NativeGateDoor');local L=grp.list;local first=#L
 local nx=slot.face=='W'and 1 or -1;local center=(slot.z0+slot.z1)*.5;local width=slot.z1-slot.z0
 local newV=ctx:newVfn()
 local donor={WH=ctx.WH,env=ctx.env}
 function donor:at(x,y)
  local row=SOURCE[y+1];local mid=row and row[x-2]
  assert(mid,'Native gate frame source outside witnessed crop')
  return{mid=mid}
 end
 function donor:newVfn()
  return function(x,y,z,u,v,ax,ay,az)
   return newV(slot.x+nx*z,y,center-nx*x,u,v,nx*az,ay,-nx*ax)
  end
 end
 local opening,head,left,right=Gate.frame(donor,L,-width*.5,width*.5,0,1,slot.g)
 ctx:paper(L,slot.x,slot.z0,slot.x,slot.z1,slot.g,slot.g+head,slot.g+ctx.WH,0,nx,0,0)
 local tris=(#L-first)/3
 slot.built=true;slot.style='native-open-passage';slot.styleFrom='shared Route5/6 gate art'
 slot.door={face=slot.face,p=slot.x,g=slot.g,openings={{center-width*.5,center+width*.5}},list='roomShell',group=grp.id,tris=tris}
 st.built=st.built+1;st.byStyle[slot.style]=(st.byStyle[slot.style]or 0)+1;st.shellTris=st.shellTris+tris
 return true
end
return M
