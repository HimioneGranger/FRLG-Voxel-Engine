-- HOUSE1/HOUSE5 north-wall plants, lifted from exact native194/202/306 artwork.
-- Called only after InteriorWallProfile's complete room/cell/art admission.
-- Keep foliage as one original-silhouette card, not invented volume/crossed leaves.
-- Pot geometry/material regions reuse the established NativePot proportions.
local M={}
local RUNS={{12,7,9},{13,6,10},{14,2,14},{15,2,14},{16,2,14},{17,2,14},
 {18,1,15},{19,0,16},{20,0,16},{21,2,14},{22,2,14},{23,1,15},
 {24,1,15},{25,1,15},{26,4,12},{27,5,11},{28,6,10},{29,6,10},
 {30,6,10},{31,6,10},{32,6,10},{33,6,10}}
function M.emit(ctx,columns)
 local e=ctx.env
 -- Caller owns full art admission; reject unexpected source columns as well.
 if type(columns)~='table' then return false end
 local first
 if #columns==3 and columns[1]==0 and columns[2]==1 and columns[3]==2 then first=0
 elseif #columns==2 and columns[1]==8 and columns[2]==9 then first=8
 elseif #columns==1 and columns[1]==0 then first=0
 else return false end
 for i,x in ipairs(columns)do
  if x~=first+i-1 then return false end
  for y,mid in ipairs(#columns==1 and {290,298,306}or{194,202,306})do local c=ctx:at(x,y-1);if not c or c.mid~=mid then return false end end
 end
 local L=e.opaque;local newV=ctx:newVfn()
 for _,x in ipairs(columns)do
  local g=ctx:at(x,2).hgt or .75;local cx,cz=x+.5,1.75
  local w=.7;local ph=.55;local radius=w*5/16;local rb=radius*.8
  local y0,y1=g,g+ph*6/16
  local function uv(px,py,sourceRow)
   local cy=sourceRow or math.floor(py/16);local c=ctx:at(x,cy);local r=e.underRect(c.mid)
   return r[1]+(r[3]-r[1])*px/16,r[2]+(r[4]-r[2])*(py-cy*16)/16
  end
  local function vertex(ax,ay,az,px,py,n,sourceRow)
   local u,v=uv(px,py,sourceRow);return newV(ax,ay,az,u,v,n[1],n[2],n[3])
  end
  local function tri(a,b,c)L[#L+1]=a;L[#L+1]=b;L[#L+1]=c end
  -- Fixed native front silhouette; exact foreground-only row runs exclude
  -- wallpaper, skirting and floor. Reverse winding supplies its unseen back.
  for _,run in ipairs(RUNS)do
   local py,l,r=run[1],run[2],run[3]
   local xa,xb=cx+(l-8)*w/16,cx+(r-8)*w/16
   local top,bot=y1+(34-py)*w/16,y1+(33-py)*w/16
   for _,f in ipairs{1,-1}do
    local n={0,0,f};local sr=math.floor(py/16)
    local a=vertex(xa,bot,cz,l,py+1,n,sr);local b=vertex(xb,bot,cz,r,py+1,n,sr)
    local c=vertex(xb,top,cz,r,py,n,sr);local d=vertex(xa,top,cz,l,py,n,sr)
    if f==1 then tri(a,b,c);tri(a,c,d)else tri(a,c,b);tri(a,d,c)end
   end
  end
  -- NativePot's narrowed body has source95 y10..13.5, equal to this
  -- assembly's global source y34..37.5. No projected floor/shadow survives.
  for i=0,15 do
   local a,b=i*math.pi/8,(i+1)*math.pi/8;local ax,az=math.cos(a),math.sin(a);local bx,bz=math.cos(b),math.sin(b)
   local n={math.cos((a+b)/2),0,math.sin((a+b)/2)}
   local a0=vertex(cx+rb*ax,y0,cz+rb*az,8+2*ax,37.5,n)
   local a1=vertex(cx+radius*ax,y1,cz+radius*az,8+2*ax,34,n)
   local b0=vertex(cx+rb*bx,y0,cz+rb*bz,8+2*bx,37.5,n)
   local b1=vertex(cx+radius*bx,y1,cz+radius*bz,8+2*bx,34,n)
   tri(a0,a1,b1);tri(a0,b1,b0)
   local down={0,-1,0};tri(vertex(cx,y0,cz,8.5,36.5,down),vertex(cx+rb*ax,y0,cz+rb*az,8.5,36.5,down),vertex(cx+rb*bx,y0,cz+rb*bz,8.5,36.5,down))
   local function cap(scale,dx,dz,px,py)return vertex(cx+radius*scale*dx,y1,cz+radius*scale*dz,px,py,{0,1,0})end
   tri(cap(0,0,0,7.5,33.5),cap(.65,bx,bz,7.5,33.5),cap(.65,ax,az,7.5,33.5))
   for _,band in ipairs{{.65,.92,4.5,31.5},{.92,1,3.5,31.5}}do
    local aa,bb=cap(band[1],ax,az,band[3],band[4]),cap(band[1],bx,bz,band[3],band[4])
    local cc,dd=cap(band[2],ax,az,band[3],band[4]),cap(band[2],bx,bz,band[3],band[4])
    tri(aa,dd,cc);tri(aa,bb,dd)
   end
  end
 end
 ctx.stats.profileNorthPlants=#columns
 return true
end
return M
