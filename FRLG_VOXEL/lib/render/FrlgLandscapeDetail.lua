-- Viridian's medium geometry and per-texel detail method for other tree artwork.
-- Batches are validated once per record, including packed worker and border data.
local V=...
local M={}
local kinds={
  ['island conifer@2@0.0610']={'Conifer','0.0610',612,132,.488},
  ['safari-round@1']={'Safari','nativeBush',1010,100,.5},
  ['safari-log-tree@1']={'Safari','small',1124,130,.5},
  ['safari-broadleaf@2']={'Crown','large',3628,1302,3.5},
  ['general tree@2@0.0622']={'General','0.0622',1944,498,224/225},
  ['general tree@2@0.0373']={'General','0.0373',1944,498,224/375},
  ['berry forest tree@2@0.0625']={'Berry','0.0625',3450,888,1.5}
}
local function unpackBytes(text)
  return love.data.decompress('string','zlib',love.data.decode('string','base64',text))
end
-- The current donor is read on every build. Only reuse the expanded
-- bytes if every sampled color still matches this exact patch spec.
-- Each record retains its own texture and normal release path.
local recent=setmetatable({},{__mode='k'})
local function make(spec,ts)
  local colors={['\0']='\0\0\0\0'}
  for j,a in ipairs(spec.palette) do
    local source=a[1]==0 and ts.imageData or ts.overImageData
    local slot=assert(ts.midToSlot[a[2]],'tree tile absent')
    local x=slot%ts.cols*16+a[3]%16
    local y=math.floor(slot/ts.cols)*16+math.floor(a[3]/16)
    local r,g,b,alpha=source:getPixel(x,y)
    assert(alpha==1,'tree donor transparency')
    colors[string.char(j)]=string.char(math.floor(r*255+.5),math.floor(g*255+.5),math.floor(b*255+.5),255)
  end
  local prev=recent[spec]
  local rgba=prev and prev.rgba
  if rgba then
    for k,c in pairs(colors) do if prev.colors[k]~=c then rgba=nil;break end end
  end
  if not rgba then
    rgba=unpackBytes(spec.refs):gsub('.',colors)
    recent[spec]={colors=colors,rgba=rgba}
  end
  assert(#rgba==256*128*4)
  local image=love.image.newImageData(256,128,'rgba8',rgba)
  local tex=love.graphics.newImage(image,{mipmaps=false})
  image:release()
  tex:setFilter('nearest','nearest')
  return tex
end
local function upload(dst,spec,format,ts,variant)
  dst.texture=make(spec,ts)
  local mesh=love.graphics.newMesh(format,spec.vertices,'triangles','static')
  dst.mesh=mesh
  local vertices=love.data.newByteData(unpackBytes(spec[variant]))
  local indices=love.data.newByteData(unpackBytes(spec.indices))
  assert(vertices:getSize()==spec.vertices*36 and indices:getSize()==spec.tris*6)
  mesh:setVertices(vertices)
  mesh:setVertexMap(indices,'uint16')
  vertices:release();indices:release()
  dst.tris=spec.tris
end
local function free(owner,entry)
  for _,m in ipairs{entry.near,entry.far} do
    if m.mesh then owner.boundInstances[m.mesh]=nil;m.mesh:release() end
    if m.texture then m.texture:release() end
  end
end
function M.release(owner)
  for _,entry in pairs(owner.landscape or {})do free(owner,entry) end
  owner.landscape=nil
end
function M.drop(owner,record)
  for entry in pairs(record.batches) do
    entry.users=entry.users-1
    if entry.users==0 and entry.retired then
      owner.landscape[entry]=nil
      free(owner,entry)
    end
  end
end
local function create(dst,format,ts,kind)
  local specs=V.require('render/Frlg'..kind[1]..'TreePatches')
  upload(dst.near,specs.near,format,ts,kind[2])
  if specs.far then upload(dst.far,specs.far,format,ts,kind[2]) end
  dst.ready=true
end
local function checked(image)
  local min,mag=image:getFilter()
  return min=='nearest' and mag=='nearest' and image:getMipmapCount()==1
end
local function prepare(owner,format,input,buckets)
  local native=require('src.core.game3.tileset_native')
  local ts=native._pairs[input.pair]
  if not (ts and ts.image and ts.overImage and ts.imageData and ts.overImageData
      and checked(ts.image) and checked(ts.overImage)) then return end
  local entries=owner.landscape or {}
  owner.landscape=entries
  local family,batches=nil,{}
  for _,b in ipairs(buckets) do
    local key=b.mediumKey
    local kind=kinds[key]
    if not kind or b.near.tris~=kind[3] or b.far.tris~=kind[4]
      or math.abs(b.near.radius-kind[5])>1e-5 or math.abs(b.far.radius-kind[5])>1e-5 then return end
    local name=kind[1]
    if name=='Conifer' then name='General' elseif name=='Crown' then name='Safari' end
    if family and family~=name then return end
    family=name
    if kind[2]=='nativeBush' then
      -- Borrow the indexed template and live atlas. Their lifetime stays with
      -- the template cache and tileset. No extra mesh or per-eye rebuild.
      if not b.near.layers.under or b.near.layers.over then return end
      b.nearGroup.medium={mesh=b.near.layers.under,texture=ts.image,tris=b.near.tris}
      b.stable=true
      b.nearGroup.stable=true
    else
      local id=input.pair..':'..key
      local entry=entries[id]
      if not entry or entry.source~=ts then
        -- An outgoing scene can still hold the previous atlas during a transition.
        if entry then
          if entry.users==0 then free(owner,entry)
          else entry.retired=true;entries[entry]=entry end
        end
        entry={near={},far={},source=ts,users=0}
        entries[id]=entry
        create(entry,format,ts,kind)
      end
      if not entry.ready then return end
      b.nearGroup.medium,b.farGroup.medium=entry.near,entry.far.mesh and entry.far or entry.near
      batches[entry]=true
      b.farGroup.islandFar=kind[1]=='Conifer'
      b.stable=not entry.far.mesh
      b.nearGroup.stable=b.stable
    end
  end
  for entry in pairs(batches)do entry.users=entry.users+1 end
  return {batches=batches,source=ts,family=family,tex=ts.image,over=ts.overImage,underData=ts.imageData,overData=ts.overImageData}
end
function M.prepare(...)
  local ok,res=pcall(prepare,...)
  if ok then return res end
  print('[FRLG_VOXEL] tree detail fallback '..tostring(res))
end
function M.live(t,rec)
  return t.source.image==t.tex and t.source.overImage==t.over and rec.liveTex==t.tex and rec.liveOverTex==t.over and t.source.imageData==t.underData and t.source.overImageData==t.overData
end
function M.matches(key) return kinds[key]~=nil end
return M
