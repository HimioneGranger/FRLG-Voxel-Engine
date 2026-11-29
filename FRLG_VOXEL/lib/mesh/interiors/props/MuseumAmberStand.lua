-- The mounted Old Amber remains native event 4; only its support is static.
local T={id='MuseumAmberStand',version='pedestal1',walkable=true,maxWalkH=1,walls=false,
  heightAt=false,supersedes={},budget=3200,stretchedAllowed=0,windingExempt=0}
local MID,FOOT,FLOOR=688,735,641
local HEIGHT=5/16
local witnesses={{641,"under",1000518828},{641,"over",924199531},{688,"under",1118634660},{688,"over",924199531},{735,"under",1900665187},{735,"over",924199531}}
local donors={{688,0,0},{688,1,1},{688,2,8},{688,2,9},{688,4,10},{735,0,2},{735,5,4},{735,0,6}}
local art={{1,2,3,3,3,3,3,3,3,3,3,3,3,3,2,1},{1,3,4,4,4,4,4,4,4,4,4,4,4,4,3,1},{3,4,4,4,5,5,5,5,5,5,5,5,4,4,4,3},{3,4,4,5,4,4,4,4,4,4,4,4,5,4,4,3},{3,4,4,5,4,4,4,4,4,4,4,4,5,4,4,3},{3,4,4,5,4,4,4,4,4,4,4,4,5,4,4,3},{3,4,4,5,4,4,4,4,4,4,4,4,5,4,4,3},{3,4,4,5,4,4,4,4,4,4,4,4,5,4,4,3},{3,4,4,4,5,5,5,5,5,5,5,5,4,4,4,3},{3,4,4,4,4,4,4,4,4,4,4,4,4,4,4,3},{6,5,4,4,4,4,4,4,4,4,4,4,4,4,5,6},{6,3,5,5,5,5,5,5,5,5,5,5,5,5,3,6},{6,3,5,5,3,7,7,7,7,7,7,3,5,5,3,6},{6,3,5,5,3,7,7,7,7,7,7,3,5,5,3,6},{8,6,5,5,5,3,3,3,3,3,3,5,5,5,6,8},{1,8,6,6,6,6,6,6,6,6,6,6,6,6,8,1}}
function T.applies(ctx) return ctx.mapId=='FR_PEWTER_CITY_MUSEUM_1F' end
function T.admit(ctx)
  if not T.applies(ctx) or ctx.pair~='building__rom_082d4c2c' then return false end
  local a=ctx.env.atlas
  if type(a)~='table' or type(a.texels)~='function' then return false end
  for _,w in ipairs(witnesses) do
    local v=a.texels(w[1],w[2]); if not v and w[2]=='under' then return false end
    local h=17
    for i=1,256 do h=(h*33+(v and v[i] or -1)+2)%2147483647 end
    if h~=w[3] then return false end
  end
  local top,foot=ctx:at(22,3),ctx:at(22,4)
  return top and top.mid==MID and foot and foot.mid==FOOT
end
function T.match(ctx)
  if not T.admit(ctx) then return {} end
  local a,b=ctx:at(22,3),ctx:at(22,4)
  if a.claimOwner or b.claimOwner then return {} end
  return {a,b}
end
function T.classify(ctx,cells)
  for _,c in ipairs(cells) do ctx:claim(c.x,c.y,FLOOR,HEIGHT);ctx:set(c,'suppressDecal',true) end
end
function T.props(ctx)
  local verts=ctx:buffer('opaque');local vertex=ctx:newVfn()
  local ground=ctx:at(22,3).hgt
  local uv={}
  for i,d in ipairs(donors) do
    local r=ctx.env.underRect(d[1])
    uv[i]={r[1]+(r[3]-r[1])*(d[2]+.5)/16,r[2]+(r[4]-r[2])*(d[3]+.5)/16}
  end
  local function quad(c,a,b,d,e,nx,ny,nz)
    for _,p in ipairs({a,b,d,a,d,e}) do
      verts[#verts+1]=vertex(22+p[1]/16,ground+p[2]/16,3+p[3]/16,uv[c][1],uv[c][2],nx,ny,nz)
    end
  end
  -- Native top rows 8..17 form the lid including inset. The upper corners
  -- narrow by two pixels. Lead the physical lid back across the event centre.
  for row=1,10 do
    local side=row==1 and 2 or (row==2 and 1 or 0)
    for x=side,15-side do
      local z=2+row
      quad(art[row][x+1],{x,5,z},{x,5,z+1},{x+1,5,z+1},{x+1,5,z},0,1,0)
    end
  end
  for row=1,6 do
    local top=5-(row-1)*5/6; local bottom=5-row*5/6
    local trim=(row==6) and 2 or (row==5 and 1 or 0)
    for x=0,15 do
      local sample=math.max(trim,math.min(15-trim,x))
      quad(art[10+row][sample+1],{x,top,13},{x,bottom,13},{x+1,bottom,13},{x+1,top,13},0,0,1)
    end
    local color=art[10+row][4]
    quad(color,{0,top,5},{0,bottom,5},{0,bottom,13},{0,top,13},-1,0,0)
    quad(color,{16,top,13},{16,bottom,13},{16,bottom,5},{16,top,5},1,0,0)
    quad(color,{2,top,3},{14,top,3},{14,bottom,3},{2,bottom,3},0,0,-1)
    for _,s in ipairs({{0,5,1,5},{1,5,1,4},{1,4,2,4},{2,4,2,3},
                       {14,3,14,4},{14,4,15,4},{15,4,15,5},{15,5,16,5}}) do
      quad(color,{s[1],top,s[2]},{s[3],top,s[4]},{s[3],bottom,s[4]},{s[1],bottom,s[2]},s[4]-s[2],0,s[1]-s[3])
    end
  end
end
T.deckHeight=HEIGHT
return T
