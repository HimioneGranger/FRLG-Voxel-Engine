-- Draft common native indoor pot. Independent reconstruction from FireRed artwork.
-- Leaves and stem remain the existing cards; only the evidenced pot body gains depth.
-- Art witnesses: source upper87 OVER and lower95 MIDDLE; exact texel gates below
-- admit matching artwork across floor/pair variants, never numeric IDs alone.
local T={id="NativePot",version="native-pot draft 2026-10-31",walkable=true,maxWalkH=1.35,
 walls=false,heightAt=false,supersedes={},budget=50000,sourceMids=nil,stretchedAllowed=0,windingExempt=0}
local function center(ctx)return ctx.env.require("mesh/interiors/props/CenterNativePlant")end
local POT={{2,5395051},{3,7062891},{4,7062891},{5,5395051},{6,7062891},{7,5395051},{8,7062891},{9,7062891},{10,5395051},{11,7062891},{12,5395051},{13,7062891},{14,7062891},{15,5395051},{18,5395051},{19,5395051},{20,5395051},{21,7062891},{22,7062891},{23,7062891},{24,5395051},{25,5395051},{26,7062891},{27,7062891},{28,7062891},{29,5395051},{30,5395051},{31,5395051},{37,5395051},{38,7062891},{39,5395051},{40,5395051},{41,5395051},{42,5395051},{43,7062891},{44,5395051},{54,5395051},{55,5395051},{56,11375682},{57,11375682},{58,5395051},{59,5395051},{69,5395051},{70,16777215},{71,5395051},{72,8092539},{73,8092539},{74,5395051},{75,16777215},{76,5395051},{84,5395051},{85,14608102},{86,11908517},{87,5395051},{88,14075243},{89,14075243},{90,5395051},{91,11908517},{92,14608102},{93,5395051},{100,5395051},{101,16777215},{102,5395051},{103,5395051},{104,8092539},{105,8092539},{106,5395051},{107,5395051},{108,16777215},{109,5395051},{116,5395051},{117,16777215},{118,11375682},{119,5395051},{120,14075243},{121,14075243},{122,5395051},{123,11375682},{124,16777215},{125,5395051},{132,5395051},{133,16777215},{134,11908517},{135,11375682},{136,5395051},{137,5395051},{138,11375682},{139,11908517},{140,16777215},{141,5395051},{148,5395051},{149,11908517},{150,16777215},{151,11375682},{152,11375682},{153,11375682},{154,11375682},{155,16777215},{156,11908517},{157,5395051},{164,8092539},{165,5395051},{166,11908517},{167,16777215},{168,16777215},{169,16777215},{170,16777215},{171,11908517},{172,5395051},{173,8092539},{180,8092539},{181,5395051},{182,5395051},{183,11908517},{184,11908517},{185,11908517},{186,11908517},{187,5395051},{188,5395051},{189,8092539},{196,8092539},{197,5395051},{198,11908517},{199,5395051},{200,5395051},{201,5395051},{202,5395051},{203,11908517},{204,5395051},{205,8092539},{212,8092539},{213,8092539},{214,5395051},{215,11908517},{216,11908517},{217,11908517},{218,11908517},{219,5395051},{220,8092539},{221,8092539}}
local LEAF={-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,7062891,7062891,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,8092539,10878901,10878901,8092539,-1,-1,-1,-1,-1,-1,-1,-1,7062891,7062891,7062891,8092539,10878901,10878901,10878901,10878901,8092539,7062891,7062891,8092539,-1,-1,-1,-1,8092539,10878901,10878901,8092539,10878901,10878901,10878901,10878901,8092539,10878901,10878901,8092539,-1,-1,-1,-1,8092539,7062891,7062891,7062891,7062891,10878901,10878901,7062891,7062891,7062891,7062891,8092539,-1,-1,-1,-1,5395051,10878901,10878901,10878901,8092539,7062891,7062891,8092539,10878901,10878901,10878901,5395051,-1,-1,-1,8092539,10878901,10878901,10878901,7062891,7062891,5395051,5395051,7062891,7062891,10878901,10878901,10878901,8092539,-1,8092539,10878901,10878901,10878901,7062891,7062891,7062891,5395051,5395051,7062891,7062891,7062891,10878901,10878901,10878901,8092539,5395051,5395051,7062891,7062891,7062891,5395051,5395051,10878901,10878901,5395051,5395051,7062891,7062891,7062891,5395051,5395051,-1,-1,5395051,5395051,5395051,5395051,10878901,10878901,10878901,10878901,5395051,5395051,5395051,5395051,-1,-1,-1,-1,8092539,10878901,7062891,5395051,7062891,10878901,10878901,7062891,5395051,7062891,10878901,8092539,-1,-1,-1,8092539,10878901,7062891,7062891,5395051,7062891,10878901,10878901,7062891,5395051,7062891,7062891,10878901,8092539,-1}
local function matching(ctx,c)
 if not c or c.role~="plant" or c.claimOwner or c.typeOwner or not c.plantTop then return false end
 local a=ctx.env.atlas;if not a or type(a.texels)~="function"then return false end
 local p=a.texels(c.mid,"under");local l=a.texels(c.plantTop.mid,"over")
 if not p or not l then return false end
 for _,w in ipairs(POT)do if p[w[1]]~=w[2]then return false end end
 for i=1,256 do if l[i]~=LEAF[i]then return false end end
 return true
