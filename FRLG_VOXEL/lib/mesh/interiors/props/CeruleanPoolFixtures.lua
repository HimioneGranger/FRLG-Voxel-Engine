-- Exact Cerulean pool source ownership. Render-only: native attributes and
-- the intentional water/deck height difference remain untouched.
local M={geometry={startHeight=.5,railWidth=.09}}
local admitted=setmetatable({},{__mode='k'})
local replacement={
 [672]=641,[680]=649,[710]=665,[718]=641,
 [723]=657,[676]=697,[684]=705,
 [659]=657,[688]=657,[695]=657,[699]=657,[700]=657,[701]=657,
 [702]=657,[703]=657,[707]=657,[711]=657,[667]=665,
}
function M.admitted(ctx)
 if ctx.mapId~='FR_CERULEAN_CITY_GYM' or ctx.pair~='building__rom_082d4d1c' then return false end
 if admitted[ctx]~=nil then return admitted[ctx] end
 local a=ctx.env.atlas
 if not a or not a.texels then admitted[ctx]=false;return false end
 local D=ctx.env.require('mesh/interiors/props/CeruleanPoolData')
 for _,s in ipairs(D.cells)do
  local c=ctx:at(s[1],s[2]);if not c or c.mid~=s[3]then admitted[ctx]=false;return false end
 end
 for _,w in ipairs(D.witnesses)do for j,layer in ipairs{'under','over'}do
  local t=a.texels(w[1],layer)
  if not t and j==1 then admitted[ctx]=false;return false end
  local h=17;for i=1,256 do h=(h*33+(t and t[i]or -1)+2)%2147483647 end
  if h~=w[j+1]then admitted[ctx]=false;return false end
 end end
 -- These are actual native render tiers, not an assumed global room floor.
 for _,p in ipairs{{3,4,.75},{3,5,.25},{13,4,.75},{13,5,.25},
   {3,17,.25},{3,18,.75},{13,17,.25},{13,18,.75},{8,6,.75},{8,7,.75}}do
  local c=ctx:at(p[1],p[2]);if not c or math.abs((c.hgt or -99)-p[3])>1e-8 then admitted[ctx]=false;return false end
 end
 admitted[ctx]=true;return true
end
function M.classify(ctx)
 if not M.admitted(ctx)then return end
 local D=ctx.env.require('mesh/interiors/props/CeruleanPoolData')
 local changed,planks=0,0
 for _,s in ipairs(D.cells)do local c=ctx:at(s[1],s[2]);local donor=replacement[c.mid]
  if donor then
   ctx:set(c,'groundMid',donor);ctx:set(c,'suppressDecal',true)
   ctx:set(c,'ceruleanPoolFixture',true);changed=changed+1
  end
  if c.plank then
   ctx:set(c,'poolMid',657)
   -- Existing dark native plank/support pigment, on every support face.
   -- Post dimensions are unchanged. The edge has its own native trim below.
   ctx:set(c,'poolStiltTexel',{692,7,15})
   -- Repeat the existing pale upper lip/dark lower trim around every edge.
   -- Only its native material column changes; top and slab thickness stay.
   ctx:set(c,'poolEdgeColumn',{692,7})
   planks=planks+1
  end
 end
 return{changed=changed,planks=planks,water=.25,deck=.75}
