-- Reviewed native pane masks. These are positions and art identities, not a
-- palette-wide guess: beige house blue foundations must never become glass.
local M={REVISION='fr-native-panes-4'}
local specs={
-- Mixed storefront on the east side of Cerulean.
 [702]={856403678,1384987556,9,'house'},
 -- Split blue sliding glass one row beyond the Gym facade.
 [347]={393606623,1384987556,13,"split"},
 -- Gym clerestory and the row of small lower panes. Exclude sign, bronze trim and door.
 [336]={437668782,1384987556,15,'gym'},[337]={1700832997,1384987556,15,'gym'},
 [341]={30265113,1384987556,15,'gym'},[342]={2034966651,1384987556,15,'gym'},
 -- Round lab windows split across two tiles, and the downstairs panes.
 [705]={422445072,2142222633,10,'lab'},[720]={1311762255,1384987556,10,'lab'},
 [707]={1391397595,1724838089,10,'lab'},[708]={1446837720,1722515545,10,'lab'},
 [709]={1159435318,611780809,10,'lab'},[713]={1630890359,1384987556,9,'lab'},
 [728]={338661338,1384987556,9,'lab'},[715]={1595643062,1384987556,9,'lab'},
 [716]={2142417357,1384987556,9,'lab'},
 [340]={977945208,1384987556,15,'gym'},[773]={2043275415,1384987556,15,'gym'},
 -- Celadon apartment rows. Glass straddles the bottom two and top four rows
 -- of adjacent tiles. Keep the gold sill, pale siding and purple trim unlit.
 [744]={854730513,1817993032,16,'upper'},[745]={980040425,1612663961,16,'upper'},
 [746]={689169569,109369605,16,'upper'},[747]={854730513,456372907,16,'upper'},
 [748]={980040425,1665728131,16,'upper'},[768]={980040425,757955937,16,'upper'},
 [771]={854730513,2136666047,16,'upper'},
 [752]={1532769968,1565045582,16,'middle'},[753]={1259865856,87854937,16,'middle'},
 [754]={1647034455,928517374,16,'middle'},[755]={1532769968,72467776,16,'middle'},
 [756]={1259865856,1632414911,16,'middle'},[776]={1259865856,1401993776,16,'middle'},
 [779]={1532769968,1933565527,16,'middle'},[788]={1086636024,1681688644,4,'lower'},
 [790]={1532769968,1001254741,16,'middle'},[743]={1413469183,1384987556,4,'lower'},
 [760]={466036556,1384987556,4,'lower'},[761]={766947120,1384987556,4,'lower'},
 [762]={756427872,1384987556,4,'lower'},[763]={2090354628,1384987556,4,'lower'},
 [764]={1405334668,1384987556,4,'lower'},[765]={1062891781,1384987556,4,'lower'},
 [766]={1706303859,1384987556,4,'lower'},

 [694]={2126451128,1384987556,10,'house'},[695]={1332670795,1384987556,10,'house'},
 [701]={1336214877,1384987556,10,'house'},[703]={902050519,1384987556,10,'house'},
 [704]={1997564155,1384987556,10,'house'},
 [88]={1159435318,1735860555,16,'center'},[89]={1893611761,1384987556,16,'center'},
 [91]={1501019904,1384987556,16,'center'},[407]={1159435318,679114622,16,'center'},
 -- Complete native PC door glass; exact MID98 art, excluding its dark frame.
 [98]={280254180,1384987556,13,'center'},
 -- Lavender purple houses: glass is dark slate, also used by trim elsewhere.
 -- Reviewed local rectangles isolate the pane, including its one-row top.
 [664]={110595419,1108708088,16,'house',{9,15,13,16}},
 [665]={917194690,1384987556,16,'house',{3,15,7,16}},
 [667]={385131693,1384987556,16,'house',{9,15,13,16}},
 [668]={110595419,1386268169,16,'house',{3,15,7,16}},
 [672]={302677267,1384987556,6,'house',{9,0,13,6}},
 [673]={383222722,1384987556,6,'house',{3,0,7,6}},
 [675]={1059580598,1384987556,6,'house',{9,0,13,6}},
 [676]={573641762,1384987556,6,'house',{3,0,7,6}},
}
local function hash(t)
 local h=17;for i=1,256 do h=(h*131+(t and t[i] or -1)+1)%2147483647 end;return h
