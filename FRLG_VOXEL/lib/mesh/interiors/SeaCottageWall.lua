local M={}
-- Native source rows0..8 are ceiling projection, not an extra wall course.
-- The connector overwrites the middle wall and belongs to the appliance.
-- Reconstruct only hidden wallpaper from witnessed gray/blue source bands.
function M.paper(ctx,list,ax,az,bx,bz,g,y0,y1,s0,nx,ny,nz,column)
 local dx,dz=bx-ax,bz-az;local len=math.sqrt(dx*dx+dz*dz)
 if len<1e-9 or y1<=y0 then return end
 local decorated=column==0 or column==13 or column==14
 local bands=decorated and {{8,16,0,8,16},{16,32,1,0,16}}
  or {{8,12,644,8,12},{12,28,644,12.5,12.5},{28,32,674,12,16}}
 local endS=s0+len;local k=math.floor(s0+1e-9)
 while k<endS-1e-9 do
  local sa,sb=math.max(s0,k),math.min(endS,k+1)
  local xa,za=ax+dx*(sa-s0)/len,az+dz*(sa-s0)/len
  local xb,zb=ax+dx*(sb-s0)/len,az+dz*(sb-s0)/len
  for _,b in ipairs(bands)do
   local top,bottom=g+ctx.WH*(32-b[1])/24,g+ctx.WH*(32-b[2])/24
   local lo,hi=math.max(y0,bottom),math.min(y1,top)
   if hi>lo+1e-9 then
    local mid=decorated and ctx:at(column,b[3]).mid or b[3]
    local r=ctx.env.underRect(mid)
    local t=b[4]+(top-hi)/(top-bottom)*(b[5]-b[4])
    local v=b[4]+(top-lo)/(top-bottom)*(b[5]-b[4])
    local u,U=sa-k,sb-k
    if not decorated then u,U=8.5/16,8.5/16 end
    local uv=ctx.env.subRect(r,u,t/16,U,v/16)
    ctx:vquad(list,xa,za,xb,zb,lo,hi,uv[1],uv[3],uv[2],uv[4],nx,ny,nz)
   end
  end
  k=k+1
 end
end
function M.bind(ctx)
 ctx.paper=function(self,...)return M.paper(self,...)end
end
return M
