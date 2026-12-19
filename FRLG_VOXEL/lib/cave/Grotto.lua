-- Generate a vaulted rock envelope once at scene load. No gameplay geometry.
local M={}
local floor,sin,cos,min,max=math.floor,math.sin,math.cos,math.min,math.max
local function hash(x,z,s)
 local v=sin(12.9898*x+78.233*z+19.25*s)*43758.5453
 return v-floor(v)
end
-- Profiles are keyed to the actual tileset, then to the cave within it.
-- Material, vault relief, pendants, length, radius, number of sides, shoulder.
local profiles={
 ['4bfc']={'limestone',.54,.12,1.23,.44,6,.39,665,668},
 ['4e54']={'moss',.60,.16,1.48,.50,5,.44,665,656},
 ['4df4']={'slate',.44,.08,.92,.57,5,.48,665,658},
 ['4e0c']={'sandstone',.34,.045,.65,.63,6,.60,665,737},
 ['4e24']={'ice',.48,.19,1.54,.30,4,.23,665,656},
 ['4fec']={'basalt',.48,.14,1.12,.58,6,.68,665,711},
 ['501c']={'chalk',.43,.08,.95,.49,5,.5,665,711},
 ['5034']={'masonry',0,0,0,0,0,0,647,644}
}
local function profile(id,pair)
 if pair=='building__rom_082d5034' and id:match('^FR_SEVEN_ISLAND_TANOBY_RUINS_%u+_CHAMBER$') then return profiles['5034'] end
 if not pair or not pair:match('^general__rom_082d%x%x%x%x$') then return end
 if id:find('DOTTED_HOLE',1,true) then return {'schist',.32,.04,.68,.60,4,.65,665,711} end
 if id:find('TANOBY_KEY',1,true) then return {'sandstone',.33,.04,.66,.55,6,.65,787,779} end
 if id:find('LOST_CAVE',1,true) then return {'rose',.39,.09,1.09,.42,5,.31,665,668} end
 if id:find('VICTORY_ROAD',1,true) then return {'ridge',.55,.08,.88,.61,6,.64,665,656} end
 return profiles[pair:sub(-4)]
end
local function material(atlas,p,seed)
 local style=p[1]
 local stone,accent=atlas.texels(p[8],'under'),atlas.texels(p[9],'under')
 if not stone then stone=accent end
 assert(stone,'Missing cave rock surface')
 accent=accent or stone
 local data=love.image.newImageData(64,64,'rgba8')
 local function sample(tile,x,y)
  local v=tile[(y%16)*16+x%16+1]
  if not v or v<0 then return 0,0,0 end
  return floor(v/65536)%256,floor(v/256)%256,v%256
 end
 -- Use the local rock's midtones for the unlit underside. The full
 -- face highlight would otherwise repeat as a bright line every tile.
 local R0,G0,B0=0,0,0
 for i=0,255 do
  local r,g,b=sample(stone,i%16,floor(i/16))
  R0,G0,B0=R0+r/256,G0+g/256,B0+b/256
 end
 local pi=math.pi
 for y=0,63 do for x=0,63 do
  local u,v=x*pi/32,y*pi/32
  local n=hash(x,y,seed)
  local offset=y+2*sin(u*2)+sin(u*5)+.66*sin(u*10)+1.65*sin(u*2+v*2)
  local j=offset+1.18*n
  -- Offset each seam over the whole swatch, rather than a single
  -- metatile. All frequencies close on the 64-pixel wrap.
  local swell=sin(u+v)+.55*cos(2*v-u)+.45*sin(3*u+v)
  local a=x+floor(3*sin(v*2)+3*swell+1.4*sin(u-3*v))
  local b=floor(offset+3*swell+2*sin(v-u))
  local band=.78+.10*sin(j*2*pi/16)+.06*cos(j*pi/16)+.06*(n-.5)
  if j%16<1.1 then band=band*.76 end
  local mix=.14
  if style=='masonry' then
   a,b=x,y
   local k=min(x,63-x,y,63-y)
   band=k<1 and .40 or k<2 and .88 or k<4 and .66 or .64
   mix=k<4 and .42 or .04
  elseif style=='ice' then
   local seam=(x+floor(y*.5)+floor(2*sin(v*2)))%16
   band=.80+.12*sin(u*3+v*2)+.08*cos(u*5-v*3)
   if seam==0 or seam==1 and j%16<6 then band=band*1.34 end
   mix=.18
  elseif style=='moss' then
   mix=.22+.17*sin(u*3+v*2)
   if (j+2*sin(u*4))%16<2 and cos(u*2)>-.18 then band=band*1.30 end
  elseif style=='basalt' then
   band=band*.85
   if (j+floor(2*sin(4*u)))%32<1.4 and sin(2*u+v)>.12 then band=band*1.62 end
  elseif style=='sandstone' or style=='rose' then
   local course=y+floor(1.7*sin(u)+1.4*sin(u*2+v*2)+.7*n)
   band=.83+.12*sin(course*pi/4)+.055*sin(course*pi/8)
   if course%16==1 then band=band*.77 end
  elseif style=='slate' or style=='ridge' or style=='schist' then
   local ledge=y+floor(2*sin(u*2)+x*.25)
   if ledge%8==0 then band=band*.76 end
   if ledge%16==1 then band=band*1.16 end
  elseif style=='chalk' then
   band=band*.84
  end
  local r,g,b1=sample(stone,a,b)
  local R,G,B=sample(accent,a,b)
  local blend=style=='masonry' and .94 or (style=='ice' and .49 or .32)
  if style~='masonry' then
   local vein=.94+.074*sin(u+2*v)+.066*cos(3*u-v)+.055*sin(2*u+v)+.046*cos(u+v)
   band=band*vein*(style=='basalt' and .95 or .88)
  end
  local function channel(s,t,avg)return min(1,(avg+((1-mix)*s+mix*t-avg)*blend)*band/255)end
  data:setPixel(x,y,channel(r,R,R0),channel(g,G,G0),channel(b1,B,B0),1)
 end end
 return data
