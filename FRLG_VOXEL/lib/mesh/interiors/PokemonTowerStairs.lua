local M={}
-- Rows begin at the tile containing the projected rear rail. Zeroes are
-- independent floor or full grave tiles and stay with their existing owner.
local profiles={
 [111]={down=true,rows={{0,678,679},{685,686,687},{693,694,695}},first={ [677]=true,[702]=true },ax=2,ay=1},
 [110]={down=true,mirror=true,rows={{688,689,690},{696,697,698},{704,705,706}},ax=0,ay=1},
 [109]={rows={{0,0,0},{699,700,701},{707,708,709},{725,716,717}},first={ [691]=true,[730]=true },ax=2,ay=2},
 [108]={mirror=true,rows={{0,0,703},{660,669,671},{680,662,676},{668,670,684}},ax=0,ay=2}
}
M.partial={[726]=true,[677]=true,[678]=true,[689]=true,[690]=true,[691]=true,[702]=true,[703]=true,[730]=true}
function M.find(env,W,H,at)
 local flights={}
 if env.pair~='building__rom_082d4efc' or not env.mapId:match('^FR_POKEMON_TOWER_[1-7]F$') then return flights end
 for y=0,H-1 do for x=0,W-1 do
  local anchor=at(x,y);local spec=anchor and profiles[anchor.beh]
  if spec then
   local left,top=x-spec.ax,y-spec.ay
   local cells={};local valid=true
   for row,mids in ipairs(spec.rows) do for col,mid in ipairs(mids) do
    local first=row==1 and col==1 and spec.first
    if mid~=0 or first then
     local c=at(left+col-1,top+row-1)
     if env.mapId=="FR_POKEMON_TOWER_1F" and mid==703 then mid=718 end
     if env.mapId=="FR_POKEMON_TOWER_2F" and first and c and c.mid==726 then mid=726 end
     if c and (c.mid==mid or (first and first[c.mid])) then
      -- Tile 718 retains the rear wallpaper behind the ascending rail.
      if mid~=718 then cells[#cells+1]=c end
     else valid=false end
    end
   end end
   if valid then flights[#flights+1]={x=left,y=top,anchor=anchor,cells=cells,
    profile={name='pokemon_tower_'..anchor.beh,route11=true,graveFlight=true,w=3,h=#spec.rows,
     down=spec.down,mirror=spec.mirror}} end
  end
 end end
 return flights
end
function M.bounds(a,ox,oz)
 local x=a.x+(ox or 0)+(a.profile.mirror and 14/16 or 0)
 local z=a.y+(oz or 0)
 return {x0=x,x1=x+34/16,z0=z+1,z1=z+46/16,openingZ0=z+1,openingZ1=z+46/16}
end
function M.emit(a,ctx)
 local b=M.bounds(a,ctx.originX,ctx.originZ);local g=ctx.ground or .75
 local down=a.profile.down
 -- Sample the original purple rails, gray cheek and tread faces in their own atlas.
 local function pigment(x,y)
  local rows=down and {{702,678,679},{685,686,687},{693,694,695}} or {{730,659,642},{699,700,701},{707,708,709},{725,716,717}}
  return {rows[math.floor(y/16)+1][math.floor(x/16)+1],(x%16+.5)/16,(y%16+.5)/16}
 end
 local cap=pigment(5,down and 10 or 12)
 local dark=pigment(0,8);local edge=pigment(5,down and 12 or 16)
 local body=down and pigment(10,17) or pigment(4,55)
 local function quad(points,color,normal)
  for _,p in ipairs(points) do
   p[1]=a.profile.mirror and b.x1-p[1]/16 or b.x0+p[1]/16
   p[2]=g+p[2]/16;p[3]=a.y+(ctx.originZ or 0)+p[3]/16
  end
  if a.profile.mirror then points={points[4],points[3],points[2],points[1]};normal={-normal[1],normal[2],normal[3]} end
  ctx.emitQuad(points,color[1],'under',{color[2],color[3],color[2],color[3]},normal)
 end
 local function rail(z)
  local function height(x) return down and 8 or 23.8-x*.5 end
  local h0,h1=height(0),height(34); local bottom=down and -12 or 0
  for _,zz in ipairs{z,z+2} do
   local n=zz==z and -1 or 1
   quad({{0,h0-1,zz},{34,h1-1,zz},{34,bottom,zz},{0,bottom,zz}},body,{0,0,n})
   quad({{0,h0,zz},{34,h1,zz},{34,h1-1,zz},{0,h0-1,zz}},edge,{0,0,n})
  end
  quad({{0,h0,z},{34,h1,z},{34,h1,z+2},{0,h0,z+2}},cap,{0,1,0})
  for _,xx in ipairs{0,34} do
   local hh=height(xx)
   quad({{xx,hh,z},{xx,hh,z+2},{xx,bottom,z+2},{xx,bottom,z}},dark,{xx==0 and -1 or 1,0,0})
  end
 end
 local back=down and 16 or 32
 local front=down and 46 or 59
 rail(back);rail(front)
 local count=down and 7 or 8
 for i=0,count-1 do
  local x0,x1=34*i/count,34*(i+1)/count
  local high=down and (-12+i*12/(count-1)) or (8-i)*2
  local col=down and pigment(5+i*4,36) or pigment(2+i*4,25+i*2)
  quad({{x0,high,back+2},{x1,high,back+2},{x1,high,front},{x0,high,front}},col,{0,1,0})
  local lip=down and x0 or x1-.55
  quad({{lip,high+.01,back+2},{lip+.55,high+.01,back+2},{lip+.55,high+.01,front},{lip,high+.01,front}},dark,{0,1,0})
  local xx=down and x0 or x1
  quad({{xx,high,back+2},{xx,high,front},{xx,high-2,front},{xx,high-2,back+2}},dark,{down and -1 or 1,0,0})
 end
 -- Close the landing-facing cross section. The opening's left margin is
 -- outside the core floor filler on mirrored descending flights.
 if down then
  quad({{0,0,back+2},{0,0,front},{0,-12,front},{0,-12,back+2}},body,{1,0,0})
  if a.profile.mirror then
   for _,cell in ipairs(a.cells) do
    local z0=math.max(cell.y,a.y+1);local z1=math.min(cell.y+1,a.y+46/16)
    local x0=cell.x;local x1=math.min(cell.x+1,b.x0)
    if z1>z0 and x1>x0 then
     ctx.emitQuad({{x0,g,z0},{x1,g,z0},{x1,g,z1},{x0,g,z1}},642,'under',{0,0,x1-x0,z1-z0},{0,1,0})
    end
   end
  end
 end
end
return M
