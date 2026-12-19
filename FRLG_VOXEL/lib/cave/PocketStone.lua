-- Shared loose-stone profile. Native swatch coordinates are per family.
local M={}
local cos,sin,pi=math.cos,math.sin,math.pi
local function noise(x) local v=sin(x*71.837)*8764.424;return v-math.floor(v) end
function M.emit(push,rect,cx,cz,base,rx,rz,h,seed,small)
 local n=small and 7 or 10
 local tilt=(noise(seed+93)-.5)*.24
 local a0=noise(seed)*6
 local profile=small and {{0,.89,.89},{.61,.92,.45},{.93,.49,.24}} or
   {{0,.86,.88},{.26,1,.71},{.72,.82,.4},{.94,.44,.23}}
 local u0,v0,du,dv=rect[1],rect[2],rect[3]-rect[1],rect[4]-rect[2]
 local function vertex(p,u,v) return {p[1],p[2],p[3],u0+du*u,v0+dv*v,p[4],p[5],p[6]} end
 local function triangle(a,b,c)push(a);push(b);push(c)end
 local top=vertex({cx+rx*tilt,base+h,cz-.11*rz,0,1,0},.64,.23)
 local last
 for j,band in ipairs(profile)do
  local row={}
  for i=0,n-1 do
   local a=a0+2*pi*(i+.16*(noise(seed+i+1)-.5))/n
   local x,z=cos(a),sin(a)
   local r=band[2]*(.86+.14*noise(seed+i+32))
   local f=band[1]
   local y=f==0 and 0 or f+(.5-noise(seed+i+44))*.065+x*tilt*.31
   local ny=j==1 and .05 or f*f*1.9
   local l=math.sqrt(1+ny*ny)
   row[i]={cx+rx*(r*x+f*tilt),base+h*y,cz+rz*(r*z-.11*f),x/l,ny/l,z/l}
  end
  for i=0,n-1 do
   local k=(i+1)%n
   local function project(p,v)
    local x,z=(p[1]-cx)/rx,(p[3]-cz)/rz
    return vertex(p,.55+.225*x+.07*z,.07+.72*v+.048*z)
   end
   if last then
    local a,b=project(last[i],profile[j-1][3]),project(last[k],profile[j-1][3])
    local c,d=project(row[i],band[3]),project(row[k],band[3])
    triangle(b,a,c);triangle(b,c,d)
   end
   if j==#profile then triangle(project(row[k],band[3]),project(row[i],band[3]),top) end
  end
  last=row
 end
end
return M
