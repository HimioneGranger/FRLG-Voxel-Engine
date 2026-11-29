local M={}
M.rooms={["FR_ROCKET_HIDEOUT_B1F"]={["10,1"]={594,657,"westUp",10,1,0,0},["11,1"]={595,657,"westUp",10,1,1,0},["12,1"]={596,657,"westUp",10,1,2,0},["10,2"]={602,641,"westUp",10,1,0,1},["11,2"]={603,641,"westUp",10,1,1,1},["12,2"]={604,641,"westUp",10,1,2,1},["10,3"]={610,641,"westUp",10,1,0,2},["11,3"]={611,641,"westUp",10,1,1,2},["12,3"]={612,641,"westUp",10,1,2,2},["10,0"]={620,649,"westUp",10,1,0,-1},["17,1"]={597,657,"westDown",17,1,0,0},["18,1"]={598,657,"westDown",17,1,1,0},["19,1"]={599,657,"westDown",17,1,2,0},["17,2"]={605,641,"westDown",17,1,0,1},["18,2"]={606,641,"westDown",17,1,1,1},["19,2"]={607,641,"westDown",17,1,2,1},["17,3"]={613,641,"westDown",17,1,0,2},["18,3"]={614,641,"westDown",17,1,1,2},["19,3"]={615,641,"westDown",17,1,2,2},["2,16"]={739,641,"stoolA",2,16,0,0},["26,16"]={740,641,"stoolB",26,16,0,0},["1,21"]={775,657,"panelC",1,21,0,0},["1,22"]={783,641,"panelC",1,21,0,1},["1,20"]={767,649,"panelC",1,21,0,-1},["2,21"]={773,657,"panelA",2,21,0,0},["2,22"]={781,641,"panelA",2,21,0,1},["3,21"]={773,657,"panelA",3,21,0,0},["3,22"]={781,641,"panelA",3,21,0,1},["6,21"]={774,657,"panelB",6,21,0,0},["6,22"]={782,641,"panelB",6,21,0,1},["10,24"]={740,641,"stoolB",10,24,0,0},["3,25"]={739,641,"stoolA",3,25,0,0},["3,29"]={739,641,"stoolA",3,29,0,0},["10,29"]={740,641,"stoolB",10,29,0,0},["15,29"]={597,657,"westDown",15,29,0,0},["16,29"]={598,657,"westDown",15,29,1,0},["17,29"]={599,657,"westDown",15,29,2,0},["15,30"]={605,641,"westDown",15,29,0,1},["16,30"]={606,641,"westDown",15,29,1,1},["17,30"]={607,641,"westDown",15,29,2,1},["15,31"]={613,641,"westDown",15,29,0,2},["16,31"]={614,641,"westDown",15,29,1,2},["17,31"]={615,641,"westDown",15,29,2,2},["10,30"]={740,641,"stoolB",10,30,0,0}},["FR_ROCKET_HIDEOUT_B2F"]={["15,1"]={774,657,"panelB",15,1,0,0},["15,2"]={782,641,"panelB",15,1,0,1},["16,1"]={773,657,"panelA",16,1,0,0},["16,2"]={781,641,"panelA",16,1,0,1},["21,1"]={597,657,"westDown",21,1,0,0},["22,1"]={598,657,"westDown",21,1,1,0},["23,1"]={599,657,"westDown",21,1,2,0},["21,2"]={605,641,"westDown",21,1,0,1},["22,2"]={606,641,"westDown",21,1,1,1},["23,2"]={607,641,"westDown",21,1,2,1},["21,3"]={613,641,"westDown",21,1,0,2},["22,3"]={614,641,"westDown",21,1,1,2},["23,3"]={615,641,"westDown",21,1,2,2},["28,1"]={715,657,"eastUp",28,1,0,0},["29,1"]={716,657,"eastUp",28,1,1,0},["30,1"]={717,657,"eastUp",28,1,2,0},["28,2"]={723,641,"eastUp",28,1,0,1},["29,2"]={724,641,"eastUp",28,1,1,1},["30,2"]={725,641,"eastUp",28,1,2,1},["28,3"]={731,641,"eastUp",28,1,0,2},["29,3"]={732,641,"eastUp",28,1,1,2},["30,3"]={733,641,"eastUp",28,1,2,2},["30,0"]={709,649,"eastUp",28,1,2,-1},["19,11"]={775,657,"panelC",19,11,0,0},["19,12"]={783,641,"panelC",19,11,0,1},["19,10"]={767,649,"panelC",19,11,0,-1},["23,11"]={715,657,"eastUp",23,11,0,0},["24,11"]={716,657,"eastUp",23,11,1,0},["25,11"]={717,657,"eastUp",23,11,2,0},["23,12"]={723,641,"eastUp",23,11,0,1},["24,12"]={724,641,"eastUp",23,11,1,1},["25,12"]={725,641,"eastUp",23,11,2,1},["23,13"]={731,641,"eastUp",23,11,0,2},["24,13"]={732,641,"eastUp",23,11,1,2},["25,13"]={733,641,"eastUp",23,11,2,2},["25,10"]={709,649,"eastUp",23,11,2,-1}},["FR_ROCKET_HIDEOUT_B3F"]={["1,1"]={693,657,"reactor",1,1,0,0},["2,1"]={694,657,"reactor",1,1,1,0},["3,1"]={695,657,"reactor",1,1,2,0},["1,2"]={701,641,"reactor",1,1,0,1},["2,2"]={702,641,"reactor",1,1,1,1},["3,2"]={703,641,"reactor",1,1,2,1},["4,1"]={775,657,"panelC",4,1,0,0},["4,2"]={783,641,"panelC",4,1,0,1},["4,0"]={767,649,"panelC",4,1,0,-1},["5,1"]={773,657,"panelA",5,1,0,0},["5,2"]={781,641,"panelA",5,1,0,1},["18,1"]={715,657,"eastUp",18,1,0,0},["19,1"]={716,657,"eastUp",18,1,1,0},["20,1"]={717,657,"eastUp",18,1,2,0},["18,2"]={723,641,"eastUp",18,1,0,1},["19,2"]={724,641,"eastUp",18,1,1,1},["20,2"]={725,641,"eastUp",18,1,2,1},["18,3"]={731,641,"eastUp",18,1,0,2},["19,3"]={732,641,"eastUp",18,1,1,2},["20,3"]={733,641,"eastUp",18,1,2,2},["20,0"]={709,649,"eastUp",18,1,2,-1},["15,6"]={775,657,"panelC",15,6,0,0},["15,7"]={783,641,"panelC",15,6,0,1},["15,5"]={767,649,"panelC",15,6,0,-1},["16,6"]={774,657,"panelB",16,6,0,0},["16,7"]={782,641,"panelB",16,6,0,1},["17,11"]={775,657,"panelC",17,11,0,0},["17,12"]={783,641,"panelC",17,11,0,1},["17,10"]={767,649,"panelC",17,11,0,-1},["18,11"]={693,657,"reactor",18,11,0,0},["19,11"]={694,657,"reactor",18,11,1,0},["20,11"]={695,657,"reactor",18,11,2,0},["18,12"]={701,641,"reactor",18,11,0,1},["19,12"]={702,641,"reactor",18,11,1,1},["20,12"]={703,641,"reactor",18,11,2,1},["13,17"]={622,657,"eastDown",13,17,0,0},["14,17"]={713,657,"eastDown",13,17,1,0},["15,17"]={714,657,"eastDown",13,17,2,0},["13,18"]={720,641,"eastDown",13,17,0,1},["14,18"]={721,641,"eastDown",13,17,1,1},["15,18"]={722,641,"eastDown",13,17,2,1},["13,19"]={728,641,"eastDown",13,17,0,2},["14,19"]={729,641,"eastDown",13,17,1,2},["15,19"]={730,641,"eastDown",13,17,2,2},["2,24"]={774,657,"panelB",2,24,0,0},["2,25"]={782,641,"panelB",2,24,0,1}},["FR_ROCKET_HIDEOUT_B4F"]={["5,1"]={774,657,"panelB",5,1,0,0},["5,2"]={782,641,"panelB",5,1,0,1},["6,1"]={774,657,"panelB",6,1,0,0},["6,2"]={782,641,"panelB",6,1,0,1},["16,1"]={774,657,"panelB",16,1,0,0},["16,2"]={782,641,"panelB",16,1,0,1},["17,1"]={693,657,"reactor",17,1,0,0},["18,1"]={694,657,"reactor",17,1,1,0},["19,1"]={695,657,"reactor",17,1,2,0},["17,2"]={701,641,"reactor",17,1,0,1},["18,2"]={702,641,"reactor",17,1,1,1},["19,2"]={703,641,"reactor",17,1,2,1},["20,1"]={693,657,"reactor",20,1,0,0},["21,1"]={694,657,"reactor",20,1,1,0},["22,1"]={695,657,"reactor",20,1,2,0},["20,2"]={701,641,"reactor",20,1,0,1},["21,2"]={702,641,"reactor",20,1,1,1},["22,2"]={703,641,"reactor",20,1,2,1},["5,4"]={740,641,"stoolB",5,4,0,0},["21,6"]={740,641,"stoolB",21,6,0,0},["5,10"]={774,657,"panelB",5,10,0,0},["5,11"]={782,641,"panelB",5,10,0,1},["6,10"]={775,657,"panelC",6,10,0,0},["6,11"]={783,641,"panelC",6,10,0,1},["6,9"]={767,649,"panelC",6,10,0,-1},["2,13"]={739,641,"stoolA",2,13,0,0},["2,14"]={739,641,"stoolA",2,14,0,0},["6,14"]={740,641,"stoolB",6,14,0,0},["11,14"]={592,641,"freeUp",11,14,0,0},["12,14"]={593,641,"freeUp",11,14,1,0},["13,14"]={616,641,"freeUp",11,14,2,0},["11,15"]={600,641,"freeUp",11,14,0,1},["12,15"]={601,641,"freeUp",11,14,1,1},["13,15"]={624,641,"freeUp",11,14,2,1},["11,16"]={608,641,"freeUp",11,14,0,2},["12,16"]={609,641,"freeUp",11,14,1,2},["13,16"]={632,641,"freeUp",11,14,2,2},["1,19"]={693,657,"reactor",1,19,0,0},["2,19"]={694,657,"reactor",1,19,1,0},["3,19"]={695,657,"reactor",1,19,2,0},["1,20"]={701,641,"reactor",1,19,0,1},["2,20"]={702,641,"reactor",1,19,1,1},["3,20"]={703,641,"reactor",1,19,2,1},["4,19"]={775,657,"panelC",4,19,0,0},["4,20"]={783,641,"panelC",4,19,0,1},["4,18"]={767,649,"panelC",4,19,0,-1},["5,19"]={773,657,"panelA",5,19,0,0},["5,20"]={781,641,"panelA",5,19,0,1},["6,19"]={774,657,"panelB",6,19,0,0},["6,20"]={782,641,"panelB",6,19,0,1},["7,19"]={774,657,"panelB",7,19,0,0},["7,20"]={782,641,"panelB",7,19,0,1},["11,22"]={740,641,"stoolB",11,22,0,0},["4,23"]={739,641,"stoolA",4,23,0,0}}}
M.tiles={["eastUp"]={{715,716,717},{723,724,725},{731,732,733}},["freeUp"]={{592,593,616},{600,601,624},{608,609,632}},["westUp"]={{594,595,596},{602,603,604},{610,611,612}},["eastDown"]={{622,713,714},{720,721,722},{728,729,730}},["westDown"]={{597,598,599},{605,606,607},{613,614,615}},["reactor"]={{693,694,695},{701,702,703}},["panelA"]={{773},{781}},["panelB"]={{774},{782}},["panelC"]={{775},{783}},["stoolA"]={{739}},["stoolB"]={{740}}}
local function stair(name) return name:find("Up") or name:find("Down") end
local function bounds(name)
  local left=(name=="eastUp" or name=="freeUp" or name=="westDown") and 13 or 0
  return left,left+35,24,44
