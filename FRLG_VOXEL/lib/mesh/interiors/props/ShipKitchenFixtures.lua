-- Native S.S. Anne galley surfaces. Called only through admitted room adapters.
local V=...
local M={}
local function draw(ctx,L)
 local e=ctx.env;local nv=ctx:newVfn()
 local function uv(mid,x,y)local r=e.underRect(mid);return{r[1]+(r[3]-r[1])*(x+.5)/16,r[2]+(r[4]-r[2])*(y+.5)/16}end
 local panel=uv(703,8,8);local dark=uv(730,1,12);local silver=uv(730,3,12)
 local white=uv(724,7,1);local grey=uv(730,1,12);local food=uv(724,7,3)
 local function face(p,n,c)
  local len=math.sqrt(n[1]*n[1]+n[2]*n[2]+n[3]*n[3]);if len>0 then n={n[1]/len,n[2]/len,n[3]/len}end
  local a,b,d=p[1],p[2],p[3];local ax,ay,az=b[1]-a[1],b[2]-a[2],b[3]-a[3];local bx,by,bz=d[1]-a[1],d[2]-a[2],d[3]-a[3]
  if (ay*bz-az*by)*n[1]+(az*bx-ax*bz)*n[2]+(ax*by-ay*bx)*n[3]<0 then p={p[1],p[4],p[3],p[2]}end
  for _,i in ipairs{1,2,3,1,3,4}do local q=p[i];L[#L+1]=nv(q[1],q[2],q[3],c[1],c[2],n[1],n[2],n[3])end
 end
 local function top(x0,z0,x1,z1,y,c)face({{x0,y,z0},{x1,y,z0},{x1,y,z1},{x0,y,z1}},{0,1,0},c)end
 local function box(x0,z0,x1,z1,y0,y1,c,cap)
  top(x0,z0,x1,z1,y1,cap or c)
  face({{x0,y0,z0},{x1,y0,z0},{x1,y1,z0},{x0,y1,z0}},{0,0,-1},c)
  face({{x0,y0,z1},{x1,y0,z1},{x1,y1,z1},{x0,y1,z1}},{0,0,1},c)
  face({{x0,y0,z0},{x0,y0,z1},{x0,y1,z1},{x0,y1,z0}},{-1,0,0},c)
  face({{x1,y0,z0},{x1,y0,z1},{x1,y1,z1},{x1,y1,z0}},{1,0,0},c)
 end
 local function ring(x,z,y,r0,r1,h0,h1,c)
  for i=0,15 do local a,b=i*math.pi/8,(i+1)*math.pi/8
   local function pt(t,r,h)return{x+math.cos(t)*r,y+h,z+math.sin(t)*r}end
   local dr=r1-r0;local dh=h1-h0;local t=(a+b)/2
   face({pt(a,r0,h0),pt(b,r0,h0),pt(b,r1,h1),pt(a,r1,h1)},{-dh*math.cos(t),dr,-dh*math.sin(t)},c)
  end
 end
 local function plate(x,z,y)
  ring(x,z,y,.22,.28,.015,.065,grey)
  ring(x,z,y,.28,.235,.065,.083,white)
  ring(x,z,y,.235,.16,.083,.032,white)
  ring(x,z,y,.16,0,.032,.032,silver)
  -- The native yellow/cream portions remain on the plate, not in its rim.
  box(x-.11,z-.065,x+.045,z+.065,y+.032,y+.11,uv(724,8,3),food)
  box(x+.035,z-.10,x+.11,z+.025,y+.032,y+.095,white,food)
 end
 local function sink(x,z,y)
  local a,b,c,d=x+.13,x+1.87,z+.15,z+.85
  top(a-.07,c-.07,b+.07,c,y+.018,silver);top(a-.07,d,b+.07,d+.07,y+.018,silver)
  top(a-.07,c,a,d,y+.018,silver);top(b,c,b+.07,d,y+.018,silver)
  -- Four sloping inner returns and a lowered basin; no solid worktop below it.
  local lo=y-.20;local q=.12
  face({{a,y,c},{b,y,c},{b-q,lo,c+q},{a+q,lo,c+q}},{0,1,1},grey)
  face({{a,y,d},{b,y,d},{b-q,lo,d-q},{a+q,lo,d-q}},{0,1,-1},grey)
  face({{a,y,c},{a,y,d},{a+q,lo,d-q},{a+q,lo,c+q}},{1,1,0},grey)
  face({{b,y,c},{b,y,d},{b-q,lo,d-q},{b-q,lo,c+q}},{-1,1,0},grey)
  top(a+q,c+q,b-q,d-q,lo,panel);top(x+.95,z+.46,x+1.05,z+.56,lo+.002,dark)
  box(x+.94,z-.04,x+1.06,z+.07,y,y+.28,grey,silver)
  box(x+.94,z-.04,x+1.06,z+.32,y+.23,y+.30,grey,silver)
  box(x+.94,z+.24,x+1.06,z+.32,y+.17,y+.30,grey,silver)
  for _,dx in ipairs{.76,1.16}do box(x+dx,z-.01,x+dx+.09,z+.08,y,y+.065,grey,silver)end
 end
 local function burner(x,z,y)
  box(x-.22,z-.22,x+.22,z+.22,y,y+.028,grey,dark)
  ring(x,z,y,.17,0,.032,.032,dark)
  for _,off in ipairs{-.13,.10}do
   box(x+off,z-.21,x+off+.035,z+.21,y+.03,y+.07,grey,silver)
   box(x-.21,z+off,x+.21,z+off+.035,y+.03,y+.07,grey,silver)
  end
 end
 return {top=top,box=box,plate=plate,sink=sink,burner=burner,panel=panel,dark=dark,silver=silver}
end
function M.islands(ctx,ts)
 if (ctx.mapId or ctx.env.mapId)~='FR_SSANNE_KITCHEN'or not V.require('data/InteriorWallProfile').forEnv(ctx.env)then return false end
 local d=draw(ctx,ctx:buffer('opaque'))
 for _,p in ipairs(ts.pieces or{})do
  assert(p.kind=='island','unexpected galley ownership')
  local x,z=p.x0,p.y0;local y=p.g+p.h;local hasSink=x==3 or x==11
  -- Native apron and four corners retain their existing height/footprint.
  d.box(x,z,p.x1,p.y1,p.g,y-.24,d.dark,d.panel)
  d.box(x,z,p.x1,z+.04,y-.24,y,d.dark,d.silver)
  d.box(x,z,x+.055,p.y1,y-.24,y,d.dark,d.silver)
  d.box(p.x1-.055,z,p.x1,p.y1,y-.24,y,d.dark,d.silver)
  d.box(x,p.y1-.05,p.x1,p.y1,y-.24,y,d.dark,d.silver)
  if hasSink then
   local sz=p.y1-.98
   d.top(x+.055,z+.04,p.x1-.055,sz+.08,y,d.panel)
   d.top(x+.055,sz+.08,x+.13,p.y1-.05,y,d.panel)
   d.top(x+1.87,sz+.08,p.x1-.055,p.y1-.05,y,d.panel)
   d.top(x+.13,sz+.85,x+1.87,p.y1-.05,y,d.panel)
   d.sink(x,sz,y)
  else d.top(x+.055,z+.04,p.x1-.055,p.y1-.05,y,d.panel)end
  local rows=x==3 and{5.25,5.75,6.25,6.75}or(x==7 and{4.25,4.75,5.25,5.75,7.25,7.75}or{4.25,4.75,5.25,5.75})
  for _,zz in ipairs(rows)do d.plate(x+.5,zz,y)end
 end
 return true
end
function M.south(ctx)
 local d=draw(ctx,ctx.env.opaque);local y=ctx:at(3,11).hgt+.5
 for _,x in ipairs{3,11}do
  for _,p in ipairs{{.25,.81},{.75,.31},{1.25,.31},{1.75,.81}}do d.burner(x+p[1],11+p[2],y)end
 end
 for x=6,9 do d.plate(x+.5,11.3,y)end
end
return M
