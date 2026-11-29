-- Center plant: source-owned leaf/stem cards and the established closed native pot.
-- Physical depth is inferred; no foliage or wall pixels are sampled as pot body.
local M={}
local rooms={["FR_CELADON_CITY_POKEMON_CENTER_1F"]=true,["FR_CERULEAN_CITY_POKEMON_CENTER_1F"]=true,["FR_CINNABAR_ISLAND_POKEMON_CENTER_1F"]=true,["FR_FIVE_ISLAND_POKEMON_CENTER_1F"]=true,["FR_FOUR_ISLAND_POKEMON_CENTER_1F"]=true,["FR_FUCHSIA_CITY_POKEMON_CENTER_1F"]=true,["FR_LAVENDER_TOWN_POKEMON_CENTER_1F"]=true,["FR_PEWTER_CITY_POKEMON_CENTER_1F"]=true,["FR_ROUTE_10_POKEMON_CENTER_1F"]=true,["FR_ROUTE_4_POKEMON_CENTER_1F"]=true,["FR_SAFFRON_CITY_POKEMON_CENTER_1F"]=true,["FR_SEVEN_ISLAND_POKEMON_CENTER_1F"]=true,["FR_SIX_ISLAND_POKEMON_CENTER_1F"]=true,["FR_THREE_ISLAND_POKEMON_CENTER_1F"]=true,["FR_TWO_ISLAND_POKEMON_CENTER_1F"]=true,["FR_VERMILION_CITY_POKEMON_CENTER_1F"]=true,["FR_VIRIDIAN_CITY_POKEMON_CENTER_1F"]=true}
local witnesses={{["empty"]=false,["hash"]=618931601,["layer"]="under",["mid"]=653},{["empty"]=true,["hash"]=924199531,["layer"]="over",["mid"]=653},{["empty"]=false,["hash"]=1273134058,["layer"]="under",["mid"]=660},{["empty"]=true,["hash"]=924199531,["layer"]="over",["mid"]=660},{["empty"]=false,["hash"]=565974448,["layer"]="under",["mid"]=723},{["empty"]=false,["hash"]=682748713,["layer"]="over",["mid"]=723}}
function M.admit(ctx)
 -- Explicit full-layout-equivalent rooms only; retain every native cell/texel witness.
 if not rooms[ctx.mapId] or ctx.pair~='network' then return false end
 for _,q in ipairs{{1,0,723},{1,1,653},{1,2,660}}do local c=ctx:at(q[1],q[2]);if not c or c.mid~=q[3]then return false end end
 for _,w in ipairs(witnesses)do local t=ctx.env.atlas.texels(w.mid,w.layer);if not t then if not w.empty then return false end else local h=17;for i=1,256 do h=(h*33+t[i]+2)%2147483647 end;if h~=w.hash then return false end end end
 return true
end
function M.emit(ctx,c)
 local list=ctx:buffer('opaque');local g=c.hgt or .75;local cx,cz=1.5,1.7;local f=ctx:newVfn()
 local function uv(x,y)local q=ctx:at(1,math.floor(y/16));local r=ctx.env.underRect(q.mid);return r[1]+(r[3]-r[1])*(x+.5)/16,r[2]+(r[4]-r[2])*(y%16+.5)/16 end
 local function tri(a,b,d,n,px,py)local u,v=uv(px,py);for _,q in ipairs{a,b,d}do list[#list+1]=f(q[1],q[2],q[3],u,v,n[1],n[2],n[3])end end
 local function quad(a,b,d,e,n,x,y)tri(a,b,d,n,x,y);tri(a,d,e,n,x,y)end
 local spans={{12,7,9},{13,6,10},{14,2,14},{15,2,14},{16,2,14},{17,2,14},{18,1,15},{19,0,16},{20,0,16},{21,2,14},{22,2,14},{23,1,15},{24,1,15},{25,1,15},{26,4,12},{27,5,11}}
 for y=28,33 do spans[#spans+1]={y,6,10}end
 local palette={[5395051]=true,[7062891]=true,[10878901]=true,[8092539]=true,[11375682]=true,[14075243]=true}
 for _,row in ipairs(spans)do local y,a,b=row[1],row[2],row[3];local q=ctx:at(1,math.floor(y/16));local t=ctx.env.atlas.texels(q.mid,'under')
  for x=a,b-1 do if palette[t[y%16*16+x+1]]then
   local l,r=(x-8)*.05,(x+1-8)*.05;local top=g+.3+(34-y)*.0477;local bot=top-.0477
   quad({cx+l,bot,cz},{cx+r,bot,cz},{cx+r,top,cz},{cx+l,top,cz},{0,0,1},x,y)
   quad({cx,bot,cz+l},{cx,bot,cz+r},{cx,top,cz+r},{cx,top,cz+l},{1,0,0},x,y)
  end end
 end
 local radius=.22;local bottom=.17;local top=g+.3
 for i=0,15 do
  local a,b=i*math.pi/8,(i+1)*math.pi/8;local ax,az=math.cos(a),math.sin(a);local bx,bz=math.cos(b),math.sin(b);local n={math.cos((a+b)/2),0,math.sin((a+b)/2)}
  -- Three native body courses, sampled within the pot, excluding floor shadow.
  for j=0,2 do local y0=g+.1*j;local y1=y0+.1;local r0=bottom+(radius-bottom)*j/3;local r1=bottom+(radius-bottom)*(j+1)/3
   quad({cx+r0*ax,y0,cz+r0*az},{cx+r1*ax,y1,cz+r1*az},{cx+r1*bx,y1,cz+r1*bz},{cx+r0*bx,y0,cz+r0*bz},n,7,37-j)
  end
  tri({cx,g,cz},{cx+bottom*ax,g,cz+bottom*az},{cx+bottom*bx,g,cz+bottom*bz},{0,-1,0},6,36)
  tri({cx,top,cz},{cx+radius*.65*bx,top,cz+radius*.65*bz},{cx+radius*.65*ax,top,cz+radius*.65*az},{0,1,0},6,32)
  for _,band in ipairs{{.65,.9,7,34},{.9,1,4,34}}do local r0,r1=radius*band[1],radius*band[2]
   quad({cx+r0*ax,top,cz+r0*az},{cx+r0*bx,top,cz+r0*bz},{cx+r1*bx,top,cz+r1*bz},{cx+r1*ax,top,cz+r1*az},{0,1,0},band[3],band[4])
  end
 end
end
return M