end
function M.emit(ctx,state)
 local list,newV=ctx:buffer('opaque'),ctx:newVfn()
 local first=#list
 local function rect(mid,x0,y0,x1,y1)
  local r=assert(ctx.env.underRect(mid),'Cerulean pool native donor absent')
  local aw,ah=ctx.env.atlas.w,ctx.env.atlas.h
  -- Native atlas rectangles already carry a tiny sampling inset. Use actual
  -- pixel coordinates, matching the original authored pixel ownership.
  local ox,oy=math.floor(r[1]*aw),math.floor(r[2]*ah)
  local inset=1/32
  return{(ox+x0+inset)/aw,(oy+y0+inset)/ah,(ox+x1-inset)/aw,(oy+y1-inset)/ah}
 end
 local function pigment(mid,x,y)
  local r=assert(ctx.env.underRect(mid));local aw,ah=ctx.env.atlas.w,ctx.env.atlas.h
  local u=(math.floor(r[1]*aw)+x+.5)/aw;local v=(math.floor(r[2]*ah)+y+.5)/ah
  return{u,v,u,v}
 end
 local function quad(p,uv,n)
  local a,b,c=p[1],p[2],p[3]
  local ax,ay,az=b[1]-a[1],b[2]-a[2],b[3]-a[3]
  local bx,by,bz=c[1]-a[1],c[2]-a[2],c[3]-a[3]
  if (ay*bz-az*by)*n[1]+(az*bx-ax*bz)*n[2]+(ax*by-ay*bx)*n[3]<0 then
   p={p[1],p[4],p[3],p[2]};uv={uv[1],uv[4],uv[3],uv[2]}
  end
  for _,j in ipairs{1,2,3,1,3,4}do local q=p[j];local u=uv[j]
   list[#list+1]=newV(q[1],q[2],q[3],u[1],u[2],n[1],n[2],n[3])
  end
 end
 local function face(p,r,n)quad(p,{{r[1],r[2]},{r[3],r[2]},{r[3],r[4]},{r[1],r[4]}},n)end
 local function box(x0,x1,z0,z1,y0,y1,r,front)
  face({{x0,y1,z0},{x1,y1,z0},{x1,y1,z1},{x0,y1,z1}},r,{0,1,0})
  face({{x0,y0,z1},{x1,y0,z1},{x1,y0,z0},{x0,y0,z0}},r,{0,-1,0})
  face({{x0,y1,z1},{x1,y1,z1},{x1,y0,z1},{x0,y0,z1}},front or r,{0,0,1})
  face({{x1,y1,z0},{x0,y1,z0},{x0,y0,z0},{x1,y0,z0}},r,{0,0,-1})
  face({{x0,y1,z0},{x0,y1,z1},{x0,y0,z1},{x0,y0,z0}},r,{-1,0,0})
  face({{x1,y1,z1},{x1,y1,z0},{x1,y0,z0},{x1,y0,z1}},r,{1,0,0})
 end
 -- Four real ladders: thin paired rails hook over the deck into the water;
 -- two separate rungs, open gaps, no upright sprite slabs.
 local metal=pigment(672,1,12)
 local highlight=pigment(672,2,13)
 local dark=pigment(672,1,8)
 local half=M.geometry.railWidth/2
 assert(half>=.025 and half<=.075,'Cerulean ladder rail width outside reviewed limits')
 for _,p in ipairs{{3,5,1},{13,5,1},{3,18,-1},{13,18,-1}}do
  local x,edge,dir=p[1],p[2],p[3]
  local wet=edge+dir*.15;local dry=edge-dir*.20
  for _,xx in ipairs{x+.125,x+.875}do
   box(xx-half,xx+half,wet-half,wet+half,state.water-.10,state.deck+.295,metal,highlight)
   box(xx-half,xx+half,dry-half,dry+half,state.deck,state.deck+.295,metal,highlight)
   box(xx-half,xx+half,math.min(wet,dry)-half,math.max(wet,dry)+half,state.deck+.295,state.deck+.385,dark,highlight)
  end
  for _,yy in ipairs{state.water+.15,state.water+.36}do
   box(x+.125+half,x+.875-half,wet-half,wet+half,yy-.04,yy+.04,metal,highlight)
  end
 end
 -- Native top rows13..32 span three OVER-free pixels in723 and16 in676.
 -- The numbered front is684 rows0..8. Floor rows8..16 never enter the block.
 -- Its source contact is7.5; the .5 tall front lifts the top projection back
 -- to6.3125 rather than folding the complete48px crop onto a floor slab.
 local x0,x1,z0,z1=8,9,6.3125,7.5
 assert(M.geometry.startHeight>=.25 and M.geometry.startHeight<=.75,'Cerulean block height outside reviewed limits')
 local y0,y1=state.deck,state.deck+M.geometry.startHeight
 local side=pigment(684,2,2);local outline=pigment(684,0,2)
 face({{x0,y1,z0},{x1,y1,z0},{x1,y1,6.5},{x0,y1,6.5}},rect(723,0,13,16,16),{0,1,0})
 face({{x0,y1,6.5},{x1,y1,6.5},{x1,y1,z1},{x0,y1,z1}},rect(676,0,0,16,16),{0,1,0})
 face({{x0,y1,z1},{x1,y1,z1},{x1,y0,z1},{x0,y0,z1}},rect(684,0,0,16,8),{0,0,1})
 -- Inferred closed side/rear housing uses the native blue-grey casing,
 -- with complete narrow dark border courses, never repeated numbered fronts.
 face({{x0,y0,z0},{x1,y0,z0},{x1,y0,z1},{x0,y0,z1}},outline,{0,-1,0})
 for _,q in ipairs{{x0,{-1,0,0}},{x1,{1,0,0}}}do local x,n=q[1],q[2]
  local zs={z0,z0+.0625,z1-.0625,z1};local ys={y0,y0+.0625,y1}
  for j=1,2 do for i=1,3 do local r=(j==1 or i~=2)and outline or side
   face({{x,ys[j+1],zs[i]},{x,ys[j+1],zs[i+1]},{x,ys[j],zs[i+1]},{x,ys[j],zs[i]}},r,n)
  end end
 end
 face({{x1,y1,z0},{x0,y1,z0},{x0,y0,z0},{x1,y0,z0}},side,{0,0,-1})
 state.vertices=#list-first
end
return M
