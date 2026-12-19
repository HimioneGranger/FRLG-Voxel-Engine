-- Same deck in the city and at the playable map's own scale. No event remapping.
local V=...
local M={}
local city='FR_CELADON_CITY'
local roof=city..'_DEPARTMENT_STORE_ROOF'
local inside='building__rom_082d4e6c'
local outside='general__rom_082d4b3c'
local rows={{855, 855, 855, 855, 855, 855, 855, 855, 855, 855, 855, 855, 855, 814, 815, 815, 815, 847, 855, 855}, {824, 825, 825, 825, 825, 825, 825, 825, 825, 825, 825, 825, 825, 822, 823, 823, 823, 831, 861, 855}, {832, 833, 833, 833, 833, 833, 833, 833, 833, 833, 805, 805, 805, 829, 828, 830, 822, 831, 849, 855}, {840, 697, 699, 699, 699, 699, 699, 699, 699, 867, 813, 813, 813, 837, 836, 838, 822, 831, 857, 855}, {840, 697, 696, 810, 811, 811, 812, 696, 696, 696, 699, 699, 699, 699, 699, 845, 822, 831, 857, 855}, {840, 697, 696, 820, 843, 844, 821, 696, 696, 696, 696, 696, 696, 696, 696, 853, 822, 831, 857, 855}, {840, 697, 696, 820, 851, 852, 821, 696, 696, 696, 696, 696, 696, 696, 696, 846, 822, 831, 857, 855}, {840, 697, 696, 818, 859, 860, 819, 696, 696, 696, 696, 696, 696, 696, 696, 854, 829, 839, 857, 855}, {848, 834, 826, 826, 826, 826, 826, 826, 826, 826, 826, 826, 826, 826, 826, 826, 841, 842, 850, 855}, {856, 833, 833, 833, 833, 833, 833, 833, 833, 833, 833, 833, 833, 833, 833, 833, 833, 833, 858, 855}}
local function matches(input)
 if input.isBorder or not input.cellAt then return end
 if input.mapId==roof and input.pair==inside and input.width==20 and input.height==14 then
  for j,row in ipairs(rows)do for i,m in ipairs(row)do
   local c=input.cellAt(i-1,j-1)
   if not c or c.mid~=m then return end
  end end
  return 'play'
 elseif input.mapId==city and input.pair==outside and input.width==60 and input.height==40 then
  local pattern={{641,642,645,646,646,646,647,642,643},{649,650,653,654,654,654,655,650,651},{649,650,661,662,662,662,663,650,651},{657,658,669,670,670,670,671,658,659},{665,666,656,667,648,666,656,667,668}}
  for j,row in ipairs(pattern)do for i,m in ipairs(row)do
   local c=input.cellAt(8+i,4+j)
   if not c or c.mid~=m or j>1 and c.elevation~=0 then return end
  end end
  for j,row in ipairs({{673,674,664,675,644,674,664,675,676},{673,674,664,675,644,674,664,675,676},{673,674,672,675,644,674,672,675,676},{673,674,652,675,644,674,652,675,676},{681,682,660,683,644,682,660,683,684},{677,678,366,679,686,678,366,679,680}})do
   for i,m in ipairs(row)do local c=input.cellAt(8+i,9+j);if not c or c.mid~=m then return end end
  end
  return 'street'
 end