end
function T.applies(ctx,idx)return idx.byRole.plant~=nil or center(ctx).admit(ctx)end
function T.match(ctx,idx)if center(ctx).admit(ctx)then return {ctx:at(1,2)}end;local out={};for _,c in ipairs(idx.byRole.plant or{})do if matching(ctx,c)then out[#out+1]=c end end;return out end
function T.classify(ctx,cells,ts)
 for _,c in ipairs(cells)do ctx:claim(c.x,c.y,center(ctx).admit(ctx)and 641 or nil,1.35) end
end
function T.props(ctx,ts)
 if center(ctx).admit(ctx)then for _,c in ipairs(ts.cells)do center(ctx).emit(ctx,c)end;return end
 local e=ctx.env;local C=e.C;local opaque=ctx:buffer("opaque");local keyed=ctx:buffer("keyed");local over=ctx:buffer("over")
 local function sub(r,a,b,c,d)return{r[1]+(r[3]-r[1])*a,r[2]+(r[4]-r[2])*b,r[1]+(r[3]-r[1])*c,r[2]+(r[4]-r[2])*d}end
 for _,c in ipairs(ts.cells)do
  local g=c.hgt or 0;local cx,cz=c.x+.5,c.y+.5;local r=e.underRect(c.mid);local lr=e.overRect(c.plantTop.mid)
  local w=C.PLANT_CARD_W or .7;local ph=C.PLANT_POT_H or .55;local hw=w*.5
  -- Keep original leaf and stem pixels above the pot; no art is reclassified as foliage.
  local function cards(xa,xb,ya,yb)
   local a,b=-hw+w*xa/16,-hw+w*xb/16;local bot,top=g+ph*(16-yb)/16,g+ph*(16-ya)/16
   local sr=sub(r,xa/16,ya/16,xb/16,yb/16)
   e.wallQuad(keyed,cx+a,cz,cx+b,cz,bot,top,sr,{0,1,0})
   e.wallQuad(keyed,cx,cz+a,cx,cz+b,bot,top,sr,{0,1,0})
  end
  -- Exact MIDDLE-alpha runs; UNDER has floor outside these native leaf pixels.
  cards(1,15,0,2)
  cards(4,12,2,3)
  cards(5,11,3,4)
  cards(6,10,4,10) -- stem only: native rim belongs to the pot surface below
  local ly=g+ph*.7;local lo=C.PLANT_LEAF_OFFSET or .015625
  e.wallQuad(over,cx-hw,cz+lo,cx+hw,cz+lo,ly,g+(C.PLANT_TOP_H or 1.35),lr,{0,1,0})
  e.wallQuad(over,cx+lo,cz-hw,cx+lo,cz+hw,ly,g+(C.PLANT_TOP_H or 1.35),lr,{0,1,0})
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
end
T._matching=matching
return T
