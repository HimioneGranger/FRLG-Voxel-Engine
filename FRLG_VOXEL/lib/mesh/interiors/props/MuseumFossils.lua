-- Pewter Museum downstairs. Each sign opens a different native fossil portrait.
local T={id="MuseumFossils",version="fossils1",walkable=true,maxWalkH=2,
  walls=false,heightAt=false,supersedes={},budget=65536,stretchedAllowed=0,windingExempt=0}
local witnesses={{641,"under",1000518828},{641,"over",924199531},{643,"under",1000518828},{643,"over",2111971120},{644,"under",1000518828},{644,"over",1904994656},{645,"under",1000518828},{645,"over",1884506521},{646,"under",1000518828},{646,"over",1383053783},{648,"under",512879148},{648,"over",924199531},{649,"under",2049935347},{649,"over",924199531},{650,"under",29689091},{650,"over",924199531},{651,"under",824739141},{651,"over",924199531},{652,"under",937236156},{652,"over",924199531},{653,"under",1324746969},{653,"over",924199531},{654,"under",1578512853},{654,"over",924199531},{662,"under",966970485},{662,"over",924199531},{675,"under",2070669790},{675,"over",924199531},{711,"under",318658207},{711,"over",924199531}}
local donors={{648,0,0},{648,1,0},{711,3,5},{648,5,0},{651,4,0},{651,5,0},{651,1,0},{648,5,1}}
local plaque={{5,1,1,1,1,1,1,1,1,1,1,1,1,6},{1,7,7,7,7,7,7,7,7,7,7,7,7,1},{1,7,2,2,7,2,2,7,2,7,2,2,7,1},{1,7,7,7,7,7,7,7,7,7,7,7,7,1},{1,7,2,7,2,7,2,2,7,2,7,2,7,1},{1,7,7,7,7,7,7,7,7,7,7,7,7,1},{1,7,4,4,7,7,7,7,7,7,4,4,7,1},{8,1,8,8,1,1,1,1,1,1,8,8,1,8}}
local rows={{643,644,645,646},{651,652,653,654,675},{648,662,649,650,675}}
local exhibits={{row=3,helper="MuseumAerodactyl"},{row=6,helper="MuseumKabutops"}}

function T.applies(ctx) return ctx.mapId=="FR_PEWTER_CITY_MUSEUM_1F" end
function T.match(ctx)
  if not T.applies(ctx) then return {} end
  local atlas=ctx.env.atlas
  if not atlas or not atlas.texels or not atlas.museumFossilUV then return {} end
  for _,w in ipairs(witnesses) do
    local samples=atlas.texels(w[1],w[2])
    if not samples and w[2]=="under" then return {} end
    local h=17
    for i=1,256 do h=(h*33+(samples and samples[i] or -1)+2)%2147483647 end
    if h~=w[3] then return {} end
  end
  local cells={}
  for _,exhibit in ipairs(exhibits) do
    for j,row in ipairs(rows) do
      for i,mid in ipairs(row) do
        local cell=ctx:at(2+i,exhibit.row+j-1)
        if not cell or cell.mid~=mid or cell.typeOwner or cell.claimOwner then return {} end
        cells[#cells+1]=cell
      end
    end
  end
  return cells
end
function T.classify(ctx,cells)
  for _,cell in ipairs(cells) do
    ctx:claim(cell.x,cell.y,641,.7)
    ctx:set(cell,"suppressDecal",true)
  end
end
function T.props(ctx)
  local out=ctx:buffer("opaque")
  local geometry=ctx:newVfn()
  local uv={}
  for i,v in ipairs(donors) do
    local r=ctx.env.underRect(v[1])
    uv[i]={r[1]+(r[3]-r[1])*(v[2]+.5)/16,r[2]+(r[4]-r[2])*(v[3]+.5)/16}
  end
  local function face(c,a,b,d,e,nx,ny,nz)
    local u,v=uv[c][1],uv[c][2]
    for _,pt in ipairs({a,b,d,a,d,e}) do
      out[#out+1]=geometry(pt[1],pt[2],pt[3],u,v,nx,ny,nz)
    end
  end
  local function box(x,y,z,X,Y,Z,c)
    local a,b,d,e={x,y,z},{X,y,z},{X,y,Z},{x,y,Z}
    local f,g,h,i={x,Y,z},{X,Y,z},{X,Y,Z},{x,Y,Z}
    face(c,a,f,g,b,0,0,-1)
    face(c,b,g,h,d,1,0,0)
    face(c,d,h,i,e,0,0,1)
    face(c,e,i,f,a,-1,0,0)
    face(c,f,i,h,g,0,1,0)
    face(c,a,b,d,e,0,-1,0)
  end
  ctx.martGlass=ctx.martGlass or {}
  for _,exhibit in ipairs(exhibits) do
    local z=exhibit.row+1.68
    local ground=ctx:at(4,exhibit.row+1).hgt
    local x0,x1=3.04,6.96
    local z0,z1=z-.70,z+.70
    local deck,top=ground+.20,ground+1.88
    box(x0,ground,z0,x1,ground+.15,z1,4)
    box(x0,ground+.15,z0,x1,ground+.18,z1,1)
    box(x0+.025,ground+.18,z0+.025,x1-.025,deck,z1-.025,3)
    local rail=.04
    for _,x in ipairs({x0,x1-rail}) do
      for _,side in ipairs({z0,z1-rail}) do box(x,deck,side,x+rail,top,side+rail,2) end
      box(x,top-rail,z0,x+rail,top,z1,2)
    end
    for _,side in ipairs({z0,z1-rail}) do box(x0+rail,top-rail,side,x1-rail,top,side+rail,2) end
    local function pane(a,b,d,e)
      ctx.martGlass[#ctx.martGlass+1]={owner="type:MuseumFossils:"..exhibit.helper,points={a,b,d,e}}
    end
    pane({x0,deck,z1},{x1,deck,z1},{x1,top,z1},{x0,top,z1})
    pane({x1,deck,z0},{x0,deck,z0},{x0,top,z0},{x1,top,z0})
    pane({x0,deck,z0},{x0,deck,z1},{x0,top,z1},{x0,top,z0})
    pane({x1,deck,z1},{x1,deck,z0},{x1,top,z0},{x1,top,z1})
    pane({x0,top,z0},{x1,top,z0},{x1,top,z1},{x0,top,z1})
    -- The gold-footed original label sits at the sign's actual interaction column.
    for j,row in ipairs(plaque) do for i,c in ipairs(row) do
      local x=4+(i-1+1)/16
      local y=ground+.33-(j-1)*.036
      local front=z1+.006+(j-1)*.010
      face(c,{x,y,front},{x,y-.036,front+.010},{x+.0625,y-.036,front+.010},{x+.0625,y,front},0,.268,.963)
    end end
    ctx.env.require("mesh/interiors/props/"..exhibit.helper).emit(ctx,5,deck,z)
  end
end
return T