end
local function glass(v)
 if not v or v<0 then return false end
 local r,g,b=math.floor(v/65536)%256,math.floor(v/256)%256,v%256
 return b>=170 and b-r>=60 and g>=r
end
-- Known glass colours, constrained to reviewed tile art and rows. Some IDs
-- repeat in different secondary tilesets (notably Lab 704 and house 704).
local lab704={1159435318,1659121719,10,'lab'}
local houseDoor={1673764682,1384987556,5,'door'}
local function panePixel(kind,v,y,x)
 if kind=='door' then return y>=2 and x>=4 and x<12 and v==0x94c5d6 end
 if kind=='split' then return y>=1 and x>=1 and x<=14 and x~=7 and x~=8 and (v==0x4a84c5 or v==0x63a5de or v==0x9cd6ff) end
 if kind=='gym' then
   return (y<5 or y==13 or y==14) and (v==0x4a84c5 or v==0x63a5de or v==0x9cd6ff)
 elseif kind=='lab' then
   return v==0x3a7bde or v==0x639cef or v==0x9ccef7
 end
 if kind=='upper' or kind=='middle' or kind=='lower' then
   return (kind~='upper' and y<4 and (v==0x73bdf7 or v==0xcedeef or v==0xf7f7ff or v==0x9cd6ff))
     or (kind~='lower' and y>=14 and (v==0x63a5de or v==0xcedeef))
 end
 return glass(v)
