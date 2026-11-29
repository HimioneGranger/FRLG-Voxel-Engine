-- Four white-cap shelving bays in the Museum research annex.
local T={id="MuseumBookcases",version="1",walkable=true,maxWalkH=2,walls=false,
 heightAt=false,supersedes={},budget=24000,stretchedAllowed=0,windingExempt=0}
local witnesses={{641,"under",1000518828},{641,"over",924199531},{642,"under",844642734},{642,"over",924199531},{717,"under",2121605240},{717,"over",924199531},{718,"under",1430274850},{718,"over",924199531},{725,"under",197513932},{725,"over",924199531},{726,"under",754878766},{726,"over",924199531},{733,"under",1041993909},{733,"over",924199531},{734,"under",301101723},{734,"over",924199531}}
local donors={{717,0,11},{717,1,11},{717,1,12},{717,2,12},{725,3,6},{725,6,6},{725,9,6},{725,12,6},{725,15,6},{725,6,12}}
local art={"ABBBBBBBBBBBBBBBBBBBBBBBBBBBBBBA","ACDCCCCCCCCCCCCCCCCCCCCCCCCCCDCA","ACDCCCCCCCCCCCCCCCCCCCCCCCCCCDCA","ACDCCCCCCCCCCCCCCCCCCCCCCCCCCDCA","ACDCCCCCCCCCCCCCCCCCCCCCCCCCCDCA","ACDCCCCCCCCCCCCCCCCCCCCCCCCCCDCA","ACDCCCCCCCCCCCCCCCCCCCCCCCCCCDCA","ACDCCCCCCCCCCCCCCCCCCCCCCCCCCDCA","ACDCCCCCCCCCCCCCCCCCCCCCCCCCCDCA","ADBDDDDDDDDDDDDDDDDDDDDDDDDDDBDA","ADAAAAAAAAAAAAAAAAAAAAAAAAAAAADA","ADAEEAFFAGGAHHAIIAJJADDAJJAFFADA","ADAEEAFFADDAHHAIIAJJAIIAJJAFFADA","ADAEEAFFAGGAAAAFFAJJADDAJJAFFADA","ADAAAAAAAAAABBAAAAAAAAAAAAAAAADA","ADABBBBBBBBBBBBBBBBBBBBBBBBBBADA","ADADDDDDDDDDDDDDDDDDDDDDDDDDDADA","ADABBAJJAFFAHHAFFAIIAAABBAIABADA","ADABBADDAFFAIIAFFAAIIAADDADABADA","ADABBAJJAFFAGGAFFAAAIIADDAIABADA","ADAAAAAAAAAAAAAAAAAAAAAAAAAABADA","ADABBBBBBBBBBBBBBBBBBBBBBBBBBADA","ADADDDDDDDDDDDDDDDDDDDDDDDDDDADA","ADAAAAAAAAAAAAAAAAAAAAAAAAAAAADA","ADADDDDDDDDDDDDDDDDDDDDDDDDDDADA","ADADDDDDDDDDDDDDDDDDDDDDDDDDDADA","ADADDDDDDDDDDDDDDDDDDDDDDDDDDADA","ADAAAAAAAAAAAAAAAAAAAAAAAAAAAADA","AAABBBBBBBBBBBBBBBBBBBBBBBBBBAAA"}
local bays={17,19,24,26}
local ids={{717,718},{725,726},{733,734}}
local function color(x,y) return art[y-10]:byte(x+1)-64 end
function T.applies(ctx) return ctx.mapId=="FR_PEWTER_CITY_MUSEUM_1F" end
function T.match(ctx)
 if not T.applies(ctx) or ctx.pair~='building__rom_082d4c2c' then return {} end
 local atlas=ctx.env.atlas
 if not atlas or not atlas.texels then return {} end
 for _,w in ipairs(witnesses) do
  local tex=atlas.texels(w[1],w[2])
  if not tex and w[2]=='under' then return {} end
  local h=17
  for i=1,256 do h=(h*33+(tex and tex[i] or -1)+2)%2147483647 end
  if h~=w[3] then return {} end
 end
 local cells={}
 for _,x0 in ipairs(bays) do for y=0,2 do for col=0,1 do
  local c=ctx:at(x0+col,y)
  if not c or c.mid~=ids[y+1][col+1] then return {} end
  if y>0 then
   if c.claimOwner or c.typeOwner then return {} end
   cells[#cells+1]=c
  end
 end end end
 return cells
end
function T.classify(ctx,cells)
 for _,c in ipairs(cells) do
  ctx:claim(c.x,c.y,642,1.25)
  ctx:set(c,"suppressDecal",true)
 end
end
-- The source map paints a 9px-deep cap, 2 courses of books and a solid toe
-- onto three tile rows. Assemble them at the back wall at native pixel scale.
function T.emitBay(ctx,s)
 local buf=s.under
 local vertex=ctx:newVfn()
 local uv={}
 for i,d in ipairs(donors) do
  local r=ctx.env.underRect(d[1])
  uv[i]={r[1]+(r[3]-r[1])*(d[2]+.5)/16,r[2]+(r[4]-r[2])*(d[3]+.5)/16}
 end
 local function face(p,a,b,c,d,nx,ny,nz)
  for _,v in ipairs({a,b,c,a,c,d}) do
   buf[#buf+1]=vertex(s.x0+v[1]/16,s.g+v[2]/16,1+v[3]/16,uv[p][1],uv[p][2],nx,ny,nz)
  end
 end
 local function south(x,X,y,Y,z,p) face(p,{x,y,z},{X,y,z},{X,Y,z},{x,Y,z},0,0,1) end
 local function top(x,X,z,Z,y,p) face(p,{x,y,z},{x,y,Z},{X,y,Z},{X,y,z},0,1,0) end
 local function box(x,y,z,X,Y,Z,p,cap,frontArtOnly,topArtOnly)
  if not frontArtOnly then south(x,X,y,Y,Z,p) end
  if not topArtOnly then top(x,X,z,Z,Y,cap or p) end
  face(p,{X,y,z},{x,y,z},{x,Y,z},{X,Y,z},0,0,-1)
  face(p,{x,y,z},{x,y,Z},{x,Y,Z},{x,Y,z},-1,0,0)
  face(p,{X,y,Z},{X,y,z},{X,Y,z},{X,Y,Z},1,0,0)
  face(p,{x,y,z},{X,y,z},{X,y,Z},{x,y,Z},0,-1,0)
 end
 local dark,panel,shadow=color(0,21),color(1,21),color(3,26)
 local depth=9
 local function imageRows(x0,X,y0,Y,draw)
  for y=y0,Y-1 do
   local x=x0
   while x<X do
    local pigment=color(x,y)
    local n=x+1
    while n<X and color(n,y)==pigment do n=n+1 end
    draw(x,n,y,pigment)
    x=n
   end
  end
 end
 local function frontArt(x0,X,y0,Y,z)
  imageRows(x0,X,y0,Y,function(x,n,y,p) south(x,n,39-y,40-y,z,p) end)
 end
 -- Closed casing: full-height end panels with a continuous narrow rim,
 -- opaque back wall, lower cabinet, overhanging lid and usable shelf boards.
 box(.4,0,.02,31.6,20,.7,dark)
 box(0,0,0,2,20,depth,dark,nil,true,true)
 box(30,0,0,32,20,depth,dark,nil,true,true)
 for _,side in ipairs({0,32}) do
  local sign=side==0 and -1 or 1
  local x=side+sign*.004
  local a,b,c,d={x,.7,.7},{x,.7,depth-.7},{x,19.3,depth-.7},{x,19.3,.7}
  if sign>0 then face(panel,b,a,d,c,sign,0,0) else face(panel,a,b,c,d,sign,0,0) end
 end
 box(2,0,.6,30,6,depth-.07,dark,nil,true)
 frontArt(2,30,34,40,depth-.058)
 frontArt(0,2,20,40,depth+.006)
 frontArt(30,32,20,40,depth+.006)
 for _,y in ipairs({26,32}) do
  box(2,40-y-2,.65,30,40-y,depth-.14,shadow,panel,true)
  frontArt(2,30,y,y+2,depth-.132)
 end
 box(0,19,.02,32,20,depth+.08,panel,nil,true,true)
 frontArt(0,32,20,21,depth+.09)
 imageRows(0,32,11,20,function(x,n,y,p) top(x,n,(y-11)*depth/9,(y-10)*depth/9,20.003,p) end)
 -- Per-column runs reproduce all gaps and the diagonally stepped spines.
 -- Spines are inset from each shelf lip; backs and protruding page edges
 -- are inferred from the white/purple casing and the book's own pigments.
 for _,range in ipairs({{22,26},{28,32}}) do
  for x=3,28 do
   local y=range[1]
   while y<range[2] do
    if color(x,y)==dark then y=y+1 else
     local first=y
     while y<range[2] and color(x,y)~=dark do y=y+1 end
     local z=depth-.85
     box(x,40-y,1.5,x+1,40-first,z,shadow,color(x,first),true)
     frontArt(x,x+1,first,y,z+.004)
     -- Dark lower pixel of spine is a painted shadow at shelf contact.
     if y<range[2] then box(x,40-range[2],1.5,x+1,40-y,z,dark) end
    end
   end
  end
 end
end
function T.props(ctx)
 local form=ctx.env.require('mesh/interiors/props/FurnitureForm')
 for _,x in ipairs(bays) do
  form.piece(ctx,nil,{tag="bookshelf",x0=x,x1=x+2,z0=1,z1=1+9/16,g=ctx:at(x,1).hgt,under=ctx:buffer("opaque")},{museumBookcase=true})
 end
end
return T
