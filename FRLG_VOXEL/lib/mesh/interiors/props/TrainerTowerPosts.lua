local M={}
function M.classify(ctx)
 if ctx.pair~='building__rom_082d5094' or not ctx.mapId:match('^FR_TRAINER_TOWER_[1-8]F$') then return end
 local posts={}
 for _,x in ipairs{3,9,15} do for _,start in ipairs{10,14} do
  local gate=x==9 and start==10
  local expected={gate and 898 or 906,gate and 905 or 904,904,896}
  for n,mid in ipairs(expected) do
   if ctx:at(x,start+n-2).mid~=mid then return end
  end
  for y=start,start+2 do posts[#posts+1]={x,y} end
 end end
 for _,p in ipairs(posts)do
  local x,y=p[1],p[2]
  ctx:unwall(x,y,y,{as='claim',groundMid=750,h=.75,allowInWall=true})
  ctx:set(ctx:at(x,y),'suppressDecal',true)
  if y==10 or y==14 then
   local c=ctx:at(x,y-1)
   ctx:set(c,'groundMid',c.mid==898 and 758 or 750)
   ctx:set(c,'suppressDecal',true)
  end
 end
 return posts
end
function M.emit(ctx,posts)
 local vertex=ctx:newVfn()
 local function material(py)
  local cell=ctx:at(3,math.floor(py/16))
  local i=py%16*16+8
  local over=ctx.env.atlas.texels(cell.mid,'over')
  local layered=over and over[i] and over[i]>=0
  local rect=(layered and ctx.env.overRect or ctx.env.underRect)(cell.mid)
  return {ctx:buffer(layered and 'over' or 'opaque'),rect[1]+7.5/16*(rect[3]-rect[1]),rect[2]+(py%16+.5)/16*(rect[4]-rect[2])}
 end
 -- The white ellipse occupies source rows 189–197. Its projected depth
 -- belongs on the cap. Rows 198–207 supply collar, stripe, body and foot.
 local rings={{0,.36},{.05,.40},{.16,.40},{.29,.33},{.34,.39},{.41,.39},{.49,.39},{.54,.36},{.56,.32}}
 local pigments={}
 for i,py in ipairs{207,206,204,202,200,198,197,190,190}do pigments[i]=material(py)end
 for _,p in ipairs(posts)do
  local function point(r,h,t)return {p[1]+.5+r*math.cos(t),.75+h,p[2]+.52+r*math.sin(t)}end
  local function tri(m,a,b,c,nx,ny,nz)
   for _,q in ipairs{a,b,c} do local buf=m[1];buf[#buf+1]=vertex(q[1],q[2],q[3],m[2],m[3],nx,ny,nz)end
  end
  for j=0,11 do
   local t,T=j*math.pi/6,(j+1)*math.pi/6
   for i=1,#rings-1 do
    local l,u=rings[i],rings[i+1]
    local a,b,c,d=point(l[2],l[1],t),point(u[2],u[1],t),point(u[2],u[1],T),point(l[2],l[1],T)
    local nx,nz=math.cos((t+T)/2),math.sin((t+T)/2)
    tri(pigments[i],a,b,c,nx,0,nz);tri(pigments[i],a,c,d,nx,0,nz)
   end
   tri(pigments[9],point(0,.56,t),point(.32,.56,T),point(.32,.56,t),0,1,0)
  end
 end
end
return M