end
local function masks(atlas,needed,checkpoint)
 local out={}
 for mid,s in pairs(specs)do if not needed or needed[mid] then
  if checkpoint then checkpoint() end
  local under,over=atlas.texels(mid,'under'),atlas.texels(mid,'over')
  local hu,hv=hash(under),hash(over)
  local s=(mid==704 and hu==lab704[1] and hv==lab704[2]) and lab704 or (mid==664 and hu==houseDoor[1] and hv==houseDoor[2]) and houseDoor or s
  if hu==s[1] and hv==s[2] then
   local byLayer={kind=s[4]};out[mid]=byLayer
   for _,layer in ipairs{'under','over'}do
    local fn=layer=='under' and atlas.underRect or atlas.overRect
    local u0,v0=fn(mid)
    local tex=layer=='under' and under or over
    if u0 and tex then
     local bx,bz=math.floor(u0*atlas.w/16)*16,math.floor(v0*atlas.h/16)*16
     local rects={}
     for y=0,s[3]-1 do
      local x=0
      while x<16 do
       local function on(col)
        local i=y*16+col+1
        local r=s[5]
        local pane=r and col>=r[1] and col<r[3] and y>=r[2] and y<r[4] and tex[i]==0x424a6b
        return (r and pane or not r and panePixel(s[4],tex[i],y,col)) and not(layer=='under' and over and over[i] and over[i]>=0)
       end
       if on(x)then local a=x;x=x+1;while x<16 and on(x)do x=x+1 end
        rects[#rects+1]={(bx+a)/atlas.w,(bz+y)/atlas.h,(bx+x)/atlas.w,(bz+y+1)/atlas.h}
       else x=x+1 end
      end
     end
     byLayer[layer]=rects
    end
   end
  end
 end end
 return out
end
function M.apply(geom,input,checkpoint)
 local atlas=input and input.atlas
 if not(atlas and atlas.texels and atlas.underRect and atlas.overRect and atlas.w and atlas.h and input.cellAt)then return 0 end
 if not (geom.stats and geom.stats.buildingInfo and geom.stats.buildingInfo[1]) then return 0 end
 -- Probe just the tile IDs the placed buildings can actually reference.
 local needed={}
 for _,b in ipairs(geom.stats.buildingInfo)do
  for _,d in ipairs(b.doors or {}) do
   local c=input.cellAt(d.x,d.z)
   if c and specs[c.mid] then needed[c.mid]=true end
  end
  for y=b.minY,b.maxY do for x=b.minX,b.maxX do
   local c=input.cellAt(x,y)
   if c and specs[c.mid] then needed[c.mid]=true end
  end end
 end
 if not next(needed) then return 0 end
 local reviewed=masks(atlas,needed,checkpoint);local owners={}
 for _,b in ipairs(geom.stats and geom.stats.buildingInfo or{})do
  local ids={};local kind
  for y=b.minY,b.maxY do for x=b.minX,b.maxX do
   local c=input.cellAt(x,y);local match=c and reviewed[c.mid]
   if match then ids[c.mid]=match;kind=kind or match.kind end
  end end
  for _,d in ipairs(b.doors or {}) do
   local c=input.cellAt(d.x,d.z)
   local hit=c and reviewed[c.mid]
   if hit and (hit.kind=='split' or hit.kind=='door' or c.mid==98) then ids[c.mid]=hit;kind=kind or hit.kind end
  end
  if kind then
   -- Even a pane family with no surviving vertical triangle must suppress
   -- the legacy broad blue-foundation detector; do not fabricate a pane.
   b.nativeLightPanes={};b.lightingPaneOverride=true
   owners[#owners+1]={b=b,ids=ids}
  end
 end
 if #owners==0 then return 0 end
 local rows={}
 for _,o in ipairs(owners) do
  for row=math.floor(o.b.minY-.15),math.floor(o.b.maxY+1.15) do
   local list=rows[row] or {};rows[row]=list;list[#list+1]=o
  end
 end
 local count=0
 for _,name in ipairs{'opaque','cutoutUnder','cutoutOver','cutoutKeyed'}do
  local layer=name=='cutoutOver' and 'over' or 'under'
  local vs=geom[name]or{}
  for i=1,#vs-2,3 do
   if checkpoint and i%1536==1 then checkpoint() end
   local a,b,c=vs[i],vs[i+1],vs[i+2]
   local ny=math.abs((a[7]or 0)+(b[7]or 0)+(c[7]or 0))
   local nx,nz=(a[6]or 0)+(b[6]or 0)+(c[6]or 0),(a[8]or 0)+(b[8]or 0)+(c[8]or 0)
   if nx*nx+nz*nz>1e-8 and ny<.25*math.sqrt(nx*nx+nz*nz) then
    local x,y,z=(a[1]+b[1]+c[1])/3,(a[2]+b[2]+c[2])/3,(a[3]+b[3]+c[3])/3
    local candidates=rows[math.floor(z)]
    if candidates then
    local u0,u1=math.min(a[4],b[4],c[4]),math.max(a[4],b[4],c[4])
    local v0,v1=math.min(a[5],b[5],c[5]),math.max(a[5],b[5],c[5])
    for _,owner in ipairs(candidates)do local building=owner.b
     if x>=building.minX-.15 and x<=building.maxX+1.15 and z>=building.minY-.15 and z<=building.maxY+1.15 and y>building.groundY then
      local rects={}
      for _,mask in pairs(owner.ids)do for _,r in ipairs(mask[layer]or{})do
       if u1>=r[1] and u0<=r[3] and v1>=r[2] and v0<=r[4]then rects[#rects+1]=r end
      end end
      if #rects>0 then
       building.nativeLightPanes[#building.nativeLightPanes+1]={vertices={a,b,c},layer=layer,rects=rects,maskUnits='uv'}
       count=count+1
      end
     end
    end end
   end
  end
 end
 return count
end
M._masks=masks
return M
