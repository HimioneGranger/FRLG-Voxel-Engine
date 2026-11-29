-- One Museum 1F divider, east of the staircase and west of the ticket desk.
-- The first tile's lid is in OVER; the last two depict the standing end
-- ornament. Those are separate surfaces of a single run.
local T={id='MuseumStairDivider',version='museum-pillar-height2',walkable=false,
  walls=true,heightAt=false,supersedes={},budget=600,stretchedAllowed=0,windingExempt=0}
local mids={671,659,679,687,695}
local witnesses={{671,1000518828,1026339324},{659,819212091,924199531},
  {679,526082232,924199531},{687,1661350859,924199531},{695,146582952,924199531},
  {668,1500018803,924199531},{641,1000518828,924199531}}
function T.applies(ctx) return ctx.mapId=='FR_PEWTER_CITY_MUSEUM_1F' end
function T.match(ctx)
  if not T.applies(ctx) or ctx.pair~='building__rom_082d4c2c' then return {} end
  local pillar=ctx:at(9,0)
  if not pillar or pillar.mid~=701 or not ctx.WH then return {} end
  local atlas=ctx.env.atlas
  if not atlas or not atlas.texels then return {} end
  for _,w in ipairs(witnesses) do
    for j,layer in ipairs({'under','over'}) do
      local px=atlas.texels(w[1],layer)
      if not px and j==1 then return {} end
      local h=17
      for i=1,256 do h=(h*33+(px and px[i] or -1)+2)%2147483647 end
      if h~=w[j+1] then return {} end
    end
  end
  local found={}
  for i,mid in ipairs(mids) do
    local c=ctx:at(11,4+i)
    if not c or c.mid~=mid or c.claimOwner or c.typeOwner then return {} end
    found[i]=c
  end
  return found
end
function T.classify(ctx,cells)
  -- WallPlanes emits the north pilaster's highest capital at g + ctx.WH.
  -- Use that same absolute level for every part of this partition.
  local pillarTop=ctx:at(9,0).hgt+ctx.WH
  for _,c in ipairs(cells) do
    ctx:claim(c.x,c.y,641,pillarTop-c.hgt)
    ctx:set(c,'suppressDecal',true)
  end
end
function T.props(ctx)
  local list=ctx:buffer('opaque')
  local vertex=ctx:newVfn()
  local cell=ctx:at(11,6)
  local g,h=cell.hgt,cell.claimH
  local bottom,top=g,g+h
  local x0,x1=11,12
  local z0,z1=5,9.875
  local function quad(points,mid,u0,v0,u1,v1,nx,ny,nz)
    local rect=ctx.env.underRect(mid)
    for _,i in ipairs({1,2,3,1,3,4}) do
      local pt=points[i]
      local u=(i==2 or i==3) and u1 or u0
      local v=i>=3 and v1 or v0
      list[#list+1]=vertex(pt[1],pt[2],pt[3],rect[1]+u/16*(rect[3]-rect[1]),rect[2]+v/16*(rect[4]-rect[2]),nx,ny,nz)
    end
  end
  local function cap(za,zb,mid,va,vb)
    quad({{x0,top,zb},{x1,top,zb},{x1,top,za},{x0,top,za}},mid,.02,vb,15.98,va,0,1,0)
  end
  -- The original continuous gold field, two narrow side borders and
  -- one transverse border at either end. Only constant-depth texel rows stretch.
  cap(z0,z0+1/16,679,15.5,15.5)
  cap(z0+1/16,z0+2/16,679,14.5,14.5)
  cap(z0+2/16,z1-2/16,659,7.5,7.5)
  cap(z1-2/16,z1-1/16,679,14.5,14.5)
  cap(z1-1/16,z1,679,15.5,15.5)
  -- The lip and toe retain their measured thickness. Native rows 12–14
  -- of mid668 are identical vertical wood stripes. Sample the middle one
  -- along the taller shaft, carrying only the stripe spacing around the sides.
  for _,r in ipairs({{h,h-.063,9,11},{h-.063,h-.105,11,12},{h-.105,.05,13.25,13.75},{.05,0,15,16}}) do
    for za=z0,math.ceil(z1)-1 do
      local zb=math.min(za+1,z1)
      local hw=16*(zb-za)-.02
      for _,side in ipairs({-1,1}) do
        local x=side<0 and x0 or x1
        local a,b=za,zb
        if side<0 then a,b=b,a end
        quad({{x,g+r[1],a},{x,g+r[1],b},{x,g+r[2],b},{x,g+r[2],a}},
          668,.02,r[3]+.02,hw,r[4]-.02,side,0,0)
      end
    end
    quad({{x0,g+r[1],z0},{x1,g+r[1],z0},{x1,g+r[2],z0},{x0,g+r[2],z0}},
      668,.02,r[3]+.02,15.98,r[4]-.02,0,0,-1)
  end
  -- Source rows 48..77 are the single carved south panel; rows 78..79
  -- belong to the ground. Preserve the native pattern, all four outlines and foot.
  local split=top-h*16/30
  local function endPanel(hi,lo,mid,rows)
    quad({{x1,hi,z1},{x0,hi,z1},{x0,lo,z1},{x1,lo,z1}},
      mid,15.98,.02,.02,rows-.02,0,0,1)
  end
  endPanel(top,split,687,16)
  endPanel(split,bottom,695,14)
end
return T
