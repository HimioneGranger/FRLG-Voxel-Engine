-- Museum side-entry workroom. Coordinates within an assembly are native pixels.
local T={id="MuseumAnnex",version="receptionStools4",walkable=true,maxWalkH=2,walls=true,
  heightAt=false,supersedes={},budget=26000,stretchedAllowed=0,windingExempt=0}
local witnesses={{26,"under",888265473},{26,"over",924199531},{641,"under",1000518828},{641,"over",924199531},{642,"under",844642734},{642,"over",924199531},{661,"under",876689562},{661,"over",924199531},{716,"under",1000518828},{716,"over",1764519368},{724,"under",399747233},{724,"over",924199531},{732,"under",2007195079},{732,"over",924199531}}
local receptionWitnesses={{669,"under",152712340},{669,"over",924199531},{675,"under",2070669790},{675,"over",924199531}}
local donors={{641,0,0},{641,1,1},{661,1,12},{661,2,13},{724,4,9},{26,14,0},{724,3,1},{724,1,0},{724,14,0},{724,2,5},{724,2,8},{642,0,0},{661,5,2},{661,5,3},{661,6,3},{661,7,7}}
local bench={"AAAAAAAAAAAAAAAA","ABCCCCCCBBBBBABA","AADEEEFCCCCCCCAA","ABDEEEFCEEEEFCBA","ABDEEEFCEEEGGCCA","ACDEEEFCEEEEFCED","DHDEEEFCEEEEFCED","DHDEEEFCEEEEFCED","DHDEEEFCEEEGGCED","DHDFFFFCFFFFFCED","DHDGGGGDGGGGGDFD","DHDGGGGDGGGGGDGD","DHDGGGGDGGGGGDGD","DHDGGGGDGGGGGDGD","DHDGGGGDGGGGCDDD","DHDDDDDDDDDDDDID","DHDCCCCCCCCCCDID","DHDGGGGGGGGGGDID","DHDGGGGDGGGDGDID","DHDDDDDDDDDDDDID","DHIIIIIIIIIIIIID","DHJJJJJJJJJJJJID","DHJHHJJHHJJHHJID","DHHJJHHJJHHJJHID","DHKKCCCCCKKHHDJD","DHKDEEEGEDKJDHJD","DHKDEEEGGDDDHJJD","DHKDEEEGEDKJJHJD","DHKDGGGGGDKHHJJD","DHKKDDDDDKKJJHJD","DHKKKKKKKKKHHJJD","DHHJJHHJJHHJJHJD","DIIIIIIIIIIIIIID","DDDDDDDDDDDDDDDD","LDCCDCCDDCCDCCDL","LDCCDDDDDDDDCCDL","LDIIDCCCCCCDIIDL","LDIIDCCCCCCDIIDL","LDIIDCAAAACDIIDL","LADDCCAAAACCDDAL","LALAAAAAAAAAALAL","LALAAAAAAAAAALAL","LALAAAAAAAAAALAL","LALAAAAAAAAAALAL","LAALAAAAAAAALAAL","LLAALLLLLLLLAALL","LALAAAAAAAAAALAL","LLLLLLLLLLLLLLLL"}
local stool={"AAAAAAAAAAAAAAAA","ABABBBBBBBBBBABA","AABBAMMMMMMABBAA","ABBMMNOOOONMMBBA","ABMNOOOOOOOONMBA","AMNOOONNNNOOONMA","AMOOONNMMNNOOOMA","AMOOONMPPMNOOOMA","AMOOONNMMNNOOOMA","AMOOOONNNNOOOOMA","AMNOOOOOOOOOONMA","AMNNNOOOOOONNNMA","ACMNNNNNNNNNNMCA","ACDMMNNNNNNMMDCA","ACDCCDDDDDDCCDCA","AACDDCCCCCCDDCAA"}
local function color(art,x,y) return art[y+1]:byte(x+1)-64 end
function T.applies(ctx) return ctx.mapId=="FR_PEWTER_CITY_MUSEUM_1F" end
local function matchesArt(atlas,required)
  for _,w in ipairs(required) do
    local pix=atlas.texels(w[1],w[2])
    if not pix and w[2]=="under" then return false end
    local h=17
    for i=1,256 do h=(h*33+(pix and pix[i] or -1)+2)%2147483647 end
    if h~=w[3] then return false end
  end
  return true
