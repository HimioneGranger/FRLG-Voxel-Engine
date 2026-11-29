-- Robbed HOUSE2 fallen native plant. Geometry is a deliberately shallow
-- relief of the original foreground, not a repaired upright plant or prism.
-- Leaves/stem=.125, fallen pot=.25 are authored depths, not brightness-derived.
-- Gray cast shadow stays exactly on the floor. Both native layers are retained.
local M={}
local ROWS={
 "................................",
 "................................",
 "................................",
 "................................",
 "................................",
 "................................",
 "................................",
 "................................",
 "................................",
 "................................",
 "................................",
 ".......AA....A........BBBBBBB...",
 ".......AAA..SAA......BBBBBBBBB..",
 ".......AAAAASAA.....BBBBBBBBBBB.",
 ".......AAAAAAAAAA...BBBBBBBBBBB.",
 ".....SSAAAAAAAAAAA..BBBBBBBBBSBS",
 ".....saaaaaaaaaaaaabaabbbbbbbsbs",
 ".....aaaaaaaaaaaaaaaaabbbbbbbbss",
 ".....asaaaaaaaaaaaaabbbbbbbsbsss",
 ".....saasaaaaaaaaaab..bbbbbbsss.",
 "....saaaaaaaaaaaaaa.sssbbbsss...",
 "...saaaaasaaaaaaaaassssssss.....",
 "....ssaaaaaaaaaaaaassssss.......",
 "......sssaaaaaaaaaassss.........",
 "......saaaaaaaassaass...........",
 ".....saaaassaasssss.............",
 "......sssssssssss...............",
 ".........ssssss.................",
 "................................",
 "................................",
 "................................",
 "................................"
}
local MIDS={{684,685},{686,687}}
local function level(x,y)
 if x<0 or x>=32 or y<0 or y>=32 then return 0 end
 local c=ROWS[y+1]:sub(x+1,x+1)
 if c=='a'or c=='A'then return .125 elseif c=='b'or c=='B'then return .25 end
 return 0
end
local function over(x,y)local c=ROWS[y+1]:sub(x+1,x+1);return c=='A'or c=='B'or c=='S'or c=='o'end
local function admitted(ctx)
 if ctx.mapId~='FR_CERULEAN_CITY_HOUSE2' then return false end
 for y=0,1 do for x=0,1 do local c=ctx:at(x+8,y+6);if not c or c.mid~=MIDS[y+1][x+1]or c.hgt~=.75 then return false end end end
 return true
end
function M.owns(ctx,c,x,y)
 return admitted(ctx)and x>=8 and x<=9 and y>=6 and y<=7 and c and c.mid==MIDS[y-5][x-7]or false
end
local function rect(ctx,mid,isOver)
 if isOver then local r={ctx.env.atlas.overRect(mid)};if type(r[1])=='table'then return r[1]end;return r end
 return ctx.env.underRect(mid)
end
local function cut(r,x0,y0,x1,y1)
 return{r[1]+(r[3]-r[1])*x0/16,r[2]+(r[4]-r[2])*y0/16,r[1]+(r[3]-r[1])*x1/16,r[2]+(r[4]-r[2])*y1/16}
end
function M.groundPatch(ctx,c,x,y,g,L,hquad)
 if not M.owns(ctx,c,x,y)then return false end
 local sx,sy=(x-8)*16,(y-6)*16
 for py=0,15 do
  local px=0
  while px<16 do
   local lifted=level(sx+px,sy+py)>0;local ov=over(sx+px,sy+py);local finish=px+1
   while finish<16 and(level(sx+finish,sy+py)>0)==lifted and(lifted or over(sx+finish,sy+py)==ov)do finish=finish+1 end
   local r=rect(ctx,lifted and 265 or c.mid,not lifted and ov)
   hquad(not lifted and ov and ctx.env.over or L,x+px/16,y+py/16,x+finish/16,y+(py+1)/16,g,cut(r,px,py,finish,py+1))
   px=finish
  end
 end
 return true
end
function M.emit(ctx)
 if not admitted(ctx)then return false end
 local L=ctx.env.opaque;local nv=ctx:newVfn();local g=.75
 -- Lower furniture cells lose their generic prism, so restore their complete
 -- native floor/shadow here. The upper two walkable cells use groundPatch.
 for x=8,9 do M.groundPatch(ctx,ctx:at(x,7),x,7,g,L,function(...)return ctx:hquad(...)end)end
 local function quad(points,uv,n,ov)
  local target=ov and ctx.env.over or L
  local v={};for i,p in ipairs(points)do v[i]=nv(p[1],p[2],p[3],uv[i][1],uv[i][2],n[1],n[2],n[3])end
  local a,b,c=points[1],points[2],points[3];local ux,uy,uz=b[1]-a[1],b[2]-a[2],b[3]-a[3];local vx,vy,vz=c[1]-a[1],c[2]-a[2],c[3]-a[3]
  local dot=(uy*vz-uz*vy)*n[1]+(uz*vx-ux*vz)*n[2]+(ux*vy-uy*vx)*n[3]
  for _,i in ipairs(dot>0 and{1,2,3,1,3,4}or{1,3,2,1,4,3})do target[#target+1]=v[i]end
 end
 local function sourceUV(px,py,cx,cy,ov)
  local r=rect(ctx,MIDS[cy+1][cx+1],ov)
  return r[1]+(r[3]-r[1])*(px-cx*16)/16,r[2]+(r[4]-r[2])*(py-cy*16)/16
 end
 local pixels=0
 for py=0,31 do
  local px=0
  while px<32 do
   local h=level(px,py)
   if h==0 then px=px+1 else
    local ov=over(px,py);local stop=px+1;local cx,cy=math.floor(px/16),math.floor(py/16)
    while stop<math.min(32,(cx+1)*16)and level(stop,py)==h and over(stop,py)==ov do stop=stop+1 end
    local points,uv={},{}
    for i,p in ipairs{{px,py},{stop,py},{stop,py+1},{px,py+1}}do
     points[i]={8+p[1]/16,g+h,6+p[2]/16};local u,v=sourceUV(p[1],p[2],cx,cy,ov);uv[i]={u,v}
    end
    quad(points,uv,{0,1,0},ov)
    local bottom={};for i,p in ipairs(points)do bottom[i]={p[1],g,p[3]}end;quad(bottom,uv,{0,-1,0},ov)
    for x=px,stop-1 do
     pixels=pixels+1;local u,v=sourceUV(x+.5,py+.5,cx,cy,ov);local flat={{u,v},{u,v},{u,v},{u,v}}
     local left,right,near,far=8+x/16,8+(x+1)/16,6+py/16,6+(py+1)/16
     for _,d in ipairs{{-1,0},{1,0},{0,-1},{0,1}}do
      local other=level(x+d[1],py+d[2])
      if other<h then
       local lo,hi=g+other,g+h;local p
       if d[1]==-1 then p={{left,lo,near},{left,lo,far},{left,hi,far},{left,hi,near}}
       elseif d[1]==1 then p={{right,lo,far},{right,lo,near},{right,hi,near},{right,hi,far}}
       elseif d[2]==-1 then p={{right,lo,near},{left,lo,near},{left,hi,near},{right,hi,near}}
       else p={{left,lo,far},{right,lo,far},{right,hi,far},{left,hi,far}}end
       quad(p,flat,{d[1],0,d[2]},ov)
      end
     end
    end
    px=stop
   end
  end
 end
 ctx.stats.profileFallenPlants=1;ctx.stats.profileFallenPlantPixels=pixels
 return true
end
return M
