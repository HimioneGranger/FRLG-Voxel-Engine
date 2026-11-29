local M={}
M.rooms={["FR_SILPH_CO_2F"]={["26,1"]={618,824,"westUp",26,1,0,0},["27,1"]={619,824,"westUp",26,1,1,0},["28,1"]={824,824,"westUp",26,1,2,0},["26,2"]={626,820,"westUp",26,1,0,1},["27,2"]={627,820,"westUp",26,1,1,1},["28,2"]={628,820,"westUp",26,1,2,1},["26,3"]={634,820,"westUp",26,1,0,2},["27,3"]={635,820,"westUp",26,1,1,2},["28,3"]={636,820,"westUp",26,1,2,2},["30,1"]={824,824,"westDown",30,1,0,0},["31,1"]={824,824,"westDown",30,1,1,0},["32,1"]={623,824,"westDown",30,1,2,0},["30,2"]={629,820,"westDown",30,1,0,1},["31,2"]={630,820,"westDown",30,1,1,1},["32,2"]={631,820,"westDown",30,1,2,1},["30,3"]={637,820,"westDown",30,1,0,2},["31,3"]={638,820,"westDown",30,1,1,2},["32,3"]={639,820,"westDown",30,1,2,2}},["FR_SILPH_CO_3F"]={["26,1"]={852,824,"eastDown",26,1,0,0},["27,1"]={824,824,"eastDown",26,1,1,0},["28,1"]={824,824,"eastDown",26,1,2,0},["26,2"]={850,820,"eastDown",26,1,0,1},["27,2"]={851,820,"eastDown",26,1,1,1},["28,2"]={946,820,"eastDown",26,1,2,1},["26,3"]={858,820,"eastDown",26,1,0,2},["27,3"]={859,820,"eastDown",26,1,1,2},["28,3"]={860,820,"eastDown",26,1,2,2},["30,1"]={824,824,"eastUp",30,1,0,0},["31,1"]={848,824,"eastUp",30,1,1,0},["32,1"]={849,824,"eastUp",30,1,2,0},["30,2"]={947,820,"eastUp",30,1,0,1},["31,2"]={856,820,"eastUp",30,1,1,1},["32,2"]={857,820,"eastUp",30,1,2,1},["30,3"]={937,820,"eastUp",30,1,0,2},["31,3"]={864,820,"eastUp",30,1,1,2},["32,3"]={865,820,"eastUp",30,1,2,2}},["FR_SILPH_CO_4F"]={["26,1"]={618,824,"westUp",26,1,0,0},["27,1"]={619,824,"westUp",26,1,1,0},["28,1"]={824,824,"westUp",26,1,2,0},["26,2"]={626,820,"westUp",26,1,0,1},["27,2"]={627,820,"westUp",26,1,1,1},["28,2"]={628,820,"westUp",26,1,2,1},["26,3"]={634,820,"westUp",26,1,0,2},["27,3"]={635,820,"westUp",26,1,1,2},["28,3"]={636,820,"westUp",26,1,2,2},["30,1"]={824,824,"westDown",30,1,0,0},["31,1"]={824,824,"westDown",30,1,1,0},["32,1"]={623,824,"westDown",30,1,2,0},["30,2"]={629,820,"westDown",30,1,0,1},["31,2"]={630,820,"westDown",30,1,1,1},["32,2"]={631,820,"westDown",30,1,2,1},["30,3"]={637,820,"westDown",30,1,0,2},["31,3"]={638,820,"westDown",30,1,1,2},["32,3"]={639,820,"westDown",30,1,2,2}}}
M.tiles={["westUp"]={{618,619,824},{626,627,628},{634,635,636}},["westDown"]={{824,824,623},{629,630,631},{637,638,639}},["eastDown"]={{852,824,824},{850,851,946},{858,859,860}},["eastUp"]={{824,848,849},{947,856,857},{937,864,865}}}
M.caps={["FR_SILPH_CO_2F"]={{184,32,200,120},{0,120,80,128},{112,120,184,128},{200,120,464,128},{496,120,576,128},{424,200,576,208},{424,208,440,240},{0,232,80,240},{112,232,216,240},{200,240,216,352},{424,296,440,352}},["FR_SILPH_CO_3F"]={{0,120,344,128},{424,120,576,128},{152,128,168,160},{328,128,344,160},{424,128,440,160},{152,216,168,248},{328,216,344,248},{424,216,440,248},{0,248,344,256},{424,248,576,256}},["FR_SILPH_CO_4F"]={{392,136,464,144},{496,136,576,144},{152,32,168,168},{312,32,328,168},{168,168,224,176},{256,168,312,176},{152,176,168,248},{312,176,328,248},{0,248,48,256},{80,248,152,256},{168,248,224,256},{256,248,312,256},{392,144,408,352}}}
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
function M.emit(cell,g,emit)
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
      local tx=(name=="westUp" or name=="eastDown") and 17 or 21
      box(a,e,b,f,down and -17 or 0,high,tx,24)
      box(reverse and e-1 or a,reverse and e or a+1,b,f,high,high+.2,(name=="westUp" or name=="eastDown") and 19 or 20,24)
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
end
return M
