-- Exact-admitted condominium plants. Existing NativePot proportions/body;
-- the original746 MIDDLE leaf silhouette needs foreground-only geometry.
-- No new plant anatomy or general source classifier is introduced.
local M={}
local function positions(ctx)
 local found={}
 for y=7,7 do for x=0,9 do local c=ctx:at(x,y);if c and(c.mid==649 or c.mid==650)then found[#found+1]={x,y}end end end
 return found
end
function M.admit(ctx)return (ctx.env.mapId=='FR_CELADON_CITY_CONDOMINIUMS_ROOF_ROOM'or ctx.env.mapId=='FR_VIRIDIAN_CITY_SCHOOL') end
function M.emit(ctx)
 if not M.admit(ctx)then return false end
 -- This runs in finishImpl, after prop buffers have already been flushed.
 -- Use final mesher lists as HouseNativePlants does, not deferred buffers.
 local e=ctx.env;local C=e.C;local opaque=e.opaque;local keyed=e.keyed
 local function sub(r,a,b,c,d)return{r[1]+(r[3]-r[1])*a,r[2]+(r[4]-r[2])*b,r[1]+(r[3]-r[1])*c,r[2]+(r[4]-r[2])*d}end
 for _,cell in ipairs(positions(ctx))do
  local x,y=cell[1],cell[2]
  local c=ctx:at(x,y)
  ctx:hquad(ctx.env.opaque,x,y,x+1,y+1,(c.hgt or .75)+.001,e.underRect(670))
  local g=c.hgt or 0;local cx,cz=c.x+.5,c.y+.5;local r=e.underRect(c.mid);local lr=e.overRect(x==0 and 641 or 642)
  local w=C.PLANT_CARD_W or .7;local ph=C.PLANT_POT_H or .55;local hw=w*.5
  -- Keep original leaf and stem pixels above the pot; no art is reclassified as foliage.
  local function cards(xa,xb,ya,yb)
   local a,b=-hw+w*xa/16,-hw+w*xb/16;local bot,top=g+ph*(16-yb)/16,g+ph*(16-ya)/16
   local sr=sub(r,xa/16,ya/16,xb/16,yb/16)
   e.wallQuad(keyed,cx+a,cz,cx+b,cz,bot,top,sr,{0,1,0})
   e.wallQuad(keyed,cx,cz+a,cx,cz+b,bot,top,sr,{0,1,0})
  end
  -- Exclude every native floor pigment, including gaps between leaf pixels.
  local bg={};for _,mid in ipairs{670}do for _,rgb in ipairs(e.atlas.texels(mid,'under')or{})do if rgb>=0 then bg[rgb]=true end end end
  local bottom=e.atlas.texels(c.mid,'under')
  for py=0,3 do local xa=0;while xa<16 do
   local rgb=bottom and bottom[py*16+xa+1]
   if not rgb or rgb<0 or bg[rgb]then xa=xa+1
   else local xb=xa+1;while xb<16 and bottom[py*16+xb+1]and bottom[py*16+xb+1]>=0 and not bg[bottom[py*16+xb+1]]do xb=xb+1 end;cards(xa,xb,py,py+1);xa=xb end
  end end
  for py=4,6 do for px=6,9 do local rgb=bottom[py*16+px+1];if rgb and rgb>=0 and not bg[rgb]then cards(px,px+1,py,py+1)end end end -- native stem pigment only
  -- cards(6,10,6,10) -- stem only; rim and soil are separate pot surfaces.
  local ly=g+ph*.7;local lo=C.PLANT_LEAF_OFFSET or .015625
  local leafTop=g+(C.PLANT_TOP_H or 1.35)
  -- Native transparent leaf pixels only: no surrounding wallpaper/floor.
  local tex=e.atlas.texels(x==0 and 641 or 642,'over')
  for py=0,15 do local xa=0
   while xa<16 do
    if not tex or not tex[py*16+xa+1]or tex[py*16+xa+1]<0 or bg[tex[py*16+xa+1]]then xa=xa+1
    else local xb=xa+1;while xb<16 and tex[py*16+xb+1]and tex[py*16+xb+1]>=0 and not bg[tex[py*16+xb+1]]do xb=xb+1 end
     local left,right=-hw+w*xa/16,-hw+w*xb/16
     local bot,top=ly+(leafTop-ly)*(15-py)/16,ly+(leafTop-ly)*(16-py)/16
     local sr=sub(lr,xa/16,py/16,xb/16,(py+1)/16)
     e.wallQuad(e.over,cx+left,cz+lo,cx+right,cz+lo,bot,top,sr,{0,1,0})
     e.wallQuad(e.over,cx+lo,cz+left,cx+lo,cz+right,bot,top,sr,{0,1,0});xa=xb
    end
   end
  end
  -- Body sampling stays inside native x6..10, rows10..13; no floor/shadow texels.
  -- Native rim white(4,7), outline(3,7), soil brown(7,9) own distinct cap regions.
  -- Hidden rear and circular depth are explicit reconstruction hypotheses.
  local y0,y1=g,g+ph*6/16;local radius=w*5/16;local rb=radius*.8
  local function uv(x,y)return r[1]+(r[3]-r[1])*x/16,r[2]+(r[4]-r[2])*y/16 end
  local function v(x,y,z,px,py,nx,ny,nz)local u,vv=uv(px,py);return{x,y,z,u,vv,nx,ny,nz}end
  local function tri(a,b,d)
   local f=ctx:newVfn();for _,q in ipairs({a,b,d})do opaque[#opaque+1]=f(q[1],q[2],q[3],q[4],q[5],q[6],q[7],q[8])end
  end
  for i=0,15 do
   local a,b=i*math.pi/8,(i+1)*math.pi/8;local ax,az=math.cos(a),math.sin(a);local bx,bz=math.cos(b),math.sin(b)
   local nx,nz=math.cos((a+b)/2),math.sin((a+b)/2)
   local a0=v(cx+rb*ax,y0,cz+rb*az,8+2*ax,13.5,nx,0,nz);local a1=v(cx+radius*ax,y1,cz+radius*az,8+2*ax,10,nx,0,nz)
   local b0=v(cx+rb*bx,y0,cz+rb*bz,8+2*bx,13.5,nx,0,nz);local b1=v(cx+radius*bx,y1,cz+radius*bz,8+2*bx,10,nx,0,nz)
   tri(a0,a1,b1);tri(a0,b1,b0)
   tri(v(cx,y0,cz,8.5,12.5,0,-1,0),v(cx+rb*ax,y0,cz+rb*az,8.5,12.5,0,-1,0),v(cx+rb*bx,y0,cz+rb*bz,8.5,12.5,0,-1,0))
   -- The original ellipse projects rim, soil and upright stem together.
   -- Reconstruct the same flat cap as owned material regions, never sample
   -- that entire ellipse radially (which folds leaves and outside floor onto it).
   local function capPoint(scale,x,z,px,py)return v(cx+radius*scale*x,y1,cz+radius*scale*z,px,py,0,1,0)end
   tri(v(cx,y1,cz,7.5,9.5,0,1,0),capPoint(.65,bx,bz,7.5,9.5),capPoint(.65,ax,az,7.5,9.5))
   for _,band in ipairs{{.65,.92,4.5,7.5},{.92,1,3.5,7.5}}do
    local a0=capPoint(band[1],ax,az,band[3],band[4]);local b0=capPoint(band[1],bx,bz,band[3],band[4])
    local a1=capPoint(band[2],ax,az,band[3],band[4]);local b1=capPoint(band[2],bx,bz,band[3],band[4])
    tri(a0,b1,a1);tri(a0,b0,b1)
   end
  end
 end
 ctx.stats.schoolNativePlants=#positions(ctx)
 return true
end
return M
