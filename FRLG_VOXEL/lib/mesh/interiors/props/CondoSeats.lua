-- Exact furniture-profile admission owns the native source cells and palette.
local M={}
function M.emit(ctx,ts,p)
 local L=ctx:buffer('opaque');local g=.75;local newV=ctx:newVfn()
 local function face(rect,fn,n)
  local x0,y0,x1,y1=rect[1],rect[2],rect[3],rect[4]
  local y=y0
  while y<y1 do
   local Y=math.min(y1,math.floor(y)+1);local x=x0
   while x<x1 do
    local X=math.min(x1,math.floor(x)+1);local cx,cy=math.floor(x/16),math.floor(y/16);local mid=ctx:at(cx,cy).mid
    local px,py=math.floor(x)%16,math.floor(y)%16;local tex=ctx.env.atlas.texels(mid,'over');local over=tex and tex[py*16+px+1]and tex[py*16+px+1]>=0
    local r=over and ctx.env.overRect(mid)or ctx.env.underRect(mid);local target=ctx:buffer(over and'over'or'opaque')
    local u=r[1]+(r[3]-r[1])*(px+.5)/16;local v=r[2]+(r[4]-r[2])*(py+.5)/16;local pts,vs={},{}
    for i,q in ipairs{{x,y},{X,y},{X,Y},{x,Y}}do local a,b,c=fn((q[1]-x0)/(x1-x0),(q[2]-y0)/(y1-y0));pts[i]={a,b,c};vs[i]=newV(a,b,c,u,v,n[1],n[2],n[3])end
    local a,b,c=pts[1],pts[2],pts[3];local ax,ay,az=b[1]-a[1],b[2]-a[2],b[3]-a[3];local bx,by,bz=c[1]-a[1],c[2]-a[2],c[3]-a[3]
    if(ay*bz-az*by)*n[1]+(az*bx-ax*bz)*n[2]+(ax*by-ay*bx)*n[3]<0 then vs={vs[1],vs[4],vs[3],vs[2]}end
    for _,i in ipairs{1,2,3,1,3,4}do target[#target+1]=vs[i]end;x=X
   end;y=Y
  end
 end
 local function box(x,z,X,Z,y,Y,pix)
  local q={pix[1],pix[2],pix[1]+.1,pix[2]+.1}
  face(q,function(u,v)return x+(X-x)*u,Y,z+(Z-z)*v end,{0,1,0})
  face(q,function(u,v)return x+(X-x)*u,Y-(Y-y)*v,Z end,{0,0,1})
  face(q,function(u,v)return X-(X-x)*u,Y-(Y-y)*v,z end,{0,0,-1})
  face(q,function(u,v)return x,Y-(Y-y)*v,z+(Z-z)*u end,{-1,0,0})
  face(q,function(u,v)return X,Y-(Y-y)*v,Z-(Z-z)*u end,{1,0,0})
 end
 local function sofa(sx,sy,w,rear)
  local z=rear or sy+1;local x,X,Z=sx+.0625,sx+w-.0625,z+.8;local sh,bh=g+.3,g+.7;local px,py=sx*16,sy*16
  box(x,z,X,z+.14,g,bh,{px+2.5,py+11.5})
  face({px+1,py+7,px+w*16-1,py+10},function(u,v)return x+(X-x)*u,bh,z+.14*v end,{0,1,0})
  face({px+1,py+10,px+w*16-1,py+20},function(u,v)return x+(X-x)*u,bh-(bh-sh)*v,z+.141 end,{0,0,1})
  box(x,z+.14,X,Z,g+.15,sh,{px+3.5,py+28.5})
  face({px+5,py+20,px+w*16-5,py+27},function(u,v)return x+.16+(X-x-.32)*u,sh+.001,z+.14+(Z-z-.14)*v end,{0,1,0})
  face({px+1,py+27,px+w*16-1,py+31},function(u,v)return x+(X-x)*u,sh-.15*v,Z+.001 end,{0,0,1})
  for _,xx in ipairs{x,X-.16}do box(xx,z+.14,xx+.16,Z,sh,sh+.12,{px+2.5,py+22.5})end
  for _,xx in ipairs{x+.08,X-.16}do for _,zz in ipairs{z+.1,Z-.15}do box(xx,zz,xx+.08,zz+.08,g,g+.15,{px+2.5,py+30.5})end end
 end
 if ctx.mapId=='FR_CELADON_CITY_CONDOMINIUMS_2F'then
  -- Source anchors stay fixed: projected wall overlap is not a floor gap.
  sofa(1,6,4,6)
  local x,z,X,Z=6.875,9.0625,7.75,11.9375;local sh,bh=g+.3,g+.7
  box(X-.14,z,X,Z,g,bh,{109.5,151.5});box(x,z,X-.14,Z,g+.15,sh,{97.5,156.5})
  face({97,147,108,189},function(u,v)return x+(X-x-.14)*u,sh+.001,z+(Z-z)*v end,{0,1,0})
  face({108,145,111,191},function(u,v)return X-.141,sh+(bh-sh)*u,z+(Z-z)*v end,{-1,0,0})
  for _,zz in ipairs{z,Z-.16}do box(x,zz,X-.14,zz+.16,sh,sh+.12,{97.5,147.5})end
 end
 sofa(4,16,3)
 return{condoSeats=true}
end
return M