end
function T.match(ctx)
  if not T.applies(ctx) then return {} end
  local atlas=ctx.env.atlas
  if not atlas or not atlas.texels or not matchesArt(atlas,witnesses) then return {} end
  local cells={}
  for _,row in ipairs({3,6}) do
    for _,slot in ipairs({{27,row,716},{27,row+1,724},{27,row+2,732},{26,row+1,661}}) do
      local c=ctx:at(slot[1],slot[2])
      if not c or c.mid~=slot[3] or c.typeOwner or c.claimOwner then return {} end
      cells[#cells+1]=c
    end
  end
  if matchesArt(atlas,receptionWitnesses) then
    for _,y in ipairs({3,5}) do
      local c=ctx:at(16,y)
      if c and c.mid==669 and not c.typeOwner and not c.claimOwner then
        cells[#cells+1]=c
      end
    end
  end
  return cells
end
function T.classify(ctx,cells)
  for _,c in ipairs(cells) do
    ctx:claim(c.x,c.y,c.x==16 and 675 or 641,c.x==27 and .46 or .36)
    ctx:set(c,"suppressDecal",true)
  end
end
function T.props(ctx)
  local list=ctx:buffer("opaque")
  local makeVertex=ctx:newVfn()
  local uv={}
  for i,s in ipairs(donors) do
    local r=ctx.env.underRect(s[1])
    uv[i]={r[1]+(r[3]-r[1])*(s[2]+.5)/16,r[2]+(r[4]-r[2])*(s[3]+.5)/16}
  end
  local ox,oz,g
  local function face(c,a,b,d,e,nx,ny,nz)
    for _,p in ipairs({a,b,d,a,d,e}) do
      list[#list+1]=makeVertex(ox+p[1]/16,g+p[2]/16,oz+p[3]/16,uv[c][1],uv[c][2],nx,ny,nz)
    end
  end
  local function top(x,h,z,X,Z,c)
    face(c,{x,h,z},{x,h,Z},{X,h,Z},{X,h,z},0,1,0)
  end
  local function front(x,h,z,X,H,c)
    face(c,{x,h,z},{X,h,z},{X,H,z},{x,H,z},0,0,1)
  end
  local function shell(x,h,z,X,H,Z,side,cap,south)
    face(side,{x,h,z},{x,H,z},{X,H,z},{X,h,z},0,0,-1)
    face(side,{X,h,z},{X,H,z},{X,H,Z},{X,h,Z},1,0,0)
    face(side,{x,h,Z},{x,H,Z},{x,H,z},{x,h,z},-1,0,0)
    face(side,{x,h,z},{X,h,z},{X,h,Z},{x,h,Z},0,-1,0)
    if cap then top(x,H,z,X,Z,cap) end
    if south then front(x,h,Z,X,H,south) end
  end
  local function B(x,y) return color(bench,x,y) end
  local trim,iron,gray,white=B(0,31),B(2,38),B(7,8),B(8,8)
  local wood,darkWood=B(5,21),B(1,32)
  local function workbench()
    -- Native tabletop y6..33, apron 32..34, feet 36..40. Source y and
    -- height sum to the ground-plane z at the native reading angle.
    for _,x in ipairs({1,12.5}) do for _,z in ipairs({15,36.8}) do
      shell(x,.65,z,x+2.4,6,z+2.4,darkWood,wood,darkWood)
      shell(x,0,z,x+2.4,.65,z+2.4,trim,trim,trim)
    end end
    shell(.1,5.7,13.4,15.9,7.35,40.15,darkWood,nil,darkWood)
    shell(.1,5.15,13.4,15.9,5.7,40.15,trim,trim,trim)
    for y=6,32 do for x=0,15 do
      local c
      if x==0 or x==15 then c=trim
      elseif x==1 then c=B(1,24)
      elseif x==14 or y==32 then c=darkWood
      else c=B(x,22+(y%2)) end
      top(.1+x*.9875,7.35,13.4+(y-6)*26.75/27,.1+(x+1)*.9875,13.4+(y-5)*26.75/27,c)
    end end
    -- The native view sees the top and south casing of a west-facing CRT.
    shell(2,7.35,17.5,14.3,10.8,27.0,gray,gray,nil)
    for y=16,19 do for x=2,13 do
      front(x,7.35+(19-y)*.8625,27.0,x+1,7.35+(20-y)*.8625,B(x,y))
    end end
    local function casing(l,r,Y,first)
      local zfront=26.6
      local zback=Y+first
      shell(l,10.8,zback,r,Y,zfront,B(9,12),nil,nil)
      for py=first,9 do for px=l,r-1 do
        local c=B(px,py)
        if c==B(0,0) or c==B(1,1) then c=gray end
        top(px,Y,zback+(py-first)*(zfront-zback)/(10-first),px+1,zback+(py-first+1)*(zfront-zback)/(10-first),c)
      end end
      for py=10,15 do for px=l,r-1 do
        front(px,10.8+(15-py)*(Y-10.8)/6,zfront,px+1,10.8+(16-py)*(Y-10.8)/6,B(px,py))
      end end
    end
    casing(2,7,16.65,2)
    casing(7,14,15.85,3)
    -- Only the operator-facing side has phosphor glass. Give the bezel its
    -- own physical depth and clipped aperture inside the warm grey casing.
    -- Layout is reconstructed on this otherwise unseen face.
    local monitorWhite=B(4,9)
    local monitorWarm=B(4,11)
    local screen=B(2,10)
    local function operatorPanel(x,h,z,H,Z,c)
      face(c,{x,h,z},{x,h,Z},{x,H,Z},{x,H,z},-1,0,0)
    end
    -- Carry the native base's inset casing course round to the operator.
    -- A shallow drive slot and button make its unseen front legible.
    operatorPanel(1.985,7.60,17.77,10.48,26.74,monitorWarm)
    operatorPanel(1.975,9.47,18.40,9.86,23.30,trim)
    operatorPanel(1.975,8.10,25.18,8.56,25.89,gray)
    local bezelEnd=1.42
    local glassX=1.75
    local function bevelWindow(x,h0,h1,z0,z1,chamfer)
      return {{x,h0,z0+chamfer},{x,h0+chamfer,z0},{x,h1-chamfer,z0},
              {x,h1,z0+chamfer},{x,h1,z1-chamfer},{x,h1-chamfer,z1},
              {x,h0+chamfer,z1},{x,h0,z1-chamfer}}
    end
    local lip=bevelWindow(bezelEnd,11.05,16.53,18.81,26.47,.29)
    local aperture=bevelWindow(bezelEnd,11.91,16.04,19.38,25.90,.44)
    local glass=bevelWindow(glassX,12.12,15.86,19.56,25.72,.40)
    for i,a in ipairs(lip) do
      local j=i%#lip+1
      local b=lip[j]
      local behindA,behindB={2,a[2],a[3]},{2,b[2],b[3]}
      face(monitorWarm,a,behindA,behindB,b,-1,0,0)
      face(monitorWhite,a,b,aperture[j],aperture[i],-1,0,0)
      face(gray,aperture[i],aperture[j],glass[j],glass[i],-1,0,0)
    end
    for i=2,#glass-1 do
      for _,p in ipairs({glass[1],glass[i],glass[i+1]}) do
        list[#list+1]=makeVertex(ox+p[1]/16,g+p[2]/16,oz+p[3]/16,uv[screen][1],uv[screen][2],-1,0,0)
      end
    end
    -- Physical two-button mouse on the native blue mouse pad. The bright
    -- source cap belongs on top; the dark source outline is a shallow skirt.
    shell(2,7.35,31.45,11,7.57,38.35,B(2,24),B(2,24),trim)
    local footprint={{3.25,34.35},{4.0,33.35},{8.2,33.50},{9.65,34.05},
                     {9.65,36.55},{8.2,37.10},{4.0,37.25},{3.25,36.25}}
    local function mousePoint(p,height,factor)
      return {6.4+(p[1]-6.4)*factor,height,35.3+(p[2]-35.3)*factor}
    end
    for i,p in ipairs(footprint) do
      local q=footprint[i%#footprint+1]
      local a,b=mousePoint(p,7.57,.94),mousePoint(q,7.57,.94)
      local c,d=mousePoint(q,7.92,1),mousePoint(p,7.92,1)
      local e,f=mousePoint(q,8.52,.82),mousePoint(p,8.52,.82)
      local nx,nz=q[2]-p[2],p[1]-q[1]
      local len=math.sqrt(nx*nx+nz*nz)
      face(trim,a,b,c,d,nx/len,0,nz/len)
      face(monitorWarm,d,c,e,f,nx/len,0,nz/len)
      for _,v in ipairs({{6.40,8.52,35.3},f,e}) do
        list[#list+1]=makeVertex(ox+v[1]/16,g+v[2]/16,oz+v[3]/16,uv[monitorWhite][1],uv[monitorWhite][2],0,1,0)
      end
    end
    top(6.8,8.53,35.18,9.03,35.40,gray)
    top(6.68,8.53,33.92,6.91,36.68,monitorWarm)
    -- The sprite's cord turns toward the monitor beyond the edge of the pad.
    top(9.5,7.59,34.98,11.72,35.35,trim)
    top(11.42,7.39,27.02,11.72,35.35,trim)
  end
  local function seat(reception)
    local function S(x,y) return color(stool,x,y) end
    -- Round stool cushion: crop top rows only, keeping the native center button.
    local ring={}
    for i=0,23 do
      local a=i*math.pi/12
      ring[#ring+1]={8+6.85*math.cos(a),12.0+6.85*math.sin(a)}
    end
    local function clip(poly,dim,edge,sign)
      local out={}
      for i,p in ipairs(poly) do
        local q=poly[i%#poly+1]
        local s=(p[dim]-edge)*sign;local t=(q[dim]-edge)*sign
        if s>=0 then out[#out+1]=p end
        if s*t<0 then local m=s/(s-t);out[#out+1]={p[1]+m*(q[1]-p[1]),p[2]+m*(q[2]-p[2])} end
      end
      return out
    end
    for _,x in ipairs({3.5,10.8}) do for _,z in ipairs({8.3,15.8}) do
      -- Keep reception supports inside the disc and in contact with its underside.
      local sx=reception and (8+.90*(x-8)) or x
      local sz=reception and (12+.90*(z-12)) or z
      shell(sx,0,sz,sx+1.6,reception and 3.91 or 4.9,sz+1.6,S(4,14),S(4,14),S(3,15))
    end end
    for y=2,11 do for x=1,14 do
      local z=5.15+(y-2)*1.37
      local polygon=clip(clip(clip(clip(ring,1,x,1),1,x+1,-1),2,z,1),2,z+1.37,-1)
      local c=S(x,y)
      if reception then
        -- Dark olive marks the sprite's silhouette AND the button surround.
        -- The silhouette belongs to the physical rim, not the cushion top.
        local button=x>=6 and x<=9 and y>=6 and y<=8
        if not button and c~=S(5,4) and c~=S(5,3) then c=S(5,3) end
      elseif c==S(0,0) or c==S(1,1) then
        c=S(4,5)
      end
      for i=2,#polygon-1 do for _,pt in ipairs({polygon[1],polygon[i+1],polygon[i]}) do
        list[#list+1]=makeVertex(ox+pt[1]/16,g+5.7/16,oz+pt[2]/16,uv[c][1],uv[c][2],0,1,0)
      end end
    end end
    for i,a in ipairs(ring) do
      local b=ring[i%#ring+1];local theta=(i-.5)*math.pi/12
      local function band(lo,hi,c)
        face(c,{a[1],lo,a[2]},{a[1],hi,a[2]},{b[1],hi,b[2]},{b[1],lo,b[2]},math.cos(theta),0,math.sin(theta))
      end
      if reception then
        band(3.9,4.15,S(4,13))
        band(4.15,5.7,S(5,12))
      else
        band(3.9,4.4,S(5,13));band(4.4,5.7,S(5,12))
      end
      for _,pt in ipairs({{8,12},a,b}) do
        local t=uv[S(5,13)];list[#list+1]=makeVertex(ox+pt[1]/16,g+3.9/16,oz+pt[2]/16,t[1],t[2],0,-1,0)
      end
    end
  end
  for _,row in ipairs({3,6}) do
    ox,oz,g=27,row,ctx:at(27,row).hgt
    workbench()
    ox,oz=26,row+1
    seat()
  end
  for _,row in ipairs({3,5}) do
    local c=ctx:at(16,row)
    if c and c.claimOwner=="type:MuseumAnnex" then
      ox,oz,g=c.x,c.y,c.hgt
      seat(true)
    end
  end
end
return T
