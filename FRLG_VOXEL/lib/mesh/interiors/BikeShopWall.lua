local M={}
-- Bike Shop's native wall occupies rows6..40: the first six rows are a
-- projected ceiling, while the bottom eight live in the floor-row metatile.
-- Source geometry is pinned by InteriorWallProfile; none of this changes cells.
function M.paper(ctx,list,ax,az,bx,bz,g,y0,y1,s0,nx,ny,nz,column)
 local dx,dz=bx-ax,bz-az;local len=math.sqrt(dx*dx+dz*dz)
 if len<1e-9 or y1<=y0 then return end
 local bands={{0,6,16},{1,0,16},{2,0,8}}
 local endS=s0+len;local k=math.floor(s0+1e-9)
 while k<endS-1e-9 do
  local sa,sb=math.max(s0,k),math.min(endS,k+1)
  local xa,za=ax+dx*(sa-s0)/len,az+dz*(sa-s0)/len
  local xb,zb=ax+dx*(sb-s0)/len,az+dz*(sb-s0)/len
  for _,b in ipairs(bands)do
   local first,last=b[1]*16+b[2],b[1]*16+b[3]
   local top,bottom=g+ctx.WH*(40-first)/34,g+ctx.WH*(40-last)/34
   local lo,hi=math.max(y0,bottom),math.min(y1,top)
   if hi>lo+1e-9 then
    local c=ctx:at(column or 9,b[1]);local r=ctx.env.underRect(c.mid)
    local t=b[2]+(top-hi)/ctx.WH*34;local v=b[2]+(top-lo)/ctx.WH*34
    local uv=ctx.env.subRect(r,sa-k,t/16,sb-k,v/16)
    ctx:vquad(list,xa,za,xb,zb,lo,hi,uv[1],uv[3],uv[2],uv[4],nx,ny,nz)
   end
  end
  k=k+1
 end
end
function M.bind(ctx)
 -- A per-context method, not a mutation of the shared renderer prototype.
 ctx.paper=function(self,...)return M.paper(self,...)end
end
return M
