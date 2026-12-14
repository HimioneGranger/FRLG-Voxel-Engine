-- Presentation mesh for matching native Viridian Forest trees only.
-- CPU stamps, atlas ownership, gameplay, tree placement and low mode stay intact.
local V=...
local M={}
local function unpackBytes(text)
  return love.data.decompress('string','zlib',love.data.decode('string','base64',text))
end
local function material(spec,under,over)
  local palette={['\0']='\0\0\0\0'}
  for i,addr in ipairs(spec.palette) do
    local owner=addr[1]==0 and under or over
    local r,g,b,a=owner:getPixel(addr[2],addr[3])
    assert(a==1,'native leaf donor is no longer opaque')
    palette[string.char(i)]=string.char(math.floor(r*255+.5),math.floor(g*255+.5),math.floor(b*255+.5),255)
  end
  local rgba=unpackBytes(spec.refs):gsub('.',palette)
  assert(#rgba==256*128*4,'bad forest atlas')
  local data=love.image.newImageData(256,128,'rgba8',rgba)
  local image=love.graphics.newImage(data,{mipmaps=false})
  data:release()
  image:setFilter('nearest','nearest')
  return image
end
local function upload(dst,spec,format,under,over)
  dst.texture=material(spec,under,over)
  local mesh=love.graphics.newMesh(format,spec.vertices,'triangles','static')
  dst.mesh=mesh
  local vertices=love.data.newByteData(unpackBytes(spec.verts))
  local indices=love.data.newByteData(unpackBytes(spec.indices))
  assert(vertices:getSize()==spec.vertices*36 and indices:getSize()==spec.tris*6)
  mesh:setVertices(vertices)
  mesh:setVertexMap(indices,'uint16')
  vertices:release();indices:release()
  dst.tris=spec.tris
end
function M.release(owner)
  local data=owner.forestDetail
  if not data then return end
  for _,v in ipairs({data.near,data.far}) do
    if v.mesh then owner.boundInstances[v.mesh]=nil;v.mesh:release() end
    if v.texture then v.texture:release() end
  end
  owner.forestDetail=nil
end
local function build(owner,format,under,over)
  local specs=V.require('render/FrlgForestPatches')
  local data=owner.forestDetail
  upload(data.near,specs.near,format,under,over)
  upload(data.far,specs.far,format,under,over)
  data.ready=true
end
local native
local function checked(image)
  local min,mag=image:getFilter()
  return min=='nearest' and mag=='nearest' and image:getWidth()==256 and image:getHeight()==112 and image:getMipmapCount()==1
end
function M.prepare(owner,format)
  if native==nil then
    local ok,mod=pcall(require,'src.core.game3.tileset_native')
    native=ok and mod or false
  end
  local ts=native and native._pairs and native._pairs.general__rom_082d4dc4
  if not (ts and native.forestTreeSources and ts.image and ts.overImage) then return end
  local under,over=native.forestTreeSources(ts.image,ts.overImage)
  if not under or not over then return end
  local old=owner.forestDetail
  if old and old.under==under and old.over==over then return end
  M.release(owner)
  if not (checked(ts.image) and checked(ts.overImage)) then return end
  owner.forestDetail={near={},far={},under=under,over=over}
  local ok,err=pcall(build,owner,format,under,over)
  if not ok then
    M.release(owner)
    owner.forestDetail={under=under,over=over}
    print('[FRLG_VOXEL] forest detail fallback '..tostring(err))
  end
end
function M.live(owner,record)
  local data=owner.forestDetail
  if not (data and data.ready) then return end
  local under,over=native.forestTreeSources(record.liveTex,record.liveOverTex)
  if under==data.under and over==data.over then return data end
end
return M