end
function M.make(input,geom)
 local id=input.mapId or ''
 local p=profile(id,input.pair)
 if input.kind~='cave' or input.isBorder or not p or id:sub(1,3)~='FR_' or id:find('SUMMIT$') then return end
 local W,H=input.width,input.height
 local minY,maxY=geom.bounds.minY,geom.bounds.maxY
 local seed=W*11+H*19
 for i=1,#id do seed=(seed*17+id:byte(i))%2047 end
 local style=p[1]
 local data=material(input.atlas,p,seed)
 local verts={}
 local function tri(a,b,c,mode)
  local ux,uy,uz=b[1]-a[1],b[2]-a[2],b[3]-a[3]
  local vx,vy,vz=c[1]-a[1],c[2]-a[2],c[3]-a[3]
  local nx,ny,nz=uy*vz-uz*vy,uz*vx-ux*vz,ux*vy-uy*vx
  local len=math.sqrt(nx*nx+ny*ny+nz*nz)
  if len<1e-6 then return end
  nx,ny,nz=nx/len,ny/len,nz/len
  local function put(p)
   local x,y,z=p[1],p[2],p[3]
   local u,v=x+.39*y+.14*z,z+.52*y-.18*x
   if mode==1 then u,v=z,-y elseif mode==2 then u,v=x,-y elseif mode==3 then u,v=x+.55*z,-y end
   if style=='masonry' then
    if not mode then u,v=x*math.max(1,floor(W/3+.5))/W,z*math.max(1,floor(H/3+.5))/H
    else u,v=(mode==1 and z or x)*.25,(maxY-y)*.25 end
   else
    if not mode then u,v=x+.16*z+.22*y,z-.16*x+.31*y end
    if mode==3 then u=x+.55*z+.35*y end
    u,v=u/5.75,v/5.75
   end
   verts[#verts+1]={x,y,z,u,v,nx,ny,nz}
  end
  put(a);put(b);put(c)
 end
 local function quad(a,b,c,d,mode)tri(a,b,c,mode);tri(a,c,d,mode)end
 -- Clear the raised route and both tracked eyes in follow mode, even
 -- below the longest pendant. Query only on scene construction.
 local top=minY
 for z=0,H-1 do for x=0,W-1 do
  local cell=input.cellAt(x,z)
  if cell and cell.walkable then top=max(top,geom.heightAt(x+.5,z+.5) or minY) end
 end end
 local safe=top+5.65
 local base=max(maxY+3.95,safe+(style=='masonry' and .8 or 1.64))
 local function vault(x,z)
  local wave=sin(x*.49+seed)+.7*cos(z*.66-seed)+.46*sin(z*.73+x*.48)
  if style=='slate' or style=='ridge' then wave=.42*wave+.91*sin(x*1.18+z*.34) end
  if style=='basalt' or style=='schist' then wave=floor(wave*1.5+.5)/1.5 end
  if style=='sandstone' then wave=.35*wave+cos(z*.35) end
  local border=min(x,z,W-x,H-z)
  return max(safe+.35,base+p[2]*(wave+.72*hash(x,z,seed))-max(0,1.4-border*.51))
 end
 local function roof(x,z)return {x,vault(x,z),z}end
 if style=='masonry' then
  -- Recessed squared brick bays. The perimeter and beam soffits share the
  -- same spring line. Coordinates are shared even at the last partial bay.
  local nx,nz=max(1,floor(W/3+.5)),max(1,floor(H/3+.5))
  for row=0,nz-1 do for col=0,nx-1 do
   local function ring(inset,h)
    local x,X=col*W/nx+inset,(col+1)*W/nx-inset
    local z,Z=row*H/nz+inset,(row+1)*H/nz-inset
    return {{x,h,z},{X,h,z},{X,h,Z},{x,h,Z}}
   end
   local a=ring(0,base-.53)
   local b=ring(.19,base-.53)
   local c=ring(.34,base-.24)
   for k=1,4 do
    local next=k%4+1
    quad(a[k],a[next],b[next],b[k])
    quad(b[k],b[next],c[next],c[k])
   end
   quad(c[1],c[2],c[3],c[4])
  end end
 else
 for z=0,H-1,2 do for x=0,W-1,2 do
  local a,b,c,d=roof(x,z),roof(min(W,x+2),z),roof(min(W,x+2),min(H,z+2)),roof(x,min(H,z+2))
  local mx,mz=(a[1]+c[1])/2,(a[3]+c[3])/2
  local center={mx,(a[2]+b[2]+c[2]+d[2])*.25-.44*p[2]*hash(x,z,seed+1),mz}
  tri(a,b,center);tri(b,c,center);tri(c,d,center);tri(d,a,center)
  local pick=hash(x,z,seed+2)
  if pick>1-p[3] and min(x,z,W-x-2,H-z-2)>=1 then
   local ice=style=='ice'
   local broad=style=='basalt' or style=='slate' or style=='ridge' or style=='schist'
   local arms=broad and 1 or 3
   local high=max(a[2],b[2],c[2],d[2])+.12
   for j=1,arms do
    local f=hash(x+j,z,seed+3)
    local cx,cz=mx+(j-(arms+1)/2)*.44,mz+(f-.5)*.42
    local main=j==(arms+1)/2
    local rad=main and p[5] or .55*p[5]
    local low=max(safe,center[2]-p[4]*(.62+.62*f)*(main and 1 or .58))
    local endp={cx-.11*f,low,cz+.025}
    local last
    for i=0,p[6] do
     local angle=(i%p[6])*math.pi*2/p[6]+f
     local dx,dz=rad*cos(angle),rad*sin(angle)
     local head={cx+dx,high,cz+dz}
     local tip={cx+(ice and .37 or .78)*dx,low+(high-low)*p[7],cz+(ice and .37 or .78)*dz}
     if last then
      if ice then tri(last[1],head,endp,3)
      else quad(last[1],head,tip,last[2],3);tri(last[2],tip,endp,3)end
     end
     last={head,tip}
    end
   end
  end
 end end
 end

 -- Behind the lower landing, the compiled ramp has a thin open underside.
 -- Recess the ice lining below the lowest terrain. No surface queries or warps.
 if id=='FR_FOUR_ISLAND_ICEFALL_CAVE_ENTRANCE' and style=='ice' and W==30 and H==36
    and input.cellAt(10,22).mid==725 and input.cellAt(11,22).mid==726 then
  local y=minY-.125
  quad({0,y,0},{0,y,H},{W,y,H},{W,y,0})
 end
 local function solid(x,z)
  if x<0 or x>=W or z<0 or z>=H then return false end
  local c=input.cellAt(x,z)
  return c and c.mid~=0 and c.mid~=1023
 end
 local count=0
 local function wall(x,z,X,Z)
  local dx,dz=X-x,Z-z
  local mode=dx==0 and 1 or 2
  local function band(a,b)
   local v=style=='masonry' and 0 or hash(a,b,seed+4)
   
   local function pt(h,w)
    local tx,tz=0,0
    if a==0 then tx=1 elseif a==W then tx=-1 end
    if b==0 then tz=1 elseif b==H then tz=-1 end
    return {a+tx*w,h,b+tz*w}
   end
   if style=='masonry' then
    return {pt(minY-2,0),pt(maxY+.05,0),pt(maxY+.22,.18),pt(maxY+.35,.18),pt(maxY+.44,0),
     pt(base-.94,0),pt(base-.68,.28),pt(base-.50,.28),pt(base+.10,0)}
   end
   return {pt(minY-2,0),pt(maxY+.13+.36*v,.08),pt(maxY+.65+.36*v,.34),
    pt(maxY+.86+.36*v,.19),pt(maxY+1.55+.42*v,.34),pt(base+1.8,0)}
  end
  local p,q=band(x,z),band(X,Z)
  for k=1,#p-1 do quad(p[k],q[k],q[k+1],p[k+1],mode)end
  count=count+1
 end
 for z=0,H-1 do for x=0,W-1 do
  if solid(x,z) then
   if not solid(x,z-1)then wall(x,z,x+1,z)end
   if not solid(x,z+1)then wall(x+1,z+1,x,z+1)end
   if not solid(x-1,z)then wall(x,z+1,x,z)end
   if not solid(x+1,z)then wall(x+1,z,x+1,z+1)end
  end
 end end
 return verts,data,count,style,safe
end
return M
