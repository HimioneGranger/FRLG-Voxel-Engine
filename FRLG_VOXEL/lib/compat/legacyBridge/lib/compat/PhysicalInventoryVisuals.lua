-- Metre-scale physical storage. Shared meshes; no resource creation per eye.
local M={}
local function part(c)return {vertices={},indices={},material={color=c,surface={.7,.08}}}end
local function tri(p,a,b,c)
 local u,v={b[1]-a[1],b[2]-a[2],b[3]-a[3]},{c[1]-a[1],c[2]-a[2],c[3]-a[3]}
 local n={u[2]*v[3]-u[3]*v[2],u[3]*v[1]-u[1]*v[3],u[1]*v[2]-u[2]*v[1]}
 local l=math.sqrt(n[1]^2+n[2]^2+n[3]^2);if l<1e-10 then return end
 for _,vtx in ipairs({a,b,c})do
  p.vertices[#p.vertices+1]={vtx[1],vtx[2],vtx[3],vtx[4]or 0,vtx[5]or 0,1,n[1]/l,n[2]/l,n[3]/l}
  p.indices[#p.indices+1]=#p.vertices
 end
end
local function quad(p,a,b,c,d)tri(p,a,b,c);tri(p,a,c,d)end
local function box(p,x,y,z,w,h,d)
 local a={x-w/2,y-h/2,z+d/2};local b={x+w/2,y-h/2,z+d/2}
 local c={x+w/2,y+h/2,z+d/2};local e={x-w/2,y+h/2,z+d/2}
 local f={x-w/2,y-h/2,z-d/2};local g={x+w/2,y-h/2,z-d/2}
 local k={x+w/2,y+h/2,z-d/2};local l={x-w/2,y+h/2,z-d/2}
 quad(p,a,b,c,e);quad(p,g,f,l,k);quad(p,f,a,e,l);quad(p,b,g,k,c);quad(p,e,c,k,l);quad(p,f,g,b,a)
end
local function lathe(p,rings,n)
 for j=1,#rings-1 do for i=0,n-1 do
  local function v(k,r)return {math.cos(k/n*math.pi*2)*r[2],r[1],math.sin(k/n*math.pi*2)*r[2]}end
  quad(p,v(i,rings[j]),v(i,rings[j+1]),v(i+1,rings[j+1]),v(i+1,rings[j]))
 end end
end
-- TM Case dimensions in metres. The split drum pivots about its rear seam.
M.slotPitch=.058
M.lidAngle=-math.rad(109)
M.seam=.010
M.hingeZ=-.063
function M.caseSlot(index,selected,kind)
 local x=(index-2)*M.slotPitch
 local y=kind=='usb' and .008 or .0035
 return x,y+(selected and .005 or 0),.001,selected and -.16 or 0
end
local function buildCase(add,open)
 local gold=add({1,.79,.105,1})
 local honey=add({.89,.46,.025,1})
 local light=add({1,.93,.38,1})
 local ink=add({.075,.105,.17,1})
 local blue=add({.15,.44,.84,1})
 local sky=add({.42,.82,1,1})
 local steel=add({.73,.82,.91,1})
 local pearl=add({.99,1,1,1})
 local lining=add({.21,.29,.39,1})
 local y0=M.seam
 local openAngle=open and M.lidAngle or 0
 local cs,sn=math.cos(openAngle),math.sin(openAngle)
 local function lid(p)
  local y,z=p[2]-y0,p[3]-M.hingeZ
  p[2],p[3]=y0+cs*y-sn*z,M.hingeZ+sn*y+cs*z
  return p
 end
 local function lidBox(part,x,y,z,w,h,d)
  local tmp={vertices={},indices={}}
  box(tmp,x,y,z,w,h,d)
  for _,v in ipairs(tmp.vertices) do lid(v) end
  for i=1,#tmp.vertices,3 do tri(part,tmp.vertices[i],tmp.vertices[i+1],tmp.vertices[i+2]) end
 end
 -- Bevel the ends of each half shell and carry the raised gold bands
 -- over the curved top and underside. Front faces progress toward +Z.
 local function drum(upper)
  local half=upper and 1 or -1
  local rings={{-.102,.88,honey},{-.099,.96,light},{-.095,1,gold},
   {-.084,1,honey},{-.082,1.045,light},{-.077,1.045,gold},{-.075,1,honey},
   {.075,1,gold},{.077,1.045,light},{.082,1.045,gold},{.084,1,honey},
   {.095,1,gold},{.099,.96,light},{.102,.88,honey}}
  local function rim(x,r,a)
   local p={x,y0+half*(.0013+.038*r*math.sin(a)),.063*r*math.cos(a)}
   return upper and lid(p) or p
  end
  local function face(part,a,b,c,d)
   if upper then quad(part,a,b,c,d) else quad(part,d,c,b,a) end
  end
  for i=1,16 do
   local a,b=(i-1)*math.pi/16,i*math.pi/16
   for j=2,#rings do
    local u,v=rings[j-1],rings[j]
    local color=v[3]
    if not upper and color==gold and i>=4 and i<=13 then color=honey end
    face(color,rim(u[1],u[2],a),rim(v[1],v[2],a),rim(v[1],v[2],b),rim(u[1],u[2],b))
   end
   -- The blue end windows and silver disc centers split with the shell.
   for _,side in ipairs({-1,1}) do
    local x=.102*side
    local function endPt(r,t)
     local p={x,y0+half*(.0013+.030*r*math.sin(t)),.030*r*math.cos(t)}
     return upper and lid(p) or p
    end
    local lastA,lastB=rim(x,.88,a),rim(x,.88,b)
    for _,band in ipairs({{1.03,gold},{.95,ink},{.69,blue},{.59,sky},{.28,i<=5 and pearl or steel},{.19,lining},{0,ink}}) do
     local va,vb=endPt(band[1],a),endPt(band[1],b)
     if half==side then quad(band[2],lastA,va,vb,lastB) else quad(band[2],lastB,vb,va,lastA) end
     lastA,lastB=va,vb
    end
   end
  end
 end
 drum(false);drum(true)
 if not open then box(ink,0,y0,0,.203,.003,.124) end
 -- Seal the seam. Recess the three dark wells below the retaining frame.
 box(ink,0,-.005,0,.196,.005,.108)
 for _,side in ipairs({-1,1}) do
  box(gold,side*.094,.004,0,.014,.011,.11)
  box(gold,0,.005,side*.055,.187,.009,.013)
  box(ink,0,.005,side*.047,.175,.010,.007)
  box(honey,side*.063,.011,-.063,.043,.012,.011)
  box(steel,side*.063,.012,-.064,.029,.012,.012)
 end
 for i=-1,2 do box(lining,(i-.5)*M.slotPitch,.004,0,.005,.012,.09) end
 for i=-1,1 do
  local x=i*M.slotPitch
  for _,s in ipairs({-1,1}) do
   box(lining,x,.003,s*.040,.054,.010,.007)
   box(ink,x,.003,s*.039,.023,.011,.0075)
  end
  box(ink,x,.010,.05,.034,.002,.009)
  box(ink,x,-.0005,0,.048,.004,.071)
 end
 -- Latch and thumb release
 box(ink,0,.006,.063,.031,.020,.006)
 box(steel,0,.006,.067,.025,.015,.004)
 box(pearl,0,.010,.069,.019,.003,.002)
 -- Inside of lid. Raised blue bezel with a recessed move readout.
 lidBox(gold,0,.013,0,.202,.003,.111)
 lidBox(gold,0,.012,0,.19,.003,.124)
 lidBox(ink,0,.010,0,.179,.004,.098)
 lidBox(blue,0,.007,0,.171,.003,.091)
 lidBox(ink,0,.004,0,.157,.004,.081)
 -- Top badge. A two-tone disc set into the shell with a deep blue rim.
 local function badge(x,z,r,y,c)
  local function at(i,h)
   local a=i*math.pi/16
   return lid({x+r*math.cos(a),h,z+r*math.sin(a)})
  end
  local center=lid({x,y,z})
  for i=0,31 do
   local a,b=at(i,y),at(i+1,y)
   tri(type(c[1])=='table' and c[i<16 and 1 or 2] or c,center,b,a)
   quad(blue,at(i,y-(r==.032 and .011 or .0035)),a,b,at(i+1,y-(r==.032 and .011 or .0035)))
  end
 end
 badge(0,0,.032,.051,ink)
 badge(0,0,.030,.052,blue)
 badge(0,0,.025,.053,{steel,pearl})
 lidBox(ink,0,.0538,0,.052,.0018,.004)
 badge(0,0,.010,.055,ink)
 badge(0,0,.007,.056,sky)
 badge(0,0,.004,.057,pearl)
 for _,side in ipairs({-1,1}) do
  for j=0,2 do lidBox(light,side*(.046+j*.008),.048,0,.004,.006,.027) end
 end
end
function M.build(kind,open)
 local parts={};local function add(c)local p=part(c);parts[#parts+1]=p;return p end
 if kind=='tm_case' then buildCase(add,open)
 elseif kind=='berry_pouch' then
  local fabric=add({.65,.29,.12,1})
  lathe(fabric,{{-.065,0},{-.063,.038},{-.05,.057},{0,.066},{.038,.047},{.046,.038}},24)
  local seam=add({.24,.11,.05,1});lathe(seam,{{.041,.037},{.049,.043},{.054,.037},{.054,.030},{.043,.030}},24)
  local cord=add({.90,.70,.32,1});box(cord,0,.038,.050,.036,.006,.008)
 elseif kind=='sd' then
  local card=add({.06,.08,.12,1});box(card,0,0,0,.048,.004,.063)
  local sticker=add({.16,.56,.82,1});box(sticker,0,.0028,.006,.038,.001,.035)
  local pins=add({.91,.68,.20,1});for i=-3,3 do box(pins,i*.005,.0027,-.024,.003,.001,.012)end
 elseif kind=='usb' then
  local drive=add({.14,.34,.59,1});box(drive,0,0,.010,.033,.013,.052)
  local plug=add({.68,.72,.74,1});box(plug,0,0,-.026,.026,.009,.020)
  local holes=add({.035,.045,.05,1});for _,x in ipairs({-.007,.007})do box(holes,x,.005,-.027,.005,.001,.007)end
 elseif kind=='ports' then
  local panel=add({.16,.20,.23,1});box(panel,0,0,0,.010,.013,.114)
  local rim=add({.40,.62,.73,1});box(rim,-.006,0,-.035,.002,.008,.052);box(rim,-.006,0,.035,.002,.010,.030)
  local slot=add({.008,.012,.016,1});box(slot,-.0072,0,-.035,.001,.004,.049);box(slot,-.0072,0,.035,.001,.006,.027)
 elseif kind=='mist' then
  local p=add({.76,.88,1,.28});p.material.surface=nil
  lathe(p,{{-.5,0},{-.35,.35},{0,.5},{.35,.35},{.5,0}},8)
 end
 return {parts=parts,grip={left={0,-.018,-.055},right={0,-.018,-.055}}}
end
return M