end
local function deck(ts,small)
 local verts={}
 local function uv(px,py)
  local slot=ts.midToSlot[rows[1+math.floor(py/16)][1+math.floor(px/16)]]
  return {(16*(slot%16)+px%16+.5)/256,(16*math.floor(slot/16)+py%16+.5)/240}
 end
 local up,south,north,east,west,down={0,1,0},{0,0,1},{0,0,-1},{1,0,0},{-1,0,0},{0,-1,0}
 local function push(p,t,n)
  local x,y,z=p[1],p[2],p[3]
  if small then x,y,z=11+(x-.55)/3.5,7.257+y/3.5,5.4+54*9.8/64+(z-9.25)/3.5
  else y=y+.75 end
  verts[#verts+1]={x,y,z,t[1],t[2],n[1],n[2],n[3]}
 end
 local function q(a,b,c,d,n,t,u,v,w)
  u,v,w=u or t,v or t,w or t
  push(a,t,n);push(b,u,n);push(c,v,n)
  push(a,t,n);push(c,v,n);push(d,w,n)
 end
 local function top(x,X,z,Z,y,t,u,v,w)
  q({x,y,z},{x,y,Z},{X,y,Z},{X,y,z},up,t,u,v,w)
 end
 local dark,grey,lit,white=uv(44,44),uv(198,65),uv(248,52),uv(81,91)
 local green,leaf=uv(26,27),uv(25,32)
 local function box(x,X,z,Z,y,Y,cap,front,side,base)
  front=front or cap;side=side or front
  top(x,X,z,Z,Y,cap)
  q({x,y,Z},{X,y,Z},{X,Y,Z},{x,Y,Z},south,front)
  q({X,y,z},{x,y,z},{x,Y,z},{X,Y,z},north,side)
  q({x,y,z},{x,y,Z},{x,Y,Z},{x,Y,z},west,side)
  q({X,y,Z},{X,y,z},{X,Y,z},{X,Y,Z},east,side)
  if base then q({x,y,z},{X,y,z},{X,y,Z},{x,y,Z},down,base)end
 end
 local function tile(x,X,z,Z,y,u,v,w,h)
  w,h=w or 16,h or 16
  top(x,X,z,Z,y,uv(u,v),uv(u,v+h-1),uv(u+w-1,v+h-1),uv(u+w-1,v))
 end
 local function front(x,X,z,y,Y,u,v,w,h)
  q({x,y,z},{X,y,z},{X,Y,z},{x,Y,z},south,uv(u,v+h-1),uv(u+w-1,v+h-1),uv(u+w-1,v),uv(u,v))
 end
 -- The painted building below row nine is the facade, never walkable blue sky.
 for j=1,9 do for i=0,18 do
  local x,X,z,Z=math.max(i,.55),math.min(i+1,18.05),math.max(j,1.25),math.min(j+1,9.25)
  local edge=i<=1 or i>=16 or j<=2 or j==3 and i>=9
  if not(i>=16 and i<=17 and j>=5 and j<=7) then tile(x,X,z,Z,0,edge and 16 or 32,edge and 48 or 64) end
 end end
 local plum,mauve=uv(51,74),uv(96,89)
 top(3,7,4.5,8,.006,plum);top(3.08,6.92,4.58,7.92,.012,mauve)
 top(15,16,5.5,7.5,.006,plum);top(15.08,16,5.58,7.42,.012,mauve)
 -- Openwork rail, no background sky baked into its apertures.
 local function rail(x,z,X,Z)
  local dx,dz=X-x,Z-z
  local count=math.ceil((dx+dz)/.94)
  box(x-.045,X+.045,z-.045,Z+.045,0,.14,green,grey,dark)
  box(x-.045,X+.045,z-.045,Z+.045,.94,1.04,leaf,green,green,dark)
  box(x-.029,X+.029,z-.029,Z+.029,.32,.385,leaf,green,green,dark)
  for i=0,count do
   local a,b=x+dx*i/count,z+dz*i/count
   box(a-.043,a+.043,b-.043,b+.043,.14,.94,leaf,green,green)
   if not small and i<count then
    local u,v=a+.5*dx/count,b+.5*dz/count
    box(u-.104,u+.104,v-.104,v+.104,.39,.83,leaf,green,green,green)
    box(u-.055,u+.055,v-.055,v+.055,.83,.94,green)
   end
  end
 end
 rail(.6,1.3,12.98,1.3);rail(.6,1.3,.6,9.2);rail(.6,9.2,18,9.2);rail(18,8.5,18,9.2)
 -- L-shaped stair enclosure. The opening faces the original landing at (15,6).
 box(13,16,1.25,4,0,2.15,white,lit,grey)
 box(16,18.05,1.25,5.5,0,2.15,white,lit,grey)
 box(16,18.05,7.5,8.5,0,2.15,white,lit,grey)
 box(17.85,18.05,5.5,7.5,-1.0,2.15,white,dark,dark)
 box(16,17.85,5.5,7.5,1.92,2.15,white,lit,grey,dark)
 box(13,16,1.25,4,2.15,2.23,white,grey,lit)
 box(16,18.05,1.25,8.5,2.15,2.23,white,grey,lit)
 front(14,15,4.005,.82,1.53,224,48,16,10)
 box(16,17.85,5.5,5.58,-1,.05,grey,dark,grey)
 box(16,17.85,7.42,7.5,-1,.05,grey,dark,grey)
 for i=0,5 do
  box(16+i*.307,16+(i+1)*.307,5.58,7.42,-1,-.02-.15*i,lit,grey,dark)
  -- The far lip is visible when looking down from the landing.
  top(16.242+i*.307,16.307+i*.307,5.58,7.42,-.017-.15*i,dark)
  top(16.208+i*.307,16.242+i*.307,5.58,7.42,-.017-.15*i,white)
 end
 box(15.965,16,5.58,7.42,-1,0,lit,grey,dark)
 box(15.94,16.08,5.48,7.52,.009,.044,uv(170,40),grey,dark)
 for _,z in ipairs{5.5,7.42}do
  box(15.97,16.08,z,z+.08,.04,1.92,white,lit,lit)
 end
 box(15.96,16.1,5.5,7.5,1.91,2,white,lit,lit,dark)
 -- Three vending displays, coin panels and waste bin.
 for i=10,12 do
  local x=i+.017
  box(x,i+.983,3,3.97,0,1.94,uv(165,36),dark,uv(170,40))
  front(x,i+.983,3.978,.02,.98,16*i,48,16,16)
  front(x,i+.983,3.978,.98,1.94,16*i,32,16,16)
 end
 box(9.43,9.9,3.26,3.87,0,.94,lit,grey,dark)
 front(9.41,9.91,3.875,0,.94,151,48,8,16)
 top(9.51,9.82,3.36,3.74,.945,dark)
 -- Table with clipped corners, plinth and seats on the purple mat.
 box(4.47,5.53,5.52,6.48,.014,.67,grey,lit,grey)
 local poly={{4.27,5.06},{5.73,5.06},{5.94,5.27},{5.94,6.73},{5.73,6.94},{4.27,6.94},{4.06,6.73},{4.06,5.27}}
 for i,p in ipairs(poly)do
  local b=poly[i%8+1];local x,z,X,Z=p[1],p[2],b[1],b[2]
  local l=math.sqrt((x-X)^2+(z-Z)^2)
  q({X,.66,Z},{x,.66,z},{x,.79,z},{X,.79,Z},{(Z-z)/l,0,(x-X)/l},lit)
  local ax,az,bx,bz=5+(x-5)*.93,6+(z-6)*.93,5+(X-5)*.93,6+(Z-6)*.93
  q({x,.79,z},{ax,.79,az},{bx,.79,bz},{X,.79,Z},up,grey)
  push({5,.79,6},white,up);push({bx,.79,bz},white,up);push({ax,.79,az},white,up)
 end
 for _,x in ipairs{3.51,6.49}do for _,z in ipairs{5.49,6.51}do
  box(x-.21,x+.21,z-.22,z+.22,.014,.34,grey,dark,grey)
  box(x-.34,x+.34,z-.35,z+.35,.34,.45,grey,lit,lit,grey)
  box(x-.30,x+.30,z-.31,z+.31,.45,.49,white,lit,lit)
  for _,off in ipairs{-.14,.14}do top(x+off-.012,x+off+.012,z-.31,z+.31,.492,lit)end
 end end
 return verts
end
function M.make(input,tick)
 local mode=matches(input)
 if not mode then return end
 local nt=require('src.core.game3.tileset_native')
 local ts=nt.get(inside)
 if not ts or not ts.image or ts.cols~=16 or ts.rows~=15 then return end
 for _,row in ipairs(rows) do for _,m in ipairs(row)do if not ts.midToSlot[m]then return end end end
 local res={mode=mode,deck=deck(ts,mode=='street'),texture=ts.image}
 if mode=='play' then
  local base=nt.get(outside)
  if base and base.image and base.overImage and base.cols==16 and base.rows==30 then
   local data=V.require('render/StoreDistrict')
   for i,key in ipairs{'district','districtOver'}do
    local raw=love.data.decompress('string','zlib',love.data.decode('string','base64',data[i]))
    local list={}
    for offset=1,#raw,32 do
     local a,b,c,d,e,f,g,h=love.data.unpack('<ffffffff',raw,offset)
     list[#list+1]={a,b,c,d,e,f,g,h}
     if #list%1536==0 and tick then tick()end
    end
    res[key]=list
   end
   res.city,res.cityOver=base.image,base.overImage
  end
 end
 return res
end
return M