end
function M.floor(cell,draw)
  local name=cell[3]
  if not name:find("Down") then draw(0,0,1,1);return end
  local l,r,b,f=bounds(name)
  local function unit(n) return math.max(0,math.min(1,n)) end
  l,r=unit(l/16-cell[6]),unit(r/16-cell[6])
  b,f=unit(b/16-cell[7]),unit(f/16-cell[7])
  draw(0,0,1,b);draw(0,f,1,1);draw(0,b,l,f);draw(r,b,1,f)
end
M.rooms.FR_ROCKET_HIDEOUT_B1F["7,13"]={153,641,"parcel",7,13,0,0}
M.rooms.FR_ROCKET_HIDEOUT_B1F["7,14"]={153,641,"parcel",7,14,0,0}
M.rooms.FR_ROCKET_HIDEOUT_B1F["16,21"]={784,657,"drawer",16,21,0,0}
M.rooms.FR_ROCKET_HIDEOUT_B1F["17,21"]={785,657,"drawer",16,21,1,0}
M.rooms.FR_ROCKET_HIDEOUT_B1F["16,22"]={784,641,"drawer",16,21,0,1}
M.rooms.FR_ROCKET_HIDEOUT_B1F["17,22"]={785,641,"drawer",16,21,1,1}
M.rooms.FR_ROCKET_HIDEOUT_B1F["16,23"]={792,641,"drawer",16,21,0,2}
M.rooms.FR_ROCKET_HIDEOUT_B1F["17,23"]={793,641,"drawer",16,21,1,2}
M.rooms.FR_ROCKET_HIDEOUT_B4F["2,4"]={787,641,"metalDesk",2,4,0,0}
M.rooms.FR_ROCKET_HIDEOUT_B4F["3,4"]={788,641,"metalDesk",2,4,1,0}
M.rooms.FR_ROCKET_HIDEOUT_B4F["4,4"]={789,641,"metalDesk",2,4,2,0}
M.rooms.FR_ROCKET_HIDEOUT_B4F["2,5"]={803,641,"metalDesk",2,4,0,1}
M.rooms.FR_ROCKET_HIDEOUT_B4F["3,5"]={804,641,"metalDesk",2,4,1,1}
M.rooms.FR_ROCKET_HIDEOUT_B4F["4,5"]={805,641,"metalDesk",2,4,2,1}
M.rooms.FR_ROCKET_HIDEOUT_B4F["2,6"]={811,641,"metalDesk",2,4,0,2}
M.rooms.FR_ROCKET_HIDEOUT_B4F["3,6"]={812,641,"metalDesk",2,4,1,2}
M.rooms.FR_ROCKET_HIDEOUT_B4F["4,6"]={813,641,"metalDesk",2,4,2,2}
M.rooms.FR_ROCKET_HIDEOUT_B4F["21,13"]={784,657,"drawer",21,13,0,0}
M.rooms.FR_ROCKET_HIDEOUT_B4F["22,13"]={785,657,"drawer",21,13,1,0}
M.rooms.FR_ROCKET_HIDEOUT_B4F["21,14"]={784,641,"drawer",21,13,0,1}
M.rooms.FR_ROCKET_HIDEOUT_B4F["22,14"]={785,641,"drawer",21,13,1,1}
M.rooms.FR_ROCKET_HIDEOUT_B4F["21,15"]={792,641,"drawer",21,13,0,2}
M.rooms.FR_ROCKET_HIDEOUT_B4F["22,15"]={793,641,"drawer",21,13,1,2}
M.tiles.parcel={{153}}
M.tiles.drawer={{784,785},{784,785},{792,793}}
M.tiles.metalDesk={{787,788,789},{803,804,805},{811,812,813}}
local function storage(cell,g,emit)
  local name,x,z=cell[3],cell[4],cell[5]
  local rows=M.tiles[name]
  local function face(p,mid,uv,n)
    local out={}
    for i,v in ipairs(p) do out[i]={x+v[1]/16,g+v[2]/16,z+v[3]/16} end
    emit(out,mid,uv,n)
  end
  local function paint(left,right,first,last,geometry,n)
    local y=first
    while y<last do
      local ey=math.min(last,16*(math.floor(y/16)+1))
      local a=left
      while a<right do
        local b=math.min(right,16*(math.floor(a/16)+1))
        local uv={(a%16+.01)/16,(y%16+.01)/16,(a%16+b-a-.01)/16,(y%16+ey-y-.01)/16}
        face({geometry(a,y),geometry(b,y),geometry(b,ey),geometry(a,ey)},rows[1+math.floor(y/16)][1+math.floor(a/16)],uv,n)
        a=b
      end
      y=ey
    end
  end
  local function slab(l,r,north,split,foot,low,sideX,sideY)
    local high=low+foot-split
    local front=foot+low
    local back=north+high
    paint(l,r,north,split,function(u,v)return {u,high,v+high} end,{0,1,0})
    paint(l,r,split,foot,function(u,v)return {u,front-v,front} end,{0,0,1})
    local mid=rows[1+math.floor(sideY/16)][1+math.floor(sideX/16)]
    local u,v=(sideX%16+.5)/16,(sideY%16+.5)/16
    local uv={u,v,u,v}
    face({{l,low,back},{l,low,front},{l,high,front},{l,high,back}},mid,uv,{-1,0,0})
    face({{r,low,front},{r,low,back},{r,high,back},{r,high,front}},mid,uv,{1,0,0})
    face({{r,low,back},{l,low,back},{l,high,back},{r,high,back}},mid,uv,{0,0,-1})
  end
  if name=="parcel" then slab(0,16,0,9,16,0,4,11)
  elseif name=="drawer" then slab(0,32,0,32,48,0,6,34)
  else
    for _,l in ipairs({1,42}) do
      for _,n in ipairs({6,32}) do slab(l,l+5,n,n+4,n+8,0,2,36) end
    end
    slab(0,48,3,31,36,3,4,34)
  end
