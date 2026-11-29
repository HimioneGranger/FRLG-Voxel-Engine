-- Exact first cabin only; native foreground silhouette retained, hidden depth not invented.
local M={}
function M.front(ctx,L,x,z,g)
 local e=ctx.env
 local function face(ax,bx,lo,hi,mid,a,b,c,d)
  local r=e.subRect(e.underRect(mid),a/16,b/16,c/16,d/16)
  ctx:vquad(L,ax,z,bx,z,lo,hi,r[1],r[3],r[2],r[4],0,0,1)
 end
 if x==2 then
  ctx:paper(L,x,z,x+1,z,g,g+1.5,g+ctx.WH,0,0,0,1)
  face(x,x+1,g,g+1,641,0,0,16,16)
  face(x,x+1,g+1,g+1.5,959,0,8,16,16)
 else
  ctx:paper(L,x,z,x+1,z,g,g,g+ctx.WH,0,0,0,1)
  if x==3 then z=z+.002;face(x+.125,x+.875,g+.7,g+1.45,826,2,2,14,14)end
 end
end
function M.plant(ctx)
 local L,e=ctx.env.opaque,ctx.env;local g=ctx:at(5,2).hgt
 ctx:hquad(L,5,2,6,3,g,e.underRect(798))
 ctx.profilePlanes.side(ctx,ctx:at(5,2),5,2,g,"right")
 local runs={{4, 7, 9, 1}, {5, 6, 10, 1}, {6, 2, 14, 1}, {7, 2, 14, 1}, {8, 2, 14, 1}, {9, 2, 14, 1}, {10, 1, 15, 1}, {11, 0, 16, 1}, {12, 0, 16, 1}, {13, 2, 14, 1}, {14, 2, 14, 1}, {15, 1, 15, 1}, {16, 1, 15, 0}, {17, 1, 15, 0}, {18, 4, 12, 0}, {19, 5, 11, 0}, {20, 4, 12, 0}, {21, 3, 13, 0}, {22, 3, 13, 0}, {23, 3, 13, 0}, {24, 3, 13, 0}, {25, 3, 13, 0}, {26, 3, 13, 0}, {27, 3, 13, 0}, {28, 3, 13, 0}, {29, 3, 13, 0}, {30, 4, 12, 0}}
 for _,q in ipairs(runs)do
  local y,l,r=q[1],q[2],q[3];local mid=y<16 and 811 or 819;local py=y%16
  local rect=q[4]==1 and e.overRect(mid)or e.underRect(mid)
  local target=q[4]==1 and e.over or L
  local uv=e.subRect(rect,l/16,py/16,r/16,(py+1)/16)
  local lo,hi=g+(30-y-1)/16,g+(30-y)/16
  ctx:vquad(target,5+l/16,1.8,5+r/16,1.8,lo,hi,uv[1],uv[3],uv[2],uv[4],0,0,1)
  ctx:vquad(target,5+r/16,1.8,5+l/16,1.8,lo,hi,uv[3],uv[1],uv[2],uv[4],0,0,-1)
 end
end
function M.upperFront(ctx,L,x,z,g)
 local e=ctx.env;ctx:paper(L,x,z,x+1,z,g,g,g+ctx.WH,0,0,0,1)
 if x==1 or x==4 then
  local r=e.subRect(e.underRect(827),2/16,2/16,14/16,14/16)
  ctx:vquad(L,x+.125,z+.002,x+.875,z+.002,g+.7,g+1.45,r[1],r[3],r[2],r[4],0,0,1)
 end
end
function M.captainFront(ctx,L,x,z,g)
 local e=ctx.env;ctx:paper(L,x,z,x+1,z,g,g,g+ctx.WH,0,0,0,1)
 if x==5 or x==6 then
  local r=e.subRect(e.underRect(x==5 and 755 or 756),0,0,1,1)
  ctx:vquad(L,x,z+.002,x+1,z+.002,g+.9,g+1.9,r[1],r[3],r[2],r[4],0,0,1)
 end
end
return M
