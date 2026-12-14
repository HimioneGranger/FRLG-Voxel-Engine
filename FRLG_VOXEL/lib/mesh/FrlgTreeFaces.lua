-- Fast reconstruction of the audited 2 and 4 pixel compiler outputs. One
-- record per quad, in original winding order. Resolve *this* sheet's UVs.
-- Never cache an atlas slot from a different tileset or bypass model admission.
local V=...
local M={}
local function resolve(atlas,layer,mid,pixel)
  local a,b,c,d
  if layer==0 then a,b,c,d=atlas.underRect(mid)
  else a,b,c,d=atlas.overRect(mid) end
  if type(a)=='table' then a,b,c,d=unpack(a) end
  assert(d,'missing tree source rectangle')
  return a+(pixel%16+.5)/16*(c-a),b+(math.floor(pixel/16)+.5)/16*(d-b)
end

local recipes={
  ['general tree']={'General',32,37},
  ['berry forest tree']={'Berry',48,55}
}
local function read(atlas,spec,size,scale)
  local data=V.require('mesh/Frlg'..spec[1]..'TreeFaces')[size]
  local faces=love.data.decompress('string','zlib',love.data.decode('string','base64',data))
  assert(#faces>0 and #faces%25==0)
  local under,over={},{}
  for p=1,#faces,25 do
    local a,b,i,layer,nx,ny,nz=faces:byte(p,p+6)
    local u,v=resolve(atlas,layer,b*256+a,i)
    local rows=layer==0 and under or over
    for j=p+7,p+22,3 do
      local x,y,z=faces:byte(j,j+2)
      rows[#rows+1]={(x-64)*scale,(y-64)*scale,(z-64)*scale,u,v,nx-1,ny-1,nz-1,0,0,0,0,1}
    end
  end
  return {under=under,over=over,tris=#faces/25*2,radius=spec[2]*scale/2,height=spec[3]*scale}
end
function M.load(input,model,size,scale)
  local spec=recipes[model.name]
  if spec and (size==2 or size==4) then
    local ok,stamp=pcall(read,input.atlas,spec,size,scale)
    if ok then return stamp end
    print('[FRLG_VOXEL] '..model.name..' compiling directly '..tostring(stamp))
  end
end
return M