end

function M.emit(cell,g,emit)
  if cell[3]=="parcel" or cell[3]=="drawer" or cell[3]=="metalDesk" then return storage(cell,g,emit) end
  local name,x,z=cell[3],cell[4],cell[5]
  local tiles=M.tiles[name]
  local function quad(p,mid,uv,n)
    local points={}
    for i,v in ipairs(p) do points[i]={x+v[1]/16,g+v[2]/16,z+v[3]/16} end
    emit(points,mid,uv,n)
  end
  local function surface(p,tx,ty,n)
    local mid=tiles[1+math.floor(ty/16)][1+math.floor(tx/16)]
    local u,v=(tx%16+.5)/16,(ty%16+.5)/16
    quad(p,mid,{u,v,u,v},n)
  end
  local function box(l,r,b,f,low,high,tx,ty)
    surface({{l,high,b},{r,high,b},{r,high,f},{l,high,f}},tx,ty,{0,1,0})
    surface({{l,low,f},{r,low,f},{r,high,f},{l,high,f}},tx,ty,{0,0,1})
    surface({{r,low,b},{l,low,b},{l,high,b},{r,high,b}},tx,ty,{0,0,-1})
    surface({{l,low,b},{l,low,f},{l,high,f},{l,high,b}},tx,ty,{-1,0,0})
    surface({{r,low,f},{r,low,b},{r,high,b},{r,high,f}},tx,ty,{1,0,0})
  end
  if stair(name) then
    local down=name:find("Down")
    local l,r,b,f=bounds(name)
    local reverse=name=="westUp" or name=="westDown"
    for i=0,7 do
      local a=l+i*(r-l)/8;local e=l+(i+1)*(r-l)/8
      local level=reverse and 7-i or i
      local high=(down and -16 or 0)+2*(level+1)
      local tx=name=="westUp" and 5 or 17
      box(a,e,b,f,down and -17 or 0,high,tx,24)
      box(reverse and e-1 or a,reverse and e or a+1,b,f,high,high+.2,name=="westUp" and 3 or (name=="eastDown" and 19 or 20),24)
    end
    if down then
      local edge=reverse and r or l
      box(edge-.2,edge+.2,b,f,-17,0,19,24)
    end
    for _,v in ipairs({b-1,f}) do
      local leftH=down and 1 or (reverse and 20 or 4)
      local rightH=down and 1 or (reverse and 4 or 20)
      for _,plane in ipairs({v,v+1}) do
        surface({{l,down and -17 or 0,plane},{r,down and -17 or 0,plane},{r,rightH,plane},{l,leftH,plane}},22,37,{0,0,plane==v and -1 or 1})
      end
      surface({{l,leftH,v},{r,rightH,v},{r,rightH,v+1},{l,leftH,v+1}},21,25,{0,1,0})
    end
    return
  end
  if name:find("stool") then
    -- One round orange cushion over the narrower metal pedestal and foot.
    local function ring(rad,depth,low,high,tx,ty,paint)
      for i=0,15 do
        local a=i*math.pi/8;local b=(i+1)*math.pi/8
        local ax,az=8+rad*math.cos(a),10+depth*math.sin(a)
        local bx,bz=8+rad*math.cos(b),10+depth*math.sin(b)
        local n={math.cos((a+b)/2),0,math.sin((a+b)/2)}
        surface({{ax,low,az},{bx,low,bz},{bx,high,bz},{ax,high,az}},tx,ty,n)
        surface({{8,high,10},{ax,high,az},{bx,high,bz},{8,high,10}},paint or tx,ty,{0,1,0})
      end
    end
    ring(4.5,4,0,1.1,7,13);ring(2,2,1,5.5,6,12)
    ring(5.8,4.8,5.5,6.8,7,9);ring(5.6,4.7,6.8,8,6,3)
    ring(4.7,3.8,8,8.18,7,1);ring(3.8,2.9,8.18,8.3,7,5)
    return
  end
  -- Project a rectangular native crop once over the cap and the front.
  local function panel(l,r,first,seam,foot,sideX,sideY)
    local back=foot-(seam-first);local high=foot-seam
    box(l,r,back,foot,0,high-.04,sideX,sideY)
    for _,isTop in ipairs({true,false}) do
      local start=isTop and first or seam;local stop=isTop and seam or foot
      local ty=start
      while ty<stop do
        local ey=math.min(stop,16*(1+math.floor(ty/16)))
        local tx=l
        while tx<r do
          local ex=math.min(r,16*(1+math.floor(tx/16)))
          local uv={(tx%16+.01)/16,(ty%16+.01)/16,(tx%16+ex-tx-.01)/16,(ty%16+ey-ty-.01)/16}
          local p
          if isTop then p={{tx,high,back+ty-first},{ex,high,back+ty-first},{ex,high,back+ey-first},{tx,high,back+ey-first}}
          else p={{tx,foot-ty,foot+.02},{ex,foot-ty,foot+.02},{ex,foot-ey,foot+.02},{tx,foot-ey,foot+.02}} end
          quad(p,tiles[1+math.floor(ty/16)][1+math.floor(tx/16)],uv,isTop and {0,1,0} or {0,0,1})
          tx=ex
        end
        ty=ey
      end
    end
  end
  if name=="reactor" then
    panel(2,16,7,14,31,8,20);panel(16,32,0,10,31,21,12)
    panel(6,15,0,5,14,8,4);panel(32,37,10,13,17,34,12);panel(32,37,21,24,29,34,24)
  else
    local tall=name=="panelC"
    panel(0,16,tall and 0 or 2,tall and 6 or 10,24,1,10)
  end
end
return M
