local V=...
local Admission=V.require('data/InteriorWallProfile')
local M={}
local P={
 {name='ship_west_up',ship=true,pair='general__rom_082d4d94',anchor=693,beh=109,ox=-2,oy=-1,w=3,h=3,mids={{680,681,741},{688,689,693},{696,697,740}},rise=1.35,down=false},
 {name='ship_east_down',ship=true,pair='general__rom_082d4d94',anchor=924,beh=111,ox=-2,oy=-1,w=3,h=3,mids={{725,726,727},{683,684,924},{691,692,701}},rise=.60,down=true},
 {name='ship_2f_west_up',ship=true,pair='general__rom_082d4d94',anchor=936,beh=109,ox=-2,oy=-1,w=3,h=3,mids={{736,737,935},{688,689,936},{696,697,740}},rise=1.35,down=false},
 {name='ship_2f_down',ship=true,pair='general__rom_082d4d94',anchor=951,beh=110,ox=0,oy=0,w=3,h=2,mids={{951,952,953},{950,954,955}},rise=.60,down=true,mirror=true,short=true},
 {name='ship_3f_down',ship=true,pair='general__rom_082d4d94',anchor=957,beh=110,ox=0,oy=0,w=3,h=2,mids={{957,952,953},{956,954,955}},rise=.60,down=true,mirror=true,short=true},
 {name='ship_2f_east_up',ship=true,pair='general__rom_082d4d94',anchor=933,beh=108,ox=0,oy=-1,w=3,h=3,mids={{738,744,745},{933,752,753},{739,760,761}},rise=1.35,down=false,mirror=true},
 {name='ship_b1f_east_up',ship=true,pair='general__rom_082d4d94',anchor=930,beh=108,ox=0,oy=-1,w=3,h=3,mids={{852,744,745},{930,752,753},{853,928,929}},rise=1.35,down=false,mirror=true},
 {name='ship_captain_down',ship=true,pair='general__rom_082d4d94',anchor=916,beh=111,ox=-2,oy=-1,w=3,h=3,mids={{757,758,759},{683,684,916},{691,692,700}},rise=.60,down=true},
}
for _,p in ipairs({{["name"]="department_1_2",["room"]="FR_CELADON_CITY_DEPARTMENT_STORE_1F",["department"]=true,["ship"]=true,["pair"]="building__rom_082d4e6c",["anchor"]=874,["beh"]=109,["ox"]=-2,["oy"]=-1,["w"]=3,["h"]=3,["mids"]={{864,865,651},{872,873,874},{880,881,882}},["rise"]=1.35,["down"]=false,["mirror"]=false},{["name"]="department_2_1",["room"]="FR_CELADON_CITY_DEPARTMENT_STORE_2F",["department"]=true,["ship"]=true,["pair"]="building__rom_082d4e6c",["anchor"]=862,["beh"]=111,["ox"]=-2,["oy"]=-1,["w"]=3,["h"]=3,["mids"]={{651,651,651},{665,666,862},{673,674,675}},["rise"]=0.6,["down"]=true,["mirror"]=false},{["name"]="department_2_9",["room"]="FR_CELADON_CITY_DEPARTMENT_STORE_2F",["department"]=true,["ship"]=true,["pair"]="building__rom_082d4e6c",["anchor"]=863,["beh"]=108,["ox"]=0,["oy"]=-1,["w"]=3,["h"]=3,["mids"]={{651,669,670},{863,677,663},{676,667,668}},["rise"]=1.35,["down"]=false,["mirror"]=true},{["name"]="department_3_1",["room"]="FR_CELADON_CITY_DEPARTMENT_STORE_3F",["department"]=true,["ship"]=true,["pair"]="building__rom_082d4e6c",["anchor"]=874,["beh"]=109,["ox"]=-2,["oy"]=-1,["w"]=3,["h"]=3,["mids"]={{864,865,651},{872,873,874},{880,881,882}},["rise"]=1.35,["down"]=false,["mirror"]=false},{["name"]="department_3_9",["room"]="FR_CELADON_CITY_DEPARTMENT_STORE_3F",["department"]=true,["ship"]=true,["pair"]="building__rom_082d4e6c",["anchor"]=875,["beh"]=110,["ox"]=0,["oy"]=-1,["w"]=3,["h"]=3,["mids"]={{651,651,651},{875,876,877},{883,884,885}},["rise"]=0.6,["down"]=true,["mirror"]=true},{["name"]="department_4_1",["room"]="FR_CELADON_CITY_DEPARTMENT_STORE_4F",["department"]=true,["ship"]=true,["pair"]="building__rom_082d4e6c",["anchor"]=862,["beh"]=111,["ox"]=-2,["oy"]=-1,["w"]=3,["h"]=3,["mids"]={{651,651,651},{665,666,862},{673,674,675}},["rise"]=0.6,["down"]=true,["mirror"]=false},{["name"]="department_4_9",["room"]="FR_CELADON_CITY_DEPARTMENT_STORE_4F",["department"]=true,["ship"]=true,["pair"]="building__rom_082d4e6c",["anchor"]=863,["beh"]=108,["ox"]=0,["oy"]=-1,["w"]=3,["h"]=3,["mids"]={{651,669,670},{863,677,663},{676,667,668}},["rise"]=1.35,["down"]=false,["mirror"]=true},{["name"]="department_5_1",["room"]="FR_CELADON_CITY_DEPARTMENT_STORE_5F",["department"]=true,["ship"]=true,["pair"]="building__rom_082d4e6c",["anchor"]=874,["beh"]=109,["ox"]=-2,["oy"]=-1,["w"]=3,["h"]=3,["mids"]={{864,865,651},{872,873,874},{880,881,882}},["rise"]=1.35,["down"]=false,["mirror"]=false},{["name"]="department_5_9",["room"]="FR_CELADON_CITY_DEPARTMENT_STORE_5F",["department"]=true,["ship"]=true,["pair"]="building__rom_082d4e6c",["anchor"]=875,["beh"]=110,["ox"]=0,["oy"]=-1,["w"]=3,["h"]=3,["mids"]={{651,651,651},{875,876,877},{883,884,885}},["rise"]=0.6,["down"]=true,["mirror"]=true}})do P[#P+1]=p end
function M.find(env,W,H,at)
 if not(env.mapId:match('^FR_SSANNE_')or env.mapId:match('^FR_CELADON_CITY_DEPARTMENT_STORE_[1-5]F$'))or not Admission.forEnv(env)then return {}end
 local out={}
 for y=0,H-1 do for x=0,W-1 do local c=at(x,y)
  for _,p in ipairs(P)do if c and c.mid==p.anchor and c.beh==p.beh and(not p.room or p.room==env.mapId)then
   local cells,ok={},true
   for dy=0,p.h-1 do for dx=0,p.w-1 do local q=at(x+p.ox+dx,y+p.oy+dy)
    if not q or q.mid~=p.mids[dy+1][dx+1] then ok=false end
    cells[#cells+1]=q
   end end
   if ok then out[#out+1]={profile=p,x=x+p.ox,y=y+p.oy,anchor=c,cells=cells} end
  end end
 end end
 return out
end
function M.bounds(a,ox,oz)
 local x=(ox or 0)+a.x;local z=(oz or 0)+a.y
 if a.profile.short then z=z-1 end
 if a.profile.mirror then x=x+.75 end
 return {x0=x,x1=x+(a.profile.down and 2.25 or 2.125),z0=z+1.04,z1=z+1.96,openingZ0=z+1,openingZ1=z+2}
end
function M.emit(a,ctx)
 local p=a.profile;local g=ctx.ground or .75;local b=M.bounds(a,ctx.originX,ctx.originZ)
 -- Pigments witnessed in the west stair source, never floor/wall colors.
 local colors={white={680,0,3},dark={680,1,0},edge={680,0,0},rail={680,4,0},body={688,0,12}}
 if p.department then colors={white={864,0,10},dark={864,0,1},edge={864,0,1},rail={872,0,3},body={864,0,0}}end
 local function quad(points,col,n)
  if p.mirror then for _,v in ipairs(points)do v[1]=b.x0+b.x1-v[1]end;n={-n[1],n[2],n[3]};points={points[4],points[3],points[2],points[1]}end
  local q=colors[col];local u=(q[2]+.5)/16;local v=(q[3]+.5)/16
  ctx.emitQuad(points,q[1],'under',{u,v,u,v},n)
 end
 local function box(x0,y0,z0,x1,y1,z1,col,top)
  if y1<=y0 then return end
  quad({{x0,y1,z0},{x1,y1,z0},{x1,y1,z1},{x0,y1,z1}},top or col,{0,1,0})
  quad({{x0,y1,z1},{x1,y1,z1},{x1,y0,z1},{x0,y0,z1}},col,{0,0,1})
  quad({{x1,y1,z0},{x0,y1,z0},{x0,y0,z0},{x1,y0,z0}},col,{0,0,-1})
  quad({{x0,y1,z0},{x0,y1,z1},{x0,y0,z1},{x0,y0,z0}},col,{-1,0,0})
  quad({{x1,y1,z1},{x1,y1,z0},{x1,y0,z0},{x1,y0,z1}},col,{1,0,0})
 end
 local n=p.down and 5 or 8;local dx=(b.x1-b.x0)/n
 local function height(i)return p.down and (g-p.rise*(1-i/n)) or (g+p.rise*(1-i/n))end
 for i=0,n-1 do
  local x0=b.x0+i*dx;local x1=x0+dx;local h=math.max(height(i),height(i+1))
  quad({{x0,h,b.openingZ0},{x1,h,b.openingZ0},{x1,h,b.openingZ1},{x0,h,b.openingZ1}},'white',{0,1,0})
  local lip=p.down and x0 or x1-.025
  quad({{lip,h+.001,b.openingZ0},{lip+.025,h+.001,b.openingZ0},{lip+.025,h+.001,b.openingZ1},{lip,h+.001,b.openingZ1}},'edge',{0,1,0})
  local x=p.down and x0 or x1;local low=math.min(height(i),height(i+1))
  quad({{x,h,b.openingZ0},{x,h,b.openingZ1},{x,low,b.openingZ1},{x,low,b.openingZ0}},'dark',{p.down and -1 or 1,0,0})
  if p.down then
   for _,z in ipairs{b.openingZ0,b.openingZ1}do
    quad({{x0,g,z},{x1,g,z},{x1,h,z},{x0,h,z}},'body',{0,0,z==b.openingZ0 and 1 or -1})
   end
  else
   quad({{x0,h,b.openingZ1},{x1,h,b.openingZ1},{x1,g,b.openingZ1},{x0,g,b.openingZ1}},'body',{0,0,1})
   quad({{x1,h,b.openingZ0},{x0,h,b.openingZ0},{x0,g,b.openingZ0},{x1,g,b.openingZ0}},'body',{0,0,-1})
  end
 end
 if p.down then
  quad({{b.x0,g,b.openingZ0},{b.x0,g,b.openingZ1},{b.x0,height(0),b.openingZ1},{b.x0,height(0),b.openingZ0}},'body',{1,0,0})
 end
 -- Descending rails stay at deck height; ascending rails follow the native slope.
 for _,z in ipairs{b.openingZ0+.025,b.openingZ1-.025}do
  local function ry(i)return p.down and g+.42 or math.min(g+p.rise,height(i)+p.rise/n)+.55 end
  for i=0,n-1 do
   local x0=b.x0+i*dx;local x1=x0+dx;local y0,y1=ry(i),ry(i+1);local t=.045
   quad({{x0,y0,z-t},{x1,y1,z-t},{x1,y1,z+t},{x0,y0,z+t}},'rail',{0,1,0})
   quad({{x0,y0,z+t},{x1,y1,z+t},{x1,y1-.07,z+t},{x0,y0-.07,z+t}},'edge',{0,0,1})
   quad({{x1,y1,z-t},{x0,y0,z-t},{x0,y0-.07,z-t},{x1,y1-.07,z-t}},'dark',{0,0,-1})
   local px=x0+.04;local base=p.down and g or math.max(height(i),height(i+1))
   box(px-.025,base,z-.025,px+.025,ry(i)-.065,z+.025,'edge','rail')
  end
  box(b.x1-.05,p.down and g or height(n-1),z-.025,b.x1,ry(n),z+.025,'edge','rail')
 end
 return {name=p.name,steps=n,collisionChanged=false}
end
return M
