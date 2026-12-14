local V=...
local Flora=V.require("mesh/FrlgFlora")
local Models=V.require("mesh/FrlgTreeModels")
local Compiled=V.require("mesh/FrlgCompiledTree")
local M={VERSION="fr-voxel-tree 2"}

M.PROFILE_ROWS=2
M.FACING_SPREAD=0.5
M.LIGHT={-0.6,0.8}
M.RING_EDGE_SHARE=0.75
M.ART_PIXELS_PER_TILE=16
M.GREEN_MARGIN=8
M.TALL_GRASS_BEHAVIOR=0x02
M.BACKDROP_SHARE=0.1
M.TRUNK_EXTRA_PIXELS=4
M.NEAR_VOXEL=1
M.FAR_VOXEL=4
M.CHANNEL_STEP=8
M.HASH_MODULUS=2147483647

M.enabled=false
M.stampCache={}

local floor,ceil,abs,sqrt,max,min=math.floor,math.ceil,math.abs,math.sqrt,math.max,math.min

local FACES={
  {axis=3,step=1,u=1,v=2,source="projected",normal={0,0,1}},
  {axis=3,step=-1,u=1,v=2,source="projected",normal={0,0,-1}},
  {axis=1,step=1,u=3,v=2,source="wrapped",normal={1,0,0}},
  {axis=1,step=-1,u=3,v=2,source="wrapped",normal={-1,0,0}},
  {axis=2,step=-1,u=1,v=3,source="top",normal={0,1,0}},
  {axis=2,step=1,u=1,v=3,source="bottom",normal={0,-1,0}},
}

local function channels(colour) return floor(colour/65536)%256,floor(colour/256)%256,colour%256 end
local function brightness(colour) local r,g,b=channels(colour);return r+g+b end
local function isGreen(colour) local r,g,b=channels(colour);return g>r+M.GREEN_MARGIN and g>b+M.GREEN_MARGIN end

local function quantise(colour)
  local r,g,b=channels(colour)
  local step=M.CHANNEL_STEP
  return floor(r/step)*1024+floor(g/step)*32+floor(b/step)
end

local function tileColours(atlas,mid)
  local under=atlas.texels(mid,"under")
  if not under then return nil end
  local over=atlas.hasOver and atlas.hasOver(mid) and atlas.texels(mid,"over")
  local colours={}
  for i=1,256 do
    local top=over and over[i]
    colours[i]=top and top>=0 and top or under[i]
  end
  return colours
end

function M.fingerprint(atlas,mid)
  local colours=tileColours(atlas,mid)
  if not colours then return nil end
  local hash=0
  for _,colour in ipairs(colours) do hash=(hash*31+quantise(colour))%M.HASH_MODULUS end
  return hash
end

function M.models(atlas)
  local found={}
  for _,model in ipairs(Models) do
    if M.fingerprint(atlas,model.fingerprint.mid)==model.fingerprint.hash
      and (not model.matches or model.matches(atlas))
      and (not model.compilerProfile or Compiled.matches(atlas)) then found[#found+1]=model end
  end
  return found
end

function M.modelFor(models,cells)
  for _,cell in ipairs(cells) do
    for _,model in ipairs(models) do
      if model.tiles[cell.mid] then return model end
    end
  end
end

function M.backdrop(input,models)
  local cellsWith,openCells={},0
  local atlas=input.atlas
  for y=0,input.height-1 do
    for x=0,input.width-1 do
      local cell=input.cellAt(x,y)
      local open=cell and cell.walkable and cell.behavior~=M.TALL_GRASS_BEHAVIOR and cell.category~="TREE"
        and not M.modelFor(models,{cell}) and not (atlas.hasOver and atlas.hasOver(cell.mid))
      local texels=open and atlas.texels(cell.mid,"under")
      if texels then
        openCells=openCells+1
        local seen={}
        for _,colour in ipairs(texels) do
          if not seen[colour] then seen[colour]=true;cellsWith[colour]=(cellsWith[colour] or 0)+1 end
        end
      end
    end
  end
  local colours={}
  for colour,count in pairs(cellsWith) do
    if count>=openCells*M.BACKDROP_SHARE then colours[colour]=true end
  end
  for colour in pairs(Flora.KEY) do colours[colour]=true end
  return colours
end

local function setPixel(grid,index,colour,source,lx,ly,layer)
  grid.colour[index],grid.source[index],grid.lx[index],grid.ly[index],grid.layer[index]=colour,source,lx,ly,layer
end

local function rectOf(atlas,mid,layer)
  local a,b,c,d
  if layer=="over" then
    if not (atlas.hasOver and atlas.hasOver(mid)) then return nil end
    a,b,c,d=atlas.overRect(mid)
  else a,b,c,d=atlas.underRect(mid) end
  if type(a)=="table" then return a end
  return d and {a,b,c,d} or nil
end

local function modelRows(model)
  local rows={}
  for index,part in ipairs(model.rows) do
    local first=part.from or 0
    for ly=index==1 and 0 or first,part.to or 15 do
      rows[#rows+1]={mids=part.mids,ly=ly,layer=part.layer or "full",above=ly<first}
    end
  end
  return rows
end

local function tileSource(atlas,mid)
  local overR=rectOf(atlas,mid,"over")
  return {mid=mid,under=atlas.texels(mid,"under"),over=overR and atlas.texels(mid,"over"),r=rectOf(atlas,mid,"under"),
    overR=overR}
end

local function pixelOf(source,layer,index,backdrop)
  local top=source.over and source.over[index]
  if top and top>=0 then return top,"over" end
  if layer=="over" then return nil end
  local colour=source.under and source.under[index]
  if colour and not backdrop[colour] then return colour,"under" end
end

local function addTip(grid,tips)
  local threshold=grid.threshold
  for py=grid.bodyTop-1,0,-1 do
    for px=0,grid.width-1 do
      local index=py*grid.width+px+1
      local tip=tips[index]
      if tip and grid.colour[index+grid.width] and isGreen(tip.colour) and brightness(tip.colour)>=threshold then
        setPixel(grid,index,tip.colour,tip.source,tip.lx,tip.ly,tip.layer)
      end
    end
  end
end

local function litThreshold(colours)
  local darkest,brightest=math.huge,-math.huge
  for _,colour in pairs(colours) do
    if isGreen(colour) then
      darkest=min(darkest,brightness(colour))
      brightest=max(brightest,brightness(colour))
    end
  end
  return (darkest+brightest)/2
end

local function modelGrid(atlas,model,backdrop)
  local rows=modelRows(model)
  local width=#model.rows[1].mids*M.ART_PIXELS_PER_TILE
  local grid={width=width,height=#rows,colour={},source={},lx={},ly={},layer={},radius=model.radius,bodyTop=#rows,canopyLastRow=model.canopyLastRow,undersideRise=model.undersideRise,hemColumns=model.hemColumns,boughModel=model.boughModel}
  local sources,tips,colours={},{},{}
  for py,row in ipairs(rows) do
    if not row.above and grid.bodyTop==#rows then grid.bodyTop=py-1 end
    for px=0,width-1 do
      local mid=row.mids[floor(px/16)+1]
      sources[mid]=sources[mid] or tileSource(atlas,mid)
      local lx=px%16
      local colour,layer=pixelOf(sources[mid],row.layer,row.ly*16+lx+1,backdrop)
      if colour and model.classify then colour=model.classify(colour) end
      if colour then
        local index=(py-1)*width+px+1
        colours[index]=colour
        if row.above then
          tips[index]={colour=colour,source=sources[mid],lx=lx,ly=row.ly,layer=layer}
        else
          setPixel(grid,index,colour,sources[mid],lx,row.ly,layer)
        end
      end
    end
  end
  grid.threshold=litThreshold(colours)
  addTip(grid,tips)
  local lastRow=0
  for index in pairs(grid.colour) do lastRow=max(lastRow,floor((index-1)/width)+1) end
  grid.height=lastRow
  return grid
end

local function crownBottom(grid,threshold)
  for py=grid.height-1,0,-1 do
    for px=0,grid.width-1 do
      local colour=grid.colour[py*grid.width+px+1]
      if colour and isGreen(colour) and brightness(colour)>=threshold then return py end
    end
  end
end

local function trunkOutline(grid,bottom)
  local width,height=grid.width,grid.height
  local function empty(px,py)
    local colour=px>=0 and px<width and py<height and grid.colour[py*width+px+1]
    return not colour or isGreen(colour)
  end
  local total,touching,bark={},{},false
  for py=bottom+1,height-1 do
    for px=0,width-1 do
      local colour=grid.colour[py*width+px+1]
      if colour and not isGreen(colour) then
        total[colour]=(total[colour] or 0)+1
        if empty(px-1,py) or empty(px+1,py) or empty(px,py+1) then touching[colour]=(touching[colour] or 0)+1 end
      end
    end
  end
  local outline={}
  for colour,count in pairs(total) do
    if (touching[colour] or 0)/count>=M.RING_EDGE_SHARE then outline[colour]=true else bark=true end
  end
  return bark and outline or {}
end

local function splitShadow(grid)
  local bottom=crownBottom(grid,litThreshold(grid.colour))
  if not bottom or bottom==grid.height-1 then return end
  grid.crownBottom=bottom
  grid.hemStart=max(grid.bodyTop or 0,bottom-M.ART_PIXELS_PER_TILE+1)
  local width,trunk=grid.width,{}
  local outline=trunkOutline(grid,bottom)
  for py=bottom+1,grid.height-1 do
    for px=0,width-1 do
      local colour=grid.colour[py*width+px+1]
      if colour and not isGreen(colour) and not outline[colour] then
        trunk[px]=trunk[px] or {top=py,bottom=py,samples={}}
        trunk[px].bottom=py
        trunk[px].samples[#trunk[px].samples+1]=py
      end
    end
  end
  if next(trunk)==nil then return end
  local artLength=0
  local firstBark=grid.height
  for _,column in pairs(trunk) do
    artLength=max(artLength,column.bottom-column.top+1)
    firstBark=min(firstBark,column.top)
  end
  for py=bottom+1,firstBark do
    local found=false
    for px=floor(width/4),ceil(3*width/4)-1 do
      local colour=grid.colour[py*width+px+1]
      if colour then local r,g=channels(colour);if g<=r then firstBark=py;found=true;break end end
    end
    if found then break end
  end
  -- Find the baked ground-shadow band using its dominant leaf colour beside
  -- the first bark row, as the native foliage pass does. Dark hanging leaves
  -- above that band must not be discarded along with the ground shadow.
  local counts,dark,darkCount={},nil,0
  for px=0,width-1 do
    local colour=grid.colour[firstBark*width+px+1]
    if colour and isGreen(colour) then
      counts[colour]=(counts[colour] or 0)+1
      if counts[colour]>darkCount then dark,darkCount=colour,counts[colour] end
    end
  end
  local shadowStart=firstBark
  local function shadowShare(py)
    local count,total=0,0
    for px=0,width-1 do
      local colour=grid.colour[py*width+px+1]
      if colour and isGreen(colour) then total=total+1;if colour==dark then count=count+1 end end
    end
    return total>0 and count/total or 0
  end
  if dark then
    while shadowStart>bottom+1 and shadowShare(shadowStart-1)>=.5 do shadowStart=shadowStart-1 end
  end
  -- Fingerprinted families supply an art-reviewed leaf/shadow boundary. Keep
  -- every native opaque leaf inside it; dark color alone is not an alpha hole.
  if grid.canopyLastRow then shadowStart=grid.canopyLastRow+1 end
  local function leafAt(index)
    local leaf,above=grid.colour[index],grid.colour[index-width]
    return leaf and isGreen(leaf) and (grid.canopyLastRow or leaf~=dark or (above and above~=dark and isGreen(above)))
  end
  local hemBottom=bottom
  for py=bottom+1,shadowStart-1 do for px=0,width-1 do
    if leafAt(py*width+px+1) then hemBottom=max(hemBottom,py) end
  end end
  -- Preserve the installed model height. The authored canopy boundary removes
  -- the baked ground shadow; the bottom surface provides stem clearance.
  local trunkLength=artLength+M.TRUNK_EXTRA_PIXELS
  local copy={colour={},source={},lx={},ly={},layer={}}
  for key,list in pairs(copy) do for index,value in pairs(grid[key]) do list[index]=value end end
  for py=bottom+1,max(grid.height-1,bottom+trunkLength) do
    for px=0,width-1 do
      local index,column=py*width+px+1,trunk[px]
      local step=py-bottom-1
      -- Source bark rows may have leaf/shadow gaps between them. Stretch
      -- actual bark texels, never those intervening green shadow texels.
      local from=column and step<trunkLength and column.samples[min(#column.samples,floor(step*#column.samples/trunkLength)+1)]
      -- The dark leaf hem hangs below the bright crown. It is canopy art,
      -- not part of the ground shadow being separated from the trunk.
      local leaf=copy.colour[index]
      local above=copy.colour[index-width]
      local leafEdge=leaf and isGreen(leaf) and (grid.canopyLastRow or leaf~=dark or (above and above~=dark and isGreen(above)))
      if (py<shadowStart or (grid.hemColumns and py<=(grid.hemColumns[px]or -1))) and leafEdge then
        setPixel(grid,index,copy.colour[index],copy.source[index],copy.lx[index],copy.ly[index],copy.layer[index])
      elseif from then
        local fromIndex=from*width+px+1
        setPixel(grid,index,copy.colour[fromIndex],copy.source[fromIndex],copy.lx[fromIndex],copy.ly[fromIndex],
          copy.layer[fromIndex])
      else
        setPixel(grid,index,nil,nil,nil,nil,nil)
      end
    end
  end
  grid.height=bottom+1+trunkLength
  local columns,outlineColours=0,{}
  for _ in pairs(trunk) do columns=columns+1 end
  for colour in pairs(outline) do outlineColours[#outlineColours+1]=string.format("%06x",colour) end
  table.sort(outlineColours)
  grid.trunk={art=artLength,shown=trunkLength,columns=columns,outline=outlineColours,
    crownBottom=bottom,hemBottom=hemBottom,firstBark=firstBark,shadowStart=shadowStart}
end

local function dropGroundRing(grid)
  local width,height=grid.width,grid.height
  local total,touching={},{}
  local function empty(px,py)
    return px<0 or py<0 or px>=width or py>=height or not grid.colour[py*width+px+1]
  end
  for py=0,height-1 do
    for px=0,width-1 do
      local colour=grid.colour[py*width+px+1]
      if colour then
        total[colour]=(total[colour] or 0)+1
        if empty(px-1,py) or empty(px+1,py) or empty(px,py-1) or empty(px,py+1) then
          touching[colour]=(touching[colour] or 0)+1
        end
      end
    end
  end
  local ring={}
  for colour,count in pairs(total) do
    if isGreen(colour) and (touching[colour] or 0)/count>=M.RING_EDGE_SHARE then ring[colour]=true end
  end
  for index,colour in pairs(grid.colour) do
    if ring[colour] then grid.colour[index]=nil end
  end
  return ring
end

local function filledProfile(halves,rows,reach)
  local depths={}
  for vy=0,rows-1 do
    local above,below=halves[vy],halves[vy]
    for step=1,reach do
      above=max(above,halves[vy-step] or 0)
      below=max(below,halves[vy+step] or 0)
    end
    depths[vy]=halves[vy]>0 and min(above,below) or 0
  end
  return depths
end

-- Semantic bough lofts: convex leafy tops, draped rims, raised inner undersides.
-- Source image y is sampled through an inferred oblique projection, not used
-- as the physical height of a painted leaf cap.
-- Semantic bough lofts: convex leafy tops, draped rims, raised inner undersides.
-- Source image y is sampled through an inferred oblique projection, not used
-- as the physical height of a painted leaf cap.
-- Semantic bough lofts: convex leafy tops, draped rims, raised inner undersides.
-- Source image y is sampled through an inferred oblique projection, not used
-- as the physical height of a painted leaf cap.
local function volume(grid,size)
  local radius=grid.radius/size
  local dims={ceil(grid.width/size),ceil(grid.height/size),ceil(2*radius)}
  local sources={projected={},wrapped={},top={},bottom={}}
  local form=grid.boughModel
  -- Move the existing canopy assembly only; evaluate native leaf samples
  -- in its original coordinates so the leaf artwork follows the geometry.
  local canopyOffset=form.canopyOffsetY
  if canopyOffset==nil then canopyOffset=0 end
  assert(type(canopyOffset)=="number" and canopyOffset==canopyOffset and canopyOffset>=-8 and canopyOffset<=0,"invalid canopyOffsetY")
  local green,bark,leafPalette={},{},{}
  local darkest,darkValue=nil,math.huge
  for py=0,grid.height-1 do
    green[py]={};bark[py]={}
    for px=0,grid.width-1 do
      local k=py*grid.width+px+1;local colour=grid.colour[k]
      if colour then
        local list=isGreen(colour)and green[py]or bark[py]
        list[#list+1]=k
        if isGreen(colour)then leafPalette[colour]=true end
        if isGreen(colour)and brightness(colour)<darkValue then darkest,darkValue=k,brightness(colour)end
      end
    end
  end
  local cache={}
  local function sourceAt(px,py,isBark)
    px=max(0,min(grid.width-1,floor(px)));py=max(0,min(grid.height-1,floor(py)))
    local key=(isBark and grid.width*grid.height or 0)+py*grid.width+px+1
    if cache[key]then return cache[key]end
    local lists=isBark and bark or green
    for dy=0,grid.height do
      for _,sy in ipairs{py-dy,py+dy}do
        if lists[sy]and #lists[sy]>0 then
          local best,distance=nil,math.huge
          for _,k in ipairs(lists[sy])do
            local d=abs((k-1)%grid.width-px)
            if d<distance then best,distance=k,d end
          end
          cache[key]=best;return best
        end
      end
    end
  end
  -- Forest hidden underside uses one existing native leaf palette step of
  -- shade. The light/dark pattern stays on the same original mass, and the
  -- output still points to a real retained leaf pixel, never ground shadow.
  local shadedCache={}
  local function shadedNativeLeaf(pixel)
    if not form.undersideShadeStep or not pixel then return pixel end
    if shadedCache[pixel]then return shadedCache[pixel]end
    local colour=grid.colour[pixel]
    local level=brightness(colour);local targetLevel=-math.huge
    local targetColour
    for c in pairs(leafPalette)do
      local b=brightness(c)
      if b<level and b>targetLevel then targetLevel,targetColour=b,c end
    end
    if not targetColour then shadedCache[pixel]=pixel;return pixel end
    local x=(pixel-1)%grid.width;local y=floor((pixel-1)/grid.width)
    local best,distance=pixel,math.huge
    for py=0,grid.height-1 do for _,k in ipairs(green[py])do
      if grid.colour[k]==targetColour then
        local dx=(k-1)%grid.width-x;local dy=py-y;local d=dx*dx+dy*dy
        if d<distance then best,distance=k,d end
      end
    end end
    shadedCache[pixel]=best;return best
  end
  local function rimAt(points,angle)
    for i=1,#points-1 do
      local a,b=points[i],points[i+1]
      if angle>=a[1]and angle<=b[1]then
        local t=(angle-a[1])/(b[1]-a[1])
        return a[2]*(1-t)+b[2]*t,a[3]*(1-t)+b[3]*t
      end
    end
    return 1,0
  end
  local columns={}
  for vx=0,dims[1]-1 do for vz=0,dims[3]-1 do
    local xp=(vx+.5)*size-grid.width/2
    local zp=(vz+.5-radius)*size
    local spans={}
    for _,bough in ipairs(form.boughs or {})do
      local xx,zz=xp/bough.rx,zp/bough.rz
      local angle=math.atan2(xx,zz)*180/math.pi
      local reach,hang=rimAt(bough.rimShape,angle)
      local rho=sqrt(xx*xx+zz*zz)/reach
      if rho<=1 then
        local tip=min(.45,size*.75/min(bough.rx,bough.rz))
        local r=max(0,(rho-tip)/(1-tip))
        local round=sqrt(max(0,1-r*r))
        local q=bough.pointed and 1-r^.9 or round
        -- Both surfaces roll into the same outer edge. The whole curved rim
        -- droops, instead of ending a nonzero-thickness slab in a vertical wall.
        local middle=bough.rim-hang*r^3
        local upper=middle+(bough.apex-bough.rim)*q
        local lower=middle-bough.lowerDepth*round
        spans[#spans+1]={lower=lower,upper=max(lower,upper)}
      end
    end
    -- Explicit native-facing cap, shoulders, central drape and pendant ends.
    -- Each has a convex top and underside. They meet at a rolled outer edge;
    -- their overlaps provide hidden connections without a whole-tree shell.
    for _,mass in ipairs(form.masses or {})do
      local dx,dz=xp-mass.x,zp-mass.z
      -- Optional quarter-turn is an inverse local transform. Legacy masses
      -- have no turn, so General retains its exact previous calculation.
      if mass.quarter==1 then dx,dz=-dz,dx
      elseif mass.quarter==2 then dx,dz=-dx,-dz
      elseif mass.quarter==3 then dx,dz=dz,-dx end
      local xx,zz=dx/mass.rx,dz/mass.rz
      local rho=sqrt(xx*xx+zz*zz)
      if rho<=1 then
        local tip=min(.45,size*.75/min(mass.rx,mass.rz))
        local r=max(0,(rho-tip)/(1-tip))
        local round=sqrt(max(0,1-r*r))
        local front=max(0,zz)
        if mass.radialDrape then front=r
        elseif mass.drapeX then
          front=max(0,xx*mass.drapeX+zz*mass.drapeZ)
        end
        local middle=mass.h-(mass.drape or 0)*front*front*r
        spans[#spans+1]={lower=middle-mass.lower*(mass.lowerCurvePower and round^mass.lowerCurvePower or round),materialQuarter=mass.quarter,
                        upper=middle+mass.upper*(mass.pointed and 1-r^.9 or round)}
      end
    end
    columns[vz*dims[1]+vx+1]={x=xp,z=zp,spans=spans}
  end end
  for vy=0,dims[2]-1 do
    local height=grid.height-(vy+.5)*size
    local canopyHeight=height-canopyOffset
    if height>=0 then for vx=0,dims[1]-1 do for vz=0,dims[3]-1 do
      local col=columns[vz*dims[1]+vx+1]
      local inside=false
      local undersideSpan
      for _,span in ipairs(col.spans)do
        if canopyHeight>=span.lower and canopyHeight<=span.upper then
          inside=true
          if not form.undersideMassReturn then break end
          -- Lowest containing span owns this union's downward boundary.
          if not undersideSpan or span.lower<undersideSpan.lower then undersideSpan=span end
        end
      end
      local stem=col.x*col.x+col.z*col.z<=form.rootRadius*form.rootRadius and height<=form.rootTop
      local index=(vz*dims[2]+vy)*dims[1]+vx+1
      if inside then
        local sy=form.artBase-canopyHeight*form.artVertical+abs(col.z)*form.artDepth
        local front=sourceAt(grid.width/2+col.x,sy,false)
        local aspect=grid.width/(2*grid.radius)
        local sideY=form.artBase-canopyHeight*form.artVertical+abs(col.x/aspect)*form.artDepth
        local side=sourceAt(grid.width/2+col.z*aspect,sideY,false)
        sources.projected[index]=front;sources.wrapped[index]=side
        -- Continue native top artwork toward the nearest cardinal side.
        -- Forest opts in; the legacy/General top channel stays unchanged.
        local top=front
        if form.cardinalTop and abs(col.x)>abs(col.z) then top=side end
        sources.top[index]=top
        local bottom=darkest or front
        if form.undersideMassReturn and undersideSpan then
          -- Continue the original mass's native leaf coat around its existing
          -- underside. Use that mass's local envelope, never another bough's
          -- top or a globally folded hem. Hidden texture return is inferred.
          local sampleHeight=undersideSpan.lower+(undersideSpan.upper-undersideSpan.lower)*form.undersideMassReturn
          local materialX,materialZ=col.x,col.z
          local quarter=undersideSpan.materialQuarter
          if quarter==1 then materialX,materialZ=-col.z,col.x
          elseif quarter==2 then materialX,materialZ=-col.x,-col.z
          elseif quarter==3 then materialX,materialZ=col.z,-col.x end
          local sideFacing=quarter==nil and abs(col.x)>abs(col.z)
          local u=sideFacing and (grid.width/2+col.z*aspect)or(grid.width/2+materialX)
          local depth=sideFacing and abs(col.x/aspect)or abs(materialZ)
          local v=form.artBase-sampleHeight*form.artVertical+depth*form.artDepth
          bottom=shadedNativeLeaf(sourceAt(u,v,false))or bottom
        end
        sources.bottom[index]=bottom
      elseif stem then
        local sample
        if height<form.stemVisible then
          sample=sourceAt(grid.width/2+col.x,grid.height-1-height/form.stemVisible*5,true)
        else sample=darkest end
        if sample then
          sources.projected[index]=sample;sources.wrapped[index]=sample
          sources.top[index]=sample;sources.bottom[index]=sample
        end
      end
    end end end
  end
  return sources,dims,radius
end

local function connectedTree(sources,dims)
  local cells=sources.projected
  local visited,largest={},{}
  local stride=dims[1]*dims[2]
  for seed in pairs(cells) do if not visited[seed] then
    local queue={seed};visited[seed]=true;local head=1
    local function visit(n) if cells[n] and not visited[n] then visited[n]=true;queue[#queue+1]=n end end
    while head<=#queue do
      local index=queue[head];head=head+1
      local k=index-1;local x=k%dims[1];local y=floor(k/dims[1])%dims[2];local z=floor(k/stride)
      if x>0 then visit(index-1) end;if x<dims[1]-1 then visit(index+1) end
      if y>0 then visit(index-dims[1]) end;if y<dims[2]-1 then visit(index+dims[1]) end
      if z>0 then visit(index-stride) end;if z<dims[3]-1 then visit(index+stride) end
    end
    if #queue>#largest then largest=queue end
  end end
  local keep={};for _,index in ipairs(largest) do keep[index]=true end
  local removed=0
  for index in pairs(cells) do if not keep[index] then
    for _,list in pairs(sources) do list[index]=nil end;removed=removed+1
  end end
  return removed
end

local function greedyFaces(keys,dims,face,slice)
  local axis,uAxis,vAxis=face.axis,face.u,face.v
  local width,height=dims[uAxis],dims[vAxis]
  local point={}
  local function keyAt()
    if point[1]<0 or point[2]<0 or point[3]<0 or point[1]>=dims[1] or point[2]>=dims[2] or point[3]>=dims[3] then return nil end
    return keys[(point[3]*dims[2]+point[2])*dims[1]+point[1]+1]
  end
  local mask={}
  for v=0,height-1 do
    for u=0,width-1 do
      point[axis],point[uAxis],point[vAxis]=slice,u,v
      local key=keyAt()
      if key then
        point[axis]=slice+face.step
        if not keyAt() then mask[v*width+u+1]=key end
      end
    end
  end
  local rects={}
  for v=0,height-1 do
    local u=0
    while u<width do
      local key=mask[v*width+u+1]
      if key then
        local across=1
        while u+across<width and mask[v*width+u+across+1]==key do across=across+1 end
        local down,grows=1,true
        while grows and v+down<height do
          for k=0,across-1 do
            if mask[(v+down)*width+u+k+1]~=key then grows=false;break end
          end
          if grows then down=down+1 end
        end
        for dv=0,down-1 do for k=0,across-1 do mask[(v+dv)*width+u+k+1]=nil end end
        rects[#rects+1]={u=u,v=v,across=across,down=down,key=key}
        u=u+across
      else u=u+1 end
    end
  end
  return rects
end

function M.build(atlas,model,size,backdrop)
  size=size or 1
  if model.compilerProfile=="general-tree" then return Compiled.build(atlas,size) end
  local grid=modelGrid(atlas,model,backdrop or Flora.KEY)
  splitShadow(grid)
  local ring=dropGroundRing(grid)
  local sources,dims,radius=volume(grid,size)
  local detached=connectedTree(sources,dims)
  local keys,looks={},{}
  for name,list in pairs(sources) do
    keys[name],looks[name]={},{}
    for index,pixelIndex in pairs(list) do
      local colour=grid.colour[pixelIndex]
      keys[name][index]=colour
      looks[name][colour]=looks[name][colour] or pixelIndex
    end
  end
  local foot=grid.height
  local bottomPlane=0
  for index in pairs(sources.projected) do bottomPlane=max(bottomPlane,floor((index-1)/dims[1])%dims[2]+1) end
  local lists,quads={under={},over={}},0
  local function corner(face,plane,u,v)
    local point={}
    point[face.axis],point[face.u],point[face.v]=plane,u,v
    -- Partial last voxels in the far LOD must end at the same ground anchor.
    local y=point[2]>=bottomPlane and 0 or max(0,foot-point[2]*size)
    return point[1]*size-grid.width/2,y,point[3]*size-radius*size
  end
  for _,face in ipairs(FACES) do
    local n=face.normal
    for slice=0,dims[face.axis]-1 do
      local plane=face.step>0 and slice+1 or slice
      for _,rect in ipairs(greedyFaces(keys[face.source],dims,face,slice)) do
        local pixelIndex=looks[face.source][rect.key]
        local source,lx,ly,layer=grid.source[pixelIndex],grid.lx[pixelIndex],grid.ly[pixelIndex],grid.layer[pixelIndex]
        local r=layer=="over" and source.overR or source.r
        local u=r[1]+(lx+0.5)/M.ART_PIXELS_PER_TILE*(r[3]-r[1])
        local v=r[2]+(ly+0.5)/M.ART_PIXELS_PER_TILE*(r[4]-r[2])
        local u0,u1,v0,v1=rect.u,rect.u+rect.across,rect.v,rect.v+rect.down
        local corners={{corner(face,plane,u0,v0)},{corner(face,plane,u1,v0)},{corner(face,plane,u1,v1)},{corner(face,plane,u0,v1)}}
        local verts=lists[layer]
        for _,i in ipairs({1,2,3,1,3,4}) do
          local c=corners[i]
          verts[#verts+1]={c[1],c[2],c[3],u,v,n[1],n[2],n[3]}
        end
        quads=quads+1
      end
    end
  end
  local ringColours={}
  for colour in pairs(ring) do ringColours[#ringColours+1]=string.format("%06x",colour) end
  table.sort(ringColours)
  return {under=lists.under,over=lists.over,quads=quads,tris=quads*2,pixels=grid.width,ring=ringColours,height=grid.height,
    trunk=grid.trunk,detached=detached}
end

local Context={};Context.__index=Context

function M.context(input)
  local models=M.models(input.atlas)
  if #models==0 then return nil end
  return setmetatable({input=input,models=models,trees={},stamps={}},Context)
end

local function placedStamp(stamp,scale)
  local layers={}
  for _,layer in ipairs({"under","over"}) do
    local out={}
    for i,v in ipairs(stamp[layer]) do out[i]={v[1]*scale,v[2]*scale,v[3]*scale,v[4],v[5],v[6],v[7],v[8],0,0,0,0,1} end
    layers[layer]=out
  end
  return {under=layers.under,over=layers.over,tris=stamp.tris,radius=stamp.pixels*scale/2,height=stamp.height*scale}
end

function Context:stamp(model,size,scale)
  local key=("%s@%d@%.4f"):format(model.name,size,scale)
  local cached=M.stampCache[self.input.pair]
  if not cached then cached={};M.stampCache[self.input.pair]=cached end
  if not cached[key] and (model.compilerProfile=='general-tree' or model.name=='berry forest tree') then
    cached[key]=V.require('mesh/FrlgTreeFaces').load(self.input,model,size,scale)
  end
  if not cached[key] then
    self.backdrop=self.backdrop or M.backdrop(self.input,self.models)
    cached[key]=placedStamp(M.build(self.input.atlas,model,size,self.backdrop),scale)
  end
  self.stamps[key]=cached[key]
  return key
end

function Context:take(u,occ,foliage,lists)
  local model=M.modelFor(self.models,u.cells)
  if model and ((model.pair and self.input.pair~=model.pair) or (model.mapId and self.input.mapId~=model.mapId and not (model.name=='berry forest tree' and self.input.isBorder and self.input.mapId==model.mapId..'#border'))
      or (model.needsClaim and not u.islandConifer)) then return false end
  local desc=model and foliage:_unit(u)
  if not desc then return false end
  for i,list in ipairs(lists) do
    for k=#list,u.frVoxelStarts[i]+1,-1 do list[k]=nil end
  end
  if model.name=='berry forest tree' and desc.partial then
    -- The easternmost native unit is split across two records. Its
    -- occupied root is already represented by the partial in the main map.
    local i=self.input
    if i.isBorder and i.originX and i.originY and i.width+2*i.originX==58 and i.height+2*i.originY==48
       and occ.x+i.originX==58.5 and occ.z+i.originY>=2.25 and occ.z+i.originY<=48.25 then return true end
    self.berryAnchors=self.berryAnchors or {}
    local k=occ.x..':'..occ.y0..':'..occ.z
    if self.berryAnchors[k] then return true end
    self.berryAnchors[k]=true
  end
  local scale=model.scale or 2*occ.r/desc.w
  local near=(model.compilerProfile=='general-tree' or model.name=='berry forest tree' or model.name=='island conifer') and 2 or M.NEAR_VOXEL
  self.trees[#self.trees+1]={x=occ.x,y=occ.y0,z=occ.z+(model.zOffset or 0),near=self:stamp(model,near,scale),
    far=self:stamp(model,M.FAR_VOXEL,scale)}
  return true
end

-- A full isolated crown and fork occupy 48 x 64 native pixels in
-- North (19,7). In a stand the next crown covers most of the trunk.
-- Anchor each tree on the middle FORK column, never the visible tips.
local function safariCanopy(context,at,grid)
  local input=context.input
  local ring=input.isBorder and input.safariRing
  local site=({FR_SAFARI_ZONE_EAST={54,36,779437825},FR_SAFARI_ZONE_WEST={48,36,408961712},FR_SAFARI_ZONE_CENTER={52,36,670358976},FR_SAFARI_ZONE_NORTH={58,40,77743784}})[ring and ring.id or input.mapId]
  if not site or (input.isBorder and not ring) or input.pair~='general__rom_082d4b54'
     or (ring and ring.w or input.width)~=site[1] or (ring and ring.h or input.height)~=site[2] then return end
  local atlas=input.atlas
  local floor=math.floor
  -- All of UNDER and OVER including the mixed post, lawn and tall grass cells.
  local identities={[8]=1245984585,[9]=1005003993,[16]=227696760,[17]=1441167334,[219]=727368996,[221]=976565308,[671]=1663017163,[756]=768523049,[757]=1167547876,[758]=164159031,[759]=1703989228,[764]=524183675,[765]=1428289249,[766]=794456655,[767]=35026616,[768]=1391566962,[769]=937390306,[770]=1312054543,[772]=1425951251,[773]=2034342721,[774]=600199870,[775]=997219104,[776]=2038588298,[777]=1584411642,[778]=1959075879,[779]=1466029110,[780]=1439689357,[781]=2040493165,[782]=1315322688,[783]=1164833622,[784]=92569355,[785]=1544895754,[786]=13056936,[787]=2040493165,[788]=1164833622,[789]=649007423,[790]=1301690284,[791]=2042880034,[792]=255677994,[793]=943098344,[794]=1245146289,[797]=392989323,[798]=794456655,[799]=35026616,[800]=1665905115,[801]=1945478890,[802]=524183675,[803]=1705198768,[805]=2014970233,[806]=1315322688,[807]=770206973}
  local function fingerprint(mid)
    local h=0
    for _,layer in ipairs{'under','over'} do
      local t=atlas.texels(mid,layer)
      for i=1,256 do h=(h*257+(t and t[i] or -1)+1)%2147483647 end
    end
    return h
  end
  local W,H=input.width,input.height
  local seenBush,seenPondTree=false,false
  if ring then
    for _,mid in ipairs({8,9,16,17,757,758,759,765,766,767}) do
      if fingerprint(mid)~=identities[mid] then return end
    end
  else
  local seen={}
  local hash=0
  for z=0,H-1 do for x=0,W-1 do
    local c=at(x,z)
    if not c then return end
    hash=(hash*257+c.mid)%2147483647
    if identities[c.mid] and not seen[c.mid] then
      if fingerprint(c.mid)~=identities[c.mid] then return end
      seen[c.mid]=true
      if c.mid==756 then seenBush=true elseif c.mid==671 then seenPondTree=true end
    end
  end end
  if hash~=site[3] then return end
  end
  local function swatch(m,i,expected)
    local tex=atlas.texels(m,'under')
    if not tex or tex[i]~=expected then return end
    local a,b,c,d=atlas.underRect(m)
    if not a then return end
    local u=a+((i-1)%16+.5)*(c-a)/16
    local v=b+(floor((i-1)/16)+.5)*(d-b)/16
    return {u,v,u,v}
  end
  local palette={}
  for j,p in ipairs({{774,13,11923282},{774,1,9229906},{774,4,8111409},{774,33,5940529},{774,145,9208881},{774,129,5923633},{774,147,4340273},{756,23,8111442},{756,7,3836977}}) do
    palette[j]=swatch(unpack(p))
    if not palette[j] then return end
  end
  local shade={swatch(779,171,3845532),swatch(774,193,3837027)}
  if not shade[1] or not shade[2] then return end
  -- Baked greedy rectangles, seven bytes per face. No per-frame generation,
  -- no separate canopy material. Radius includes the open-side expansion.
  -- A single connected bark surface fits the native Y. Use the same
  -- vertices and swatches at either distance so the fork cannot pop.
  local barkPositions={{9.5,0.0,0.0},{5.75,0.0,3.25},{3.25,0.0,5.5},{0.0,0.0,9.0},{-3.5,0.0,6.0},{-8.75,0.0,5.0},{-6.25,0.0,0.0},{-6.5,0.0,-3.75},{-3.75,0.0,-6.75},{0.0,0.0,-6.5},{4.75,0.0,-8.25},{5.75,0.0,-3.25},{0.0,0.0,0.0},{8.5,5.0,0.0},{5.75,5.0,3.25},{3.25,5.0,5.5},{0.0,5.0,8.25},{-3.5,5.0,6.0},{-7.75,5.0,4.5},{-6.25,5.0,0.0},{-6.25,5.0,-3.75},{-3.75,5.0,-6.5},{0.0,5.0,-6.5},{4.25,5.0,-7.5},{5.75,5.0,-3.25},{5.75,10.0,-0.25},{5.0,10.0,2.25},{3.0,10.0,4.0},{0.75,10.0,5.25},{-2.0,10.0,4.75},{-4.25,10.0,3.0},{-4.5,10.0,0.25},{-4.25,10.0,-2.25},{-2.5,10.0,-4.5},{0.0,10.0,-5.0},{2.75,10.0,-4.75},{4.5,10.0,-2.75},{4.75,15.0,0.0},{3.75,15.0,2.25},{2.0,15.0,3.75},{-0.25,15.0,4.25},{-2.5,15.0,3.75},{-4.0,15.0,1.75},{-4.25,15.0,-0.5},{-3.75,15.0,-2.75},{-2.0,15.0,-4.5},{0.25,15.0,-4.75},{2.5,15.0,-3.75},{4.0,15.0,-2.25},{5.5,19.0,0.0},{4.5,19.0,2.75},{2.5,19.0,4.5},{-0.25,19.0,5.5},{-3.0,19.0,5.0},{-5.0,19.0,2.75},{-5.5,19.0,0.0},{-5.0,19.0,-2.75},{-3.0,19.0,-5.0},{-0.25,19.0,-5.5},{2.5,19.0,-4.5},{4.5,19.0,-2.75},{-0.25,21.0,0.0},{-2.0,23.0,2.0},{-4.75,23.0,3.25},{-7.25,23.0,2.0},{-8.5,23.0,-0.75},{-7.5,23.0,-3.5},{-4.75,23.0,-4.5},{-2.0,23.0,-3.5},{-0.75,23.0,-0.75},{2.0,23.0,-2.0},{4.75,23.0,-3.0},{7.75,23.0,-2.0},{8.5,23.0,0.75},{7.5,23.0,3.25},{4.75,23.0,4.75},{2.25,23.0,3.25},{1.0,23.0,0.75},{-5.5,27.0,1.25},{-8.0,27.0,2.5},{-10.5,27.0,1.25},{-11.5,27.0,-1.25},{-10.75,27.0,-4.0},{-8.0,27.0,-5.0},{-5.25,27.0,-4.0},{-4.25,27.0,-1.25},{5.25,27.0,-1.0},{7.75,27.0,-2.0},{10.5,27.0,-1.0},{11.5,27.0,1.5},{10.25,27.0,4.0},{7.75,27.0,5.25},{5.5,27.0,4.0},{4.25,27.0,1.5},{-8.0,28.0,-1.25},{-5.75,31.0,3.75},{-7.75,31.0,4.75},{-9.75,31.0,3.75},{-9.75,31.0,1.5},{-7.75,31.0,0.25},{-5.75,31.0,1.5},{-4.5,41.0,11.25},{-6.0,41.0,12.25},{-7.5,41.0,11.25},{-7.5,41.0,9.75},{-6.0,41.0,8.75},{-4.5,41.0,9.75},{-6.0,41.0,10.5},{-13.5,31.0,-6.0},{-11.0,31.0,-7.25},{-8.5,31.0,-6.0},{-8.75,31.0,-3.25},{-11.0,31.0,-1.75},{-13.25,31.0,-3.25},{-15.0,36.0,-8.25},{-13.0,36.0,-9.25},{-11.0,36.0,-8.25},{-11.25,36.0,-6.0},{-13.0,36.0,-4.75},{-14.75,36.0,-6.0},{-15.75,41.0,-9.0},{-14.0,41.0,-9.75},{-12.25,41.0,-9.0},{-12.5,41.0,-7.0},{-14.0,41.0,-6.0},{-15.5,41.0,-7.0},{-14.0,41.0,-8.0},{7.75,28.0,1.5},{13.0,31.0,5.25},{10.75,31.0,6.75},{8.5,31.0,5.25},{8.25,31.0,2.5},{10.75,31.0,1.5},{13.25,31.0,2.5},{13.75,36.0,7.5},{12.0,36.0,8.75},{10.25,36.0,7.5},{10.0,36.0,5.25},{12.0,36.0,4.25},{14.0,36.0,5.25},{14.5,41.0,9.0},{13.0,41.0,10.0},{11.5,41.0,9.0},{11.25,41.0,7.0},{13.0,41.0,6.25},{14.75,41.0,7.0},{13.0,41.0,8.0},{5.0,31.0,-3.0},{7.0,31.0,-4.25},{9.0,31.0,-3.0},{9.0,31.0,-0.75},{7.0,31.0,0.25},{5.0,31.0,-0.75},{6.5,41.0,-11.75},{8.0,41.0,-12.75},{9.5,41.0,-11.75},{9.5,41.0,-10.0},{8.0,41.0,-9.25},{6.5,41.0,-10.0},{8.0,41.0,-11.0}}
  local barkFaces={{13,1,2,6,0.0,-1.0,0.0},{13,2,3,6,0.0,-1.0,0.0},{13,3,4,6,0.0,-1.0,0.0},{13,4,5,6,0.0,-1.0,0.0},{13,5,6,6,0.0,-1.0,0.0},{13,6,7,6,0.0,-1.0,0.0},{13,7,8,6,-0.0,-1.0,0.0},{13,8,9,6,0.0,-1.0,0.0},{13,9,10,6,0.0,-1.0,-0.0},{13,10,11,6,0.0,-1.0,0.0},{13,11,12,6,0.0,-1.0,0.0},{13,12,1,6,0.0,-1.0,0.0},{1,14,15,6,0.7546,0.1509,0.6385},{1,15,2,6,0.6549,0.0,0.7557},{2,15,16,6,0.669,-0.0,0.7433},{2,16,3,6,0.669,0.0,0.7433},{3,16,17,5,0.6459,-0.0,0.7634},{3,17,4,5,0.729,0.1015,0.6769},{4,17,18,6,-0.5365,0.1252,0.8346},{4,18,5,6,-0.6508,0.0,0.7593},{5,18,19,7,-0.3328,0.0,0.943},{5,19,6,7,-0.1854,0.1344,0.9734},{6,19,20,6,-0.937,0.1562,-0.3123},{6,20,7,6,-0.8944,0.0,-0.4472},{7,20,21,6,-1.0,0.0,0.0},{7,21,8,6,-0.9965,0.0498,0.0664},{8,21,22,7,-0.7394,0.037,-0.6722},{8,22,9,7,-0.7367,0.0338,-0.6753},{9,22,23,6,0.0,0.0499,-0.9988},{9,23,10,6,0.0665,0.0,-0.9978},{10,23,24,5,-0.229,0.0,-0.9734},{10,24,11,5,-0.3438,0.1056,-0.9331},{11,24,25,6,0.9333,0.1427,-0.3294},{11,25,12,6,0.9806,0.0,-0.1961},{12,25,14,6,0.7634,0.0,-0.6459},{12,14,1,6,0.6494,0.1299,-0.7493},{14,26,27,6,0.8424,0.4759,0.2527},{14,27,15,6,0.7417,0.2368,0.6276},{15,27,28,5,0.6389,0.2419,0.7302},{15,28,16,5,0.648,0.2484,0.72},{16,28,29,5,0.4669,0.2754,0.8403},{16,29,17,5,0.6075,0.3397,0.718},{17,29,30,6,-0.1522,0.5252,0.8373},{17,30,18,6,-0.5067,0.3491,0.7883},{18,30,31,7,-0.5736,0.3565,0.7375},{18,31,19,7,-0.2958,0.4585,0.838},{19,31,32,6,-0.8066,0.5866,0.0733},{19,32,20,6,-0.896,0.3285,-0.2987},{20,32,33,6,-0.9382,0.3331,-0.0938},{20,33,21,6,-0.9285,0.3714,0.0},{21,33,34,7,-0.706,0.4472,-0.5491},{21,34,22,7,-0.6737,0.4134,-0.6125},{22,34,35,6,-0.1794,0.4037,-0.8971},{22,35,23,6,0.0,0.2873,-0.9578},{23,35,36,5,0.0867,0.2863,-0.9542},{23,36,24,5,-0.2076,0.4229,-0.8821},{24,36,37,5,0.6488,0.5068,-0.5677},{24,37,25,5,0.9106,0.2598,-0.3214},{25,37,26,6,0.8639,0.2592,-0.4319},{25,26,14,6,0.7118,0.3614,-0.6023},{26,38,39,6,0.902,0.1604,0.4009},{26,39,27,6,0.9315,0.2329,0.2794},{27,39,40,6,0.6423,0.1606,0.7494},{27,40,28,6,0.6493,0.167,0.742},{28,40,41,5,0.216,0.0918,0.9721},{28,41,29,5,0.4686,0.2624,0.8435},{29,41,42,5,-0.2145,0.1501,0.9651},{29,42,30,5,-0.1761,0.1761,0.9685},{30,42,43,6,-0.7994,0.04,0.5995},{30,43,31,6,-0.5986,0.2223,0.7696},{31,43,44,7,-0.9909,0.0771,0.1101},{31,44,32,7,-0.9939,0.0632,0.0904},{32,44,45,7,-0.9761,0.0163,-0.2169},{32,45,33,7,-0.9911,0.0892,-0.0991},{33,45,46,6,-0.7071,0.0,-0.7071},{33,46,34,6,-0.7869,0.0787,-0.612},{34,46,47,6,-0.1104,0.011,-0.9938},{34,47,35,6,-0.1958,0.0587,-0.9789},{35,47,48,5,0.406,0.0254,-0.9135},{35,48,36,5,0.0887,0.1996,-0.9759},{36,48,49,5,0.6963,0.1741,-0.6963},{36,49,37,5,0.7452,0.1397,-0.652},{37,49,38,6,0.9412,0.1255,-0.3137},{37,38,26,6,0.8768,0.1973,-0.4384},{38,50,51,6,0.9255,-0.1735,0.3366},{38,51,39,6,0.8921,-0.2168,0.3965},{39,51,52,6,0.6435,-0.2126,0.7354},{39,52,40,6,0.6351,-0.2183,0.7409},{40,52,53,5,0.3338,-0.2139,0.918},{40,53,41,5,0.2075,-0.2918,0.9337},{41,53,54,6,-0.171,-0.2939,0.9404},{41,54,42,6,-0.2059,-0.3152,0.9264},{42,54,55,6,-0.7157,-0.2883,0.6362},{42,55,43,6,-0.7551,-0.3304,0.5663},{43,55,56,7,-0.9448,-0.2791,0.1718},{43,56,44,7,-0.9454,-0.3086,0.105},{44,56,57,6,-0.9462,-0.2742,-0.172},{44,57,45,6,-0.9337,-0.2918,-0.2075},{45,57,58,6,-0.7278,-0.2274,-0.647},{45,58,46,6,-0.6835,-0.2563,-0.6835},{46,58,59,5,-0.1764,-0.1654,-0.9703},{46,59,47,5,-0.1083,-0.1963,-0.9746},{47,59,60,5,0.3387,-0.1323,-0.9315},{47,60,48,5,0.4003,-0.1689,-0.9007},{48,60,61,6,0.652,-0.1397,-0.7452},{48,61,49,6,0.6963,-0.1741,-0.6963},{49,61,50,6,0.928,-0.1582,-0.3374},{49,50,38,6,0.934,-0.1751,-0.3113},{53,63,64,5,0.2959,0.6991,0.651},{53,64,54,5,-0.1687,0.3322,0.928},{54,64,65,5,-0.4389,0.192,0.8778},{54,65,55,5,-0.7167,-0.2837,0.6371},{55,65,66,6,-0.835,-0.3985,0.3795},{55,66,56,6,-0.8044,-0.5759,0.1462},{56,66,67,7,-0.745,-0.6096,-0.2709},{56,67,57,7,-0.8255,-0.5441,-0.1501},{57,67,68,6,-0.3184,-0.3632,-0.8756},{57,68,58,6,-0.7261,-0.237,-0.6454},{58,68,69,5,0.3302,0.258,-0.908},{58,69,59,5,-0.1653,0.3823,-0.9092},{59,69,70,5,0.7788,0.5178,-0.354},{59,70,62,5,0.9737,0.2142,-0.0779},{62,70,63,6,0.8502,0.3575,0.3865},{62,63,53,6,0.8259,0.5299,0.1927},{59,71,72,5,-0.2399,0.7122,-0.6597},{59,72,60,5,0.3374,0.1582,-0.928},{60,72,73,5,0.3113,0.1751,-0.934},{60,73,61,5,0.6127,-0.3665,-0.7002},{61,73,74,6,0.7775,-0.592,-0.2121},{61,74,50,6,0.7913,-0.5395,-0.2877},{50,74,75,7,0.7371,-0.6081,0.2948},{50,75,51,7,0.7527,-0.5988,0.2737},{51,75,76,6,0.4336,-0.4245,0.7949},{51,76,52,6,0.6077,-0.3852,0.6945},{52,76,77,5,-0.5008,0.2295,0.8346},{52,77,53,5,0.3259,0.3005,0.8964},{53,77,78,6,-0.6948,0.6297,0.3474},{53,78,62,6,-0.8631,0.4747,0.1726},{62,78,71,6,-0.7643,0.5819,-0.2779},{62,71,59,6,-0.7515,0.62,-0.2255},{63,79,80,6,0.3904,0.488,0.7807},{63,80,64,6,0.3691,0.4521,0.812},{64,80,81,5,-0.4389,-0.192,0.8778},{64,81,65,5,-0.4389,-0.192,0.8778},{65,81,82,6,-0.7661,-0.565,0.3064},{65,82,66,6,-0.7699,-0.5337,0.3499},{66,82,83,7,-0.7694,-0.6033,-0.2098},{66,83,67,7,-0.7316,-0.6277,-0.266},{67,83,84,6,-0.3178,-0.3675,-0.874},{67,84,68,6,-0.3178,-0.3675,-0.874},{68,84,85,5,0.3374,0.1582,-0.928},{68,85,69,5,0.3374,0.1582,-0.928},{69,85,86,6,0.7624,0.5848,-0.2772},{69,86,70,6,0.7301,0.5974,-0.3319},{70,86,79,6,0.6854,0.6425,0.3427},{70,79,63,6,0.6854,0.6581,0.3115},{71,87,88,6,-0.3276,0.471,-0.8191},{71,88,72,6,-0.3067,0.4409,-0.8435},{72,88,89,5,0.3417,-0.0214,-0.9396},{72,89,73,5,0.3162,0.0198,-0.9485},{73,89,90,6,0.8151,-0.4789,-0.326},{73,90,74,6,0.7999,-0.559,-0.2182},{74,90,91,7,0.7139,-0.6024,0.357},{74,91,75,7,0.7578,-0.5778,0.3031},{75,91,92,6,0.4039,-0.4292,0.8079},{75,92,76,6,0.4336,-0.4245,0.7949},{76,92,93,5,-0.4706,0.2471,0.8471},{76,93,77,5,-0.4983,0.2491,0.8305},{77,93,94,6,-0.7524,0.5408,0.3762},{77,94,78,6,-0.7524,0.5408,0.3762},{78,94,87,6,-0.7165,0.6359,-0.2866},{78,87,71,6,-0.7164,0.6472,-0.2605},{86,96,97,6,0.3242,-0.6889,0.6484},{86,97,79,6,0.8889,0.1111,0.4444},{79,97,98,6,-0.3109,-0.7189,0.6217},{79,98,80,6,0.4456,-0.0836,0.8913},{80,98,99,6,-0.9162,-0.4008,0.0},{80,99,81,6,-0.447,0.0279,0.8941},{81,99,100,6,-0.524,0.1506,-0.8383},{81,100,82,6,-0.7495,0.5902,0.2998},{82,100,101,5,0.5217,-0.1761,-0.8347},{82,101,95,5,-0.212,0.742,-0.636},{95,101,96,6,0.8,-0.6,0.0},{95,96,86,6,0.2115,0.7932,-0.5711},{96,102,103,6,0.4558,-0.5698,0.6838},{96,103,97,6,0.3579,-0.5995,0.7159},{97,103,104,6,-0.4907,-0.4662,0.7361},{97,104,98,6,-0.3885,-0.4953,0.777},{98,104,105,6,-0.9756,0.2195,0.0},{98,105,99,6,-0.9756,0.2195,0.0},{99,105,106,6,-0.4308,0.63,-0.6462},{99,106,100,6,-0.4111,0.6311,-0.6578},{100,106,107,6,0.4735,0.5209,-0.7103},{100,107,101,6,0.4478,0.5351,-0.7164},{101,107,102,6,0.9923,-0.124,0.0},{101,102,96,6,0.9923,-0.124,0.0},{108,103,102,6,0.0,1.0,0.0},{108,104,103,6,0.0,1.0,-0.0},{108,105,104,6,0.0,1.0,0.0},{108,106,105,6,0.0,1.0,0.0},{108,107,106,6,0.0,1.0,0.0},{108,102,107,6,-0.0,1.0,0.0},{82,109,110,6,-0.2746,-0.7894,-0.5491},{82,110,83,6,-0.9304,-0.2643,-0.2538},{83,110,111,5,0.3666,-0.5728,-0.7332},{83,111,84,5,-0.3293,-0.2675,-0.9055},{84,111,112,6,0.9853,0.1456,0.0896},{84,112,85,6,0.3087,0.4292,-0.8488},{85,112,113,6,0.5269,0.3128,0.7903},{85,113,86,6,0.5111,0.8392,-0.1858},{86,113,114,6,-0.4264,-0.6396,0.6396},{86,114,95,6,0.2039,0.7645,0.6116},{95,114,109,6,-0.5088,-0.8596,0.0463},{95,109,82,6,-0.2016,0.7057,0.6792},{109,115,116,6,-0.3941,-0.4729,-0.7881},{109,116,110,6,-0.3941,-0.4729,-0.7881},{110,116,117,6,0.4402,-0.1761,-0.8805},{110,117,111,6,0.4402,-0.1761,-0.8805},{111,117,118,6,0.8721,0.4797,0.0969},{111,118,112,6,0.8734,0.4804,0.0794},{112,118,119,6,0.4676,0.5939,0.6547},{112,119,113,6,0.4499,0.5849,0.6749},{113,119,120,6,-0.5631,0.2478,0.7884},{113,120,114,6,-0.5326,0.2796,0.7989},{114,120,115,6,-0.967,-0.231,0.1074},{114,115,109,6,-0.9643,-0.2498,0.0877},{115,121,122,6,-0.3865,-0.1932,-0.9018},{115,122,116,6,-0.4402,-0.1761,-0.8805},{116,122,123,6,0.3939,-0.0131,-0.9191},{116,123,117,6,0.4471,-0.0224,-0.8942},{117,123,124,6,0.9588,0.2577,0.1198},{117,124,118,6,0.9594,0.2612,0.1066},{118,124,125,6,0.5306,0.2918,0.7958},{118,125,119,6,0.5536,0.3045,0.7751},{119,125,126,6,-0.5521,0.0966,0.8282},{119,126,120,6,-0.5796,0.0753,0.8114},{120,126,121,6,-0.9847,-0.1231,0.1231},{120,121,115,6,-0.9853,-0.1314,0.1095},{127,122,121,6,0.0,1.0,0.0},{127,123,122,6,0.0,1.0,0.0},{127,124,123,6,-0.0,1.0,0.0},{127,125,124,6,0.0,1.0,0.0},{127,126,125,6,0.0,1.0,-0.0},{127,121,126,6,0.0,1.0,0.0},{90,129,130,6,0.3946,-0.7028,0.5919},{90,130,91,6,0.8249,-0.3867,0.4124},{91,130,131,5,-0.4956,-0.4491,0.7434},{91,131,92,5,0.4456,-0.0836,0.8913},{92,131,132,6,-0.979,0.1836,0.089},{92,132,93,6,-0.405,0.5518,0.729},{93,132,133,6,-0.3698,-0.0925,-0.9245},{93,133,94,6,-0.507,0.8238,0.2535},{94,133,134,6,0.318,-0.5167,-0.7949},{94,134,128,6,-0.1617,0.5659,-0.8085},{128,134,129,6,0.4724,-0.8803,0.0429},{128,129,90,6,0.1704,0.6392,-0.7499},{129,135,136,6,0.5294,-0.4129,0.7411},{129,136,130,6,0.5017,-0.4265,0.7526},{130,136,137,6,-0.572,-0.1773,0.8008},{130,137,131,6,-0.5459,-0.1774,0.8189},{131,137,138,6,-0.9524,0.2857,0.1058},{131,138,132,6,-0.9542,0.2863,0.0867},{132,138,139,6,-0.3752,0.5441,-0.7505},{132,139,133,6,-0.318,0.5167,-0.7949},{133,139,140,6,0.418,0.3553,-0.8361},{133,140,134,6,0.338,0.4141,-0.8451},{134,140,135,6,0.9727,-0.2053,0.1081},{134,135,129,6,0.9784,-0.1868,0.0889},{135,141,142,6,0.5263,-0.3158,0.7895},{135,142,136,6,0.5536,-0.3045,0.7751},{136,142,143,6,-0.5521,-0.0966,0.8282},{136,143,137,6,-0.5784,-0.0983,0.8098},{137,143,144,6,-0.9709,0.2063,0.1214},{137,144,138,6,-0.9727,0.2053,0.1081},{138,144,145,6,-0.3632,0.3874,-0.8474},{138,145,139,6,-0.4082,0.4082,-0.8165},{139,145,146,6,0.3784,0.2775,-0.883},{139,146,140,6,0.4343,0.2388,-0.8685},{140,146,141,6,0.9744,-0.1888,0.1218},{140,141,135,6,0.9778,-0.1793,0.1086},{147,142,141,6,0.0,1.0,0.0},{147,143,142,6,0.0,1.0,-0.0},{147,144,143,6,0.0,1.0,0.0},{147,145,144,6,0.0,1.0,0.0},{147,146,145,6,0.0,1.0,0.0},{147,141,146,6,-0.0,1.0,0.0},{94,148,149,6,-0.4029,-0.6497,-0.6447},{94,149,87,6,-0.9235,0.1039,-0.3694},{87,149,150,6,0.3899,-0.6774,-0.6238},{87,150,88,6,-0.3689,-0.1153,-0.9223},{88,150,151,6,0.9545,-0.2983,0.0},{88,151,89,6,0.3359,0.1837,-0.9238},{89,151,152,6,0.4444,0.1111,0.8889},{89,152,90,6,0.6804,0.6804,-0.2722},{90,152,153,5,-0.4364,-0.2182,0.8729},{90,153,128,5,0.1846,0.6924,0.6975},{128,153,148,6,-0.7372,-0.6757,0.0},{128,148,94,6,-0.2136,0.7476,0.6289},{148,154,155,6,-0.4662,-0.5419,-0.6993},{148,155,149,6,-0.4408,-0.5554,-0.7052},{149,155,156,6,0.4411,-0.6064,-0.6616},{149,156,150,6,0.4202,-0.6093,-0.6724},{150,156,157,6,0.9988,-0.0499,0.0},{150,157,151,6,0.9988,-0.0499,0.0},{151,157,158,6,0.3484,0.6271,0.6967},{151,158,152,6,0.3484,0.6271,0.6967},{152,158,159,6,-0.3333,0.6667,0.6667},{152,159,153,6,-0.3333,0.6667,0.6667},{153,159,154,6,-0.9889,0.1483,0.0},{153,154,148,6,-0.9889,0.1483,0.0},{160,155,154,6,0.0,1.0,0.0},{160,156,155,6,0.0,1.0,0.0},{160,157,156,6,-0.0,1.0,0.0},{160,158,157,6,0.0,1.0,0.0},{160,159,158,6,0.0,1.0,-0.0},{160,154,159,6,0.0,1.0,0.0}}
  local shootPoints,shootFaces={{-10.5,3.5,2.5},{-13.75,8.25,3.0},{-14.5,7.0,4.75},{-13.0,7.0,6.25},{-15.0,10.0,5.0},{-14.5,9.5,6.75},{-10.5,3.5,2.5},{-10.75,10.25,2.0},{-11.5,9.5,4.5},{-9.75,9.0,6.0},{-10.25,12.75,3.75},{-9.75,12.25,6.0},{-10.5,3.5,2.5},{-8.0,8.25,4.25},{-8.75,7.5,6.0},{-7.25,5.75,6.5},{-6.25,9.5,6.25},{-6.0,8.0,7.5},{-11.5,2.5,-2.5},{-13.25,6.25,-5.75},{-14.75,6.0,-4.25},{-14.0,7.0,-2.5},{-14.75,8.5,-5.75},{-15.0,9.0,-4.0},{-11.5,2.5,-2.5},{-11.25,8.5,-5.0},{-13.0,8.5,-3.0},{-12.25,8.75,-0.75},{-11.75,11.5,-4.0},{-12.25,11.5,-2.0},{-5.5,2.5,6.5},{-8.5,5.75,6.25},{-7.75,5.5,8.5},{-5.75,6.25,8.5},{-8.5,7.5,7.25},{-7.25,8.0,8.5},{-5.5,2.5,6.5},{-5.25,7.75,7.0},{-4.75,6.5,9.0},{-2.5,5.75,9.25},{-3.75,9.25,8.25},{-2.25,8.25,9.5},{7.5,2.5,5.5},{4.25,6.5,8.25},{6.25,7.5,8.0},{6.25,8.25,5.75},{3.75,9.25,8.5},{4.75,10.0,7.25},{7.5,2.5,5.5},{7.25,7.75,8.25},{9.5,7.75,7.25},{9.75,8.0,4.75},{8.25,10.5,7.75},{9.5,10.75,6.0},{7.5,2.5,5.5},{10.0,5.75,8.5},{11.5,4.5,7.75},{12.0,5.0,5.75},{12.25,7.0,8.5},{13.25,6.5,7.25},{10.5,3.5,-1.5},{13.5,7.5,2.25},{14.5,7.75,0.25},{13.25,9.25,-0.75},{15.0,10.25,2.75},{14.75,11.0,1.0},{10.5,3.5,-1.5},{10.5,10.0,-0.5},{11.5,9.5,-2.75},{10.0,9.25,-4.5},{10.25,12.75,-1.75},{9.75,12.5,-4.0},{10.5,3.5,-1.5},{13.0,7.25,-2.25},{13.75,5.75,-3.5},{12.5,5.5,-5.25},{14.0,8.25,-4.0},{13.75,7.25,-5.5},{4.5,1.5,-7.5},{8.75,5.5,-7.0},{7.75,6.0,-9.0},{6.0,7.0,-8.75},{9.5,8.25,-7.5},{8.0,9.0,-8.5},{4.5,1.5,-7.5},{6.0,7.0,-6.75},{4.75,7.0,-9.0},{2.25,6.75,-9.0},{5.0,9.75,-7.5},{3.0,9.5,-8.5},{4.5,1.5,-7.5},{3.5,6.5,-7.75},{3.0,5.75,-9.5},{1.0,4.75,-9.25},{1.75,8.25,-8.5},{0.5,7.25,-9.25},{-8.5,2.5,-6.5},{-4.75,6.5,-8.75},{-6.5,7.75,-8.25},{-6.5,8.25,-6.25},{-3.75,9.25,-8.5},{-4.75,10.0,-7.25},{-8.5,2.5,-6.5},{-8.25,6.25,-9.75},{-10.5,6.25,-8.75},{-10.75,7.0,-6.5},{-9.25,8.5,-9.75},{-10.5,9.0,-8.0}},{{1,3,2,4,-0.69318,-0.41203,-0.59138},{1,4,3,3,-0.439,-0.78393,0.439},{2,3,5,2,-0.88305,-0.10914,-0.45641},{3,6,5,2,-0.9584,-0.17831,0.22288},{3,4,6,3,-0.61546,-0.49237,0.61546},{2,6,4,2,0.85749,0.5145,-0.0},{2,5,6,2,0.78582,0.61656,-0.04836},{1,2,4,4,0.82629,0.56265,0.02572},{7,9,8,4,-0.95134,-0.05766,-0.3027},{7,10,9,3,-0.66667,-0.33333,0.66667},{8,9,11,2,-0.93082,0.3154,-0.18463},{9,12,11,1,-0.87161,0.40047,0.28269},{9,10,12,3,-0.65079,-0.0,0.75926},{8,12,10,2,0.97014,-0.0,-0.24254},{8,11,12,1,0.97371,-0.03745,-0.2247},{7,8,10,4,0.97132,0.01841,-0.23707},{13,15,14,4,-0.85128,0.50303,-0.14925},{13,16,15,3,-0.6282,-0.33826,0.70068},{14,15,17,2,-0.6273,0.77616,0.06379},{15,18,17,1,-0.48113,0.51251,0.71123},{15,16,18,3,-0.45473,-0.1384,0.87981},{14,18,16,2,0.82218,-0.22423,-0.5232},{14,17,18,1,0.80288,-0.29695,-0.51692},{13,14,16,4,0.81477,-0.23327,-0.53078},{19,21,20,4,-0.44651,-0.69587,-0.56249},{19,22,21,3,-0.73221,-0.40678,0.54625},{20,21,23,2,-0.61096,-0.40731,-0.67884},{21,24,23,1,-0.99004,-0.07244,-0.12074},{21,22,24,3,-0.88889,-0.11111,0.44444},{20,24,22,2,0.86423,0.49587,0.08501},{20,23,24,1,0.8314,0.55427,-0.03959},{19,20,22,4,0.87066,0.4837,0.0893},{25,27,26,4,-0.73129,-0.23615,-0.63988},{25,28,27,3,-0.92194,-0.203,0.32987},{26,27,29,2,-0.74927,0.09366,-0.65561},{27,30,29,1,-0.92308,0.30769,-0.23077},{27,28,30,3,-0.94428,0.13619,0.29963},{26,30,28,2,0.96975,0.10102,0.22223},{26,29,30,1,0.96699,0.08058,0.24175},{25,26,28,4,0.97272,0.05352,0.22573},{31,33,32,4,-0.73059,-0.66131,0.17005},{31,34,33,3,0.17056,-0.45482,0.8741},{32,33,35,2,-0.94059,-0.16846,0.29481},{33,36,35,1,-0.72809,0.14562,0.66984},{33,34,36,3,-0.0,-0.0,1.0},{32,36,34,2,0.51775,0.44379,-0.73143},{32,35,36,1,0.55649,0.41222,-0.72138},{31,32,34,4,0.52459,0.4276,-0.73618},{37,39,38,4,-0.96663,0.02172,0.25524},{37,40,39,3,-0.25286,-0.47824,0.84104},{38,39,41,2,-0.79008,0.41127,0.45457},{39,42,41,2,-0.42963,0.37968,0.8193},{39,40,42,3,-0.13794,-0.08489,0.9868},{38,42,40,2,0.63885,0.01304,-0.76922},{38,41,42,2,0.64018,-0.0,-0.76822},{37,38,40,4,0.6505,0.04125,-0.75839},{43,45,44,4,0.29409,-0.36761,0.88226},{43,46,45,3,0.97543,0.20902,0.06967},{44,45,47,2,0.15408,-0.06163,0.98613},{45,48,47,2,0.49687,0.50899,0.70289},{45,46,48,3,0.81818,0.54545,0.18182},{44,48,46,2,-0.75014,-0.08037,-0.65637},{44,47,48,2,-0.7551,-0.07811,-0.65094},{43,44,46,4,-0.7283,-0.12907,-0.67299},{49,51,50,4,0.36907,-0.4174,0.8304},{49,52,51,3,0.92675,-0.37155,0.05552},{50,51,53,2,0.40607,0.01846,0.91366},{51,54,53,1,0.77221,0.24437,0.58649},{51,52,54,3,0.99367,0.0432,0.10369},{50,54,52,2,-0.80618,0.18253,-0.56281},{50,53,54,1,-0.81111,0.19467,-0.55155},{49,50,52,4,-0.79615,0.25059,-0.55078},{55,57,56,4,-0.12726,-0.61814,0.7757},{55,58,57,3,0.48747,-0.86794,-0.09512},{56,57,59,2,0.18493,-0.33288,0.92466},{57,60,59,1,0.63635,-0.39049,0.66527},{57,58,60,3,0.75545,-0.65472,0.02518},{56,60,58,2,-0.36943,0.79273,-0.48487},{56,59,60,1,-0.39072,0.7033,-0.5939},{55,56,58,4,-0.39921,0.76857,-0.49994},{61,63,62,4,0.6562,-0.71586,0.23862},{61,64,63,3,0.51455,-0.13565,-0.84666},{62,63,65,2,0.79925,-0.49731,0.33746},{63,66,65,1,0.98667,-0.03947,-0.15787},{63,64,66,3,0.69784,0.10966,-0.70781},{62,66,64,2,-0.85293,0.41685,0.31424},{62,65,66,1,-0.85929,0.41411,0.30023},{61,62,64,4,-0.87638,0.38065,0.29508},{67,69,68,4,0.90656,-0.06418,0.41718},{67,70,69,3,0.75222,-0.25219,-0.60874},{68,69,71,2,0.90563,0.24095,0.34896},{69,72,71,1,0.87867,0.41212,-0.24105},{69,70,72,3,0.73852,0.15766,-0.65554},{68,72,70,2,-0.98513,-0.09754,0.14143},{68,71,72,1,-0.97636,0.00939,0.21593},{67,68,70,4,-0.99163,-0.01964,0.12764},{73,75,74,4,0.6364,-0.28057,0.71852},{73,76,75,3,0.46588,-0.85958,-0.20997},{74,75,77,2,0.8647,0.01395,0.50209},{75,78,77,2,0.98936,-0.1164,-0.0873},{75,76,78,3,0.70711,-0.56569,-0.42426},{74,78,76,2,-0.81179,0.55309,-0.18734},{74,77,78,2,-0.84255,0.50229,-0.19444},{73,74,76,4,-0.83549,0.52374,-0.16627},{79,81,80,4,0.63353,-0.61433,-0.47035},{79,82,81,3,-0.22682,-0.15661,-0.96126},{80,81,83,2,0.81665,-0.31111,-0.4861},{81,84,83,1,0.58213,0.08624,-0.80851},{81,82,84,3,-0.04476,0.16786,-0.98479},{80,84,82,2,-0.3972,0.28829,0.87128},{80,83,84,1,-0.43461,0.27449,0.85777},{79,80,82,4,-0.38813,0.30362,0.87016},{85,87,86,4,0.86148,-0.16969,-0.4786},{85,88,87,3,0.02641,-0.26414,-0.96412},{86,87,89,2,0.85951,0.18232,-0.4775},{87,90,89,2,0.36316,0.4205,-0.83144},{87,88,90,3,-0.01837,0.1837,-0.98281},{86,90,88,2,-0.51365,-0.01589,0.85785},{86,89,90,2,-0.45358,0.07721,0.88786},{85,86,88,4,-0.51552,0.02379,0.85655},{91,93,92,4,0.92637,0.16843,-0.33686},{91,94,93,3,0.08557,-0.39935,-0.9128},{92,93,95,2,0.72286,0.53591,-0.43621},{93,96,95,1,0.17609,0.44023,-0.88045},{93,94,96,3,-0.11288,-0.02258,-0.99335},{92,96,94,2,-0.46374,-0.09275,0.8811},{92,95,96,1,-0.46236,-0.08407,0.8827},{91,92,94,4,-0.48592,-0.05357,0.87236},{97,99,98,4,-0.37578,-0.16105,-0.91261},{97,100,99,3,-0.94014,0.3306,-0.08265},{98,99,101,2,-0.17066,0.15058,-0.97376},{99,102,101,2,-0.39616,0.61224,-0.68427},{99,100,102,3,-0.74258,0.64976,-0.16244},{98,102,100,2,0.67672,-0.29002,0.67672},{98,101,102,2,0.64919,-0.29963,0.69913},{97,98,100,4,0.69021,-0.26928,0.67164},{103,105,104,4,-0.32259,-0.60754,-0.72583},{103,106,105,3,-0.89333,-0.44666,0.04963},{104,105,107,2,-0.39968,-0.17764,-0.89928},{105,108,107,1,-0.77975,0.16474,-0.60403},{105,106,108,3,-0.99207,0.03307,-0.12125},{104,108,106,2,0.7878,0.3035,0.53596},{104,107,108,1,0.80518,0.35786,0.47288},{103,104,106,4,0.77209,0.38604,0.50483}}
  local function stamp(step,data,small,bush)
    local key=(bush and 'safari-round@' or small and 'safari-log-tree@' or 'safari-broadleaf@')..step
    local center=small and 8 or 24
    local width=small and .96/16 or 1/16
    local verts={}
    local function vertex(x,y,z,tex,nx,ny,nz)
      -- Only the crown is above row 32. Lower its rim by 4 native
      -- pixels, tapering the change to zero at the four-tile apex.
      -- Bark has its own vertex stream below. Keep the collar grounded.
      -- Grounded at zero. Both Safari bush shapes reach the original one-tile crest.
      local h=y*step/(bush and step==1 and 13 or 16)
      if not small and h>=2 then
        -- Whole pixel courses avoid half-pixel ties in the game-angle view.
        h=h-floor((64-y*step)/8+.5)/16
      end
      -- Only the short basal leaves carry the under-canopy shade.
      local tint=not small and h<=.875 and .96 or 1
      verts[#verts+1]={(x*step-center)*width,h,(z*step-center)*width,
        tex[1],tex[2],nx,ny,nz,0,0,0,0,tint}
    end
    for i=1,#data,7 do
      local dir,col,k,u,v,r,b=data:byte(i,i+6)
      local a,s=(dir-49)%3,dir<52 and 1 or -1
      local uv=(bush or palette)[col-48]
      k,u,v,r,b=k-48,u-48,v-48,r-48,b-48
      local function put(p,q)
        if a==0 then vertex(k,p,q,uv,s,0,0)
        elseif a==1 then vertex(q,k,p,uv,0,s,0)
        else vertex(p,q,k,uv,0,0,s) end
      end
      if s<0 then u,r=r,u end
      put(u,v);put(r,v);put(r,b);put(u,v);put(r,b);put(u,b)
    end
    if not small then
      -- Folded leaf clusters share the same roots and silhouette in both LODs.
      for _,face in ipairs(shootFaces) do
        local uv=palette[face[4]]
        for j=1,3 do
          local p=shootPoints[face[j]]
          verts[#verts+1]={p[1]/16,p[2]/16,p[3]/16,uv[1],uv[2],
            face[5],face[6],face[7],0,0,0,0,.96}
        end
      end
      for _,face in ipairs(barkFaces) do
        local uv=palette[face[4]]
        for j=1,3 do
          local p=barkPositions[face[j]]
          verts[#verts+1]={p[1]/16,p[2]/16,p[3]/16,uv[1],uv[2],
            face[5],face[6],face[7],0,0,0,0,1}
        end
      end
    end
    context.stamps[key]={under=verts,over={},radius=small and .5 or 3.5,height=small and 1 or 4,tris=#verts/3}
    return key
  end
  local near=stamp(2,'410B:C<440C:D=410A;B<430D;E=420A<C=440B=C>420C=D>421E8H:441H8I:411B9C:441C9D:421D9E:421I9J;411A:B;431D:I;431E;G<441G;H=421H;I=411I;J<431E<F=441F<G=421A=B>421D=F>421B>D?411D>E?442B5C6442B6C7412C5D6412C6D7422C7D9412D7E8412F7G8422G7I8422D8E9422I8J9412J8K@412K9L<412I<JA442F=GB422G=H@412H=I@422E>F?412C?F@412C@EA442E@FA432G@HA422H@IB422BACB422BBCC412CADB412EAFB442GAHB422CBDC443A3B6413B3C5413C4E5413D5F6413D6F7413F6G7423G6H7443H6I7413I6J7443B7C8423E7F8423I7J8413J7K8413K8L9413L9M>413K<L?423K?LA413B@CA423J@KB423DAEB423IAJB423ABBC413DBFC443FBGC433GBHC423HBIC443ACBE423BCCD413CCED413BDCE414C3E4414E4F5444F4H5414F5G6444G5H6414H5J6444A6B7414J6K7414K7L8414L8M9414M9N:4440:1?4341:2=424M:N?4441=2?424L>MA424AABB424KALB424IBKC414ECFD414CDEE415E3G4425G3H4445H3I4415H4K5415J5L6415K6M7415L7M8425B8C9415M8N9445091:435193:4352:3?4253:4<415N:O;425N;O=4450?1@415B?C@425M?NA425LAMB415KBLC445FCHD415HCID416I3J4416K4L5416L5M6416M7N84460819426394:416N9O:4264:5<4263<4=426N=O@4461?2A4362?3@4460@1A416ICKD416EDGE426GDHE446HDIE427C2D3417D2E3427F2H3417J3K4417M6N74470718417N7O944718294372839417O:P=427O=P>4273>4@4372@3A417N@OA417MANB417LBMC417KCLD427IDJE417JDKE427CEDF417DEEF417FEGF427GEHF428E2F3428H2I3418L4M5418M5N6418N6O743817284283849418O9P:428O>P?418MBNC418LCMD418KDLE428EEFF428HEJF449B1D2429D1E2449B2C4419K3L4429B4C5419O8P9419O?P@419NAOB429BCCD449BDCG419JEKF449CFDG429DFEG41:B0C144:C0D141:A1B343:B5C643:B6C743:BACB43:BBCC41:AEBG41:BGCH44:CGDH41;A0B143;E1F241;I2J341;A3B444;A4B544;ACBD41;ADBE43;EFFG41;AGBH44<172843<283941=J2K344=0?1@43=1?3A42=3?4@44>082:43>293:44>0>1?43>1>3?41?B5C641?B6C843?283944?B8C942?394:44?0:1<43?1:3;44?B?C@41?B@CB41?BBCC41@B3C544@1;2>43@2;3?42@3;4=44@0=1>41@BCCE42AA4B541AA5B641AA6B742A4;5=43AB;C=44A0<1=41AAABB41AABBC42AACBD44BA3B443BB:C;42BB=C>44BADBE42CB9C:44CA;B=41CB>C?41EA:B;44EA=B>113A:B;143A=B>125B9C:145A;B=115B>C?146A3B4136B:C;126B=C>146ADBE147A4B6127A6B7137B;C=117AABB117ABBC147ACBD128B3C51284:5<1283<4=1480=2>1382=3>1480>1?128BCCE129B5C6129B6C9149092=139293=1293:4<1293>4@129B?CB129BBCC1392@3A14:172812:384:14:1>2?13:2>3?14;081913;283913;2?3@13;1@2A11;JEKF14<0?1@13<1?2@12=A0B113=E1F212=A3B414=A4B514=182913=283914=ACBD12=ADBE11=IEJF13=EFFG12=AGBH12>B0D112>A1B214>A2B312>B5C612>B6C713>172812>BACB12>BBCC14>AEBF12>AFBG12>BGDH12?B1D211?D1E212?B2C411?J2K311?B4C512?N6O712?O8P913?2>3A12?3?4@12?O?P@14?1@2A11?BCCD12?BDCG11?KDLE12?CFDG11?DFEG14@E2F311@H2J312@K3L412@L4M512@M5N611@O9P:12@O>P?12@NAOB12@MBNC12@LCMD11@EEFF11@HEIF11AC2E314AF2G313AG2H311AI3J412AJ3K412AK4L512AL5M612AM6N714A071812AN7O813A283912A394:11AO:P=12AO=P>12AN?OA12AMANB12AJDKE11ACEEF14AFEGF13AGEHF11BE3F414BF3G412BG3I412BI4K514B082:11BN8O;13B293;12B4;5=13B2=3?12BN>O?14B0@1A12BM@NA12BLBMC12BKCLD12BIDJE13CF4G512CG4I512CK5L611CL6M711CM7N912CB8C914C0:1=13C1:2;14C1;2@13C2;3=12C3;4=12CN;O>14C0?1@11CB?C@12CM?N@12CL@MB12CKALB12CKBLC12CJBKD12CHCJD11CEDGE13CGDHE12CHDIE11DC3E411DE4F511DI5K614DA6B711DK6L711DL7M:11DM9N;12DM;N?14D0=1?12DL?M@12DK@LA12DAABB12DJAKB14DFBGD12DGBJC11DECFD14DGCHD11DCDEE14EA3B612EB3C411EB4E511ED5G612EG5H614EH5I611ED6E711EI6K712EB7C811EJ7L811EK8L<11EL:M=12EL=M?12EK?L@11EB@CA14EE@FA11EI@JB12EJ@KA12EDAEB11EEAFB11EEBFC14EFAGB12EGAIB12EABBC11EDBED14EACBE12EBCCE11ECCDD14FB5C614FB6C711FC5D611FC6D711FE6H712FH6I912FC7D911FD7E812FE7H:12FI7J912FD8E911FJ8K@14FH9I:11FI9J<13FF:H;12FH:I;11FK<L?11FC?EA11FI?J@14FF@GA13FG@HA12FH@IA12FBACB12FBBCC11FCADB12FCBDC14GB9D:12GD9E:11GA:B;13GD:F;13GE;G=14GG;H@12GH;I=11GI<J?12GA=B>12GD=F>13GF=G>11GH=I@12GB>D?11GD>E?12GE>F?14GF>G@11GE?F@11HB:C<14HC:D=11HA;B<13HD;E=12HA<C=14HB=C>12HC=D>540:4?854095:9540?5@<540869;540@6AB540778A540:8=9540?=@C5408>:B540>>?D540:?<C540=@>D540<A=C531>8?9541>9?:5418;9=541<@=A52399::51A;0<452A<0=451A:1;352A=1>254A=2>354A336452AB3C654AC3E454A344652A446554A647654A;4=552AA4B652AC4D654AD4E652A455654A556654A566754A465752A667751AA6B751AB6C754AC6D751A1:3<51AE:G<51A0;1<51A3;4<54A4;5=54AC;D=51AD;E<51AG;H<52A0<4=52AD<H=52A1=2>54A2=3>54AE=F>52AF=G>52A4A5B52A4B5D51A5A6B51A6A7B51AAABB51ABACB52ACADB52ACBDD54A3B4E52A5B6D54A6B7D51AABBC52ABBCE54ADBEE54A;C=D52AACBD54A4D6E51A;D<H52A<D=H54ACDDE51A:E;G54A=E>F52A=F>G51B:0;154B=0>151B91:252B>1?454B526354B627354B92:452BA2B352BB2C354B638454B:3;452B=3>651B@3A651B@6A752BA3B452B748552B94;551B>4?551B758651B768752B859652B869953B:5=651B?5@651B?6@854B364753B;6=754BD6E752B375851B576851B677852B778952B@7A951BA7B851BB7C852BC7E852B586952B687952B?8@952BA8B952BB8C954B194:52B495:52BC9D:54BD9G:51B0:1;54B3:4;53B4:6;53B6:7;53BA:B;53BB:D;54BD:E;51BG:H;53B5;6=53B6;7=53BA;B=53BB;C=52B0=1>52B3=6>52B6=7>52BA=B>52BB=E>52BG=H>52B1>4?51B4>5?51BC>D?52BD>G?51B5?6@51B6?8@54B8?9@54B??@@51B@?B@51BB?C@51B3@6A51B6@7A52B7@9A51B?@@B51B?B@C52B@@AA51BA@BA51BB@EA52B3A4B51B7A8B51B7B8C52B8A9B52B8B9C53B;A=B53B;B=C51B@AAB51B@BAE52BDAEB53B:B;C52B=B>E52B7C8E52B9C;D51B>C?E54B6D7F52B9D:E54B:D;E52BADBF54B5E6F54B9E:G52B>E?G52BBECF51B:G;H54B=G>H52C729351C?2A352C839551C?3@552C95:652C96:951C>5?653C:6;:52C=6>754C>6?952C273953C;7>852CE7F952C385953C;8<954C<8>=52CC8E952C596:52C699:53C99:;54C;9<?52C>9B:52CB9C:53C7:9<54C::;=53C>:A;54C9;:?54C>;?<53C?;A<53C7<8>54C8<9?52C><?>54C?<@?53C@<A>52C:=;>54C<==>52C==>?51C5>6?54C6>8?53C:>;B52C<>=?54C>>?B54C@>B?51CB>C?51C2?5@52C9?:B52C9B:C53C;?<A54C<?>@51CC?F@51C2@3A53C<@>A51CE@FA52C=A>B51C>B?C52C8C9F51C?C@F52C7E8F51C@EAF52E819251EA2B351E6E7F51E?F@G51F728352F273851FE7F854F2@3A54FE@FA54F@EAF241?5@6241869724177882417:8<241@;A=2417>8A241;?<@241@?AB241=C?D232:4=5242=4?5242@6A72327889242798:242@9A:232@:A;2428;9<232?;@<2427<8=2327=8>2428>9?242>?@@232?@@A2428A9B242?A@C232:B;C242=B?C23395:6233<5?6233=6@72338798233=7>8233@7A9233<8=9233>9@:2338:9;233?:@;2338<9=233@=A?2339>:?233>>??2338?9A233:?;B233=@?B2339A:B224:5<622496::224<6=8224>7@9224889:224:8<9224?=@?2249?:A224;@=A224;B=C225:6<8225;A=B21C334421CD3E422C3D4E22CDDEE24D:0;122D=0>121D526321D627321DA2B322DB2C324D0:1=24DG:H=22D0=1>22DG=H>21D5E6F21D6E7F21DAEBF22DBECF24D:G;H22D=G>H23E;0=121E>1?221E728321E435421EC3D421E344521ED4E621E273821EE7F822E192:22EF9G:23E1:2;23EF:G;22E1=2>22EF=G>21E1>2?21EF>G?21E2@3A21EE@FA21E3B4D21EDCED21E4D5E21ECDDE21E@EAF22E9F:G23E;G=H22F=1>221F536421FC4D523F1;2=23FF;G=21F4C5D21FBDCE23F:F;G24H445522H273822HE7F823H2@3A23HE@FA24HCCDD24I819222I<1=222I728322IA2B322IB3C424I354621IC5D624ID6E722I283924I293:22I2:3;21IE=F@22I3A4B22I4B5C22IDBEC24I5D6E22I6E7F22I@EAF22I;F<G21I?F@G22J91;221J;1<221J@2A321J637421J546521J364722JE8F921J2;3=21JE;F=21J2?3@22JDAEB22JBCCD21JADBE22J7E8F21J<F?G21K829321K<2@321K738422KA3B421K647522KB4C521K455621KC6D721K374921KD7E821KE9F;21K2=3?21KD?E@22K3@4A22KD@EA22K4A5B22KCBDC21K5C6D22KACBD21K6D7E22K@DAE21K8E<F21K?E@F21L92<321L839421L>3?422L?3A421L748522LA4B521L556621LB5C621LB6C721L465821LC7D821LD8E?21L394?22L3?4@22L4@5A22LC@DB22L5A6B22L5B6C22LBBCC21L6C7D22L@CAD21L7D:E22L?D@E21L<E?F21M93>421M849522M?4A521M658622MA5B621M566721M667721MA6B721M576821MB7C821M485;21MC8D;22M4;5<22MC;D<21M4<5=21MC<D=22M4=5@22MC=D@22M5@6A22MB@CB22M6A7B22MAABB22MABBC21M6B7C22M@BAC21M7C9D22M?C@D21M:D=E22M=D?E21N94:622N:4?521N859621N869722N=5A621N768722N@6A721N677821NA7B921N586;21NB8C;22N5;6@22NB;C@22N6?7A22NA@BA21N7A8B21N7B8C22N?AAB21N8B;C22N>B@C21N9C;D22N;C?D21O:5;621O:6;722O;5=622O;6=721O96:822O=6@721O779922O>7@821O@7A;21O687;21O?8@921O798;21OA9B;22O6;8?22O@;B@22O7?9@22O??@A22O7@8A21O8@:B22O>@?B22O@@AA21O:A;B22O;A>B22O;B>C21P:7=;22P=7>821P98:>21P=8>@22P>8?921P899>21P>9@>21P:;;A22P;;=<21P;<=A22P8>:?22P>>@?21P9?:@22P>??@22P=@>A610;A<C620<A=C610:B;C620=B>D640:C=D611:A;B621=A>B6419B:D621>B?D6219D:E631:D=E621=D>E611>D?E631;E=F6227C9D612?CAE6127D8E6228D9I6229E:H632:E;H622=E>F642>E@G6227F8H632;F<G642<F>G642@FAG642;G<H622<G@H632@GAH6429H:I622:H<I612<H@J612;I<J612=J?K6433A6B643BAEB6133B5C6235B6C6436B7C6237B8C613@BAC623ABBC623BBEC6134C6E6136C7E613ACBD623BCCD613CCDE623ADBE613BDCE6135E6F6136E8F643@EAF613AEBF6135F6G6136F7G643AFBG6235G6H6236G7H623AGBI6435H6I6436H8I613@HAJ6136I7J6237I9J6139I;L6137J9K613;J=L613?J@K623@JAK613=K?L623?K@L6446A7B624AABB6143C4E614DCEE6144E5F614BEDF6444F5H634BFCG624BGCI6145I6K624AIBK6146J7L6147K9L624@KAL6148L;M624;L<M614<L=M624=L@M6452B3C6258B9C615?B@C645EBFC6152C3D615ECFD6153E4F615DEEG615CFDG645CGDH625DGEH6154H5J615CHDK645DHEI625BICL6155K6L625AKBL6156L8M625@LAM6158M;N625;M@N616EEFH6163F4G6263G4H6463H4I626EHFI6163I4J616DIEK6164J5K616CKDL6165L6M626ALBM616BLCM6167M8N626@MAN6168N;O626;N?O64770A1637819264791:2647<1=2637=1>26172D3E617EDFE6172F3G6272G3I627EIFJ6173J4K6174K5L617DKEL617CLDM6176M7N617AMBN617BMCN6177N8O627?NAO6486071648A0B26487182638:1;3648;1<2648>1@2638@1A363872:3638<2=3638?2@362883:46281E3F6281F2H6481H2I6282I3J6182J3K618EJFK6183K4L6184L5M6185M6N618ANBO6189O>P628>O?P6495061639516364961726396273639>2?3639A2B36296384629?3A46191B2C6492B4C6294B5C629CBEC649EBGC6491C2D649FCGD6291D2E629FDGE6291I2J6192K3L6193L4M6194M5N619CMDN6196N7O6198O9P619?O@P64:405164:B0C163:415263:B1C262:536462:648561:1A3B61:EAGB61:0B1C63:5B6C63:BBCC61:GBHC64:0C1D64:GCHD63:FEGF61:DLEM61:5N6O61:7O8P61:@OAP63;B2C362;@3A463;A3B462;B3C462;A4B561;0A1B61;3A4B64;4A5B64;CADB61;DAEB61;GAHB63;6B7C63;ABBC63;0D1E63;GDHE63;FFGG64;FGGH62;FHGI62;BNCO61<FIGJ61<EKFL64=@0A164=C0D164>>0@163>819364>91:263>>1?364>?1@263>92:362>739464?80<164?=0>164?:1;263?;1<263?=1>363?:2;362?=3?461?5B6C61?6B8C62?8B9C64??B@C61?@BBC61?BBCC64@<0=161@3B5C61@CBEC62A4A6B61A6A7B61AAABB61ABACB62ACADB62A2B3C63A:B=C62A=B>C62AEBFC62B3A4B62BDAEB64C;A=B62C9B:C61C>B?C61E:A;B64E=A>B313:A;B343=A>B345;A=B3259B:C315>B?C3463A4B346DAEB3474A6B3276A7B317AABB347BADB3472B3C337:B=C327=B>C347EBFC348;0>1338=1>23483B4C3284B5C328CBEC34990;134991:2339:1;3349;1=233992:3339<2=33295B6C3296B9C349?B@C329@BBC329BBCC34:>0?233:>2?332:93:432:?3A433;?1@334<?0A132<536432<839432<648531<1I2J31<2K3L34=809233=829333=B2C332=638432=@3A433=A3B432=B3C432=A4B532=0A1B32=3A4B34=4A5B34=CADB32=DAEB32=GAHB33=6B7C33=ABBC33=0D1E33=GDHE34=1F2H32=1H2I32=5N6O32>1A2B34>2A3B34>EAFB32>FAGB34>0B1C32>5B6C32>BBCC34>GBHC32>0C1D32>GCHD32>1E2F31>3L4M32>BNCO32>7O8P32>@OAP34?405234?C0D134?516233?526333?@2B332?1B4C31?4B5C31?CBEC32?EBGC32?1C2D32?FCGD31?1D2E31?FDGE31?FIGJ31?EKFL32?DLEM32?4M5N32?CMDN32?ANBO32?8O9P32??O@P34@506134@B0C233@;1<234@?1@233@@1A234@A1B233@627333@92;332@739432@=3?434@EEFF31@FEGF34@FFGH31@FHGI31@EIFK31@2J3K32@DKEL32@CLDM32@BMCN32@6N7O31@9O>P32@>O?P34A60B134A618233A819334A91:233A:1;233A=1>334A>1?233A728333A>2?331A2D3E31AEDFE34AEFFG33AEGFH32AEHFI31A2I3J32ADJEK32A3K4L32ACKDL32A4L5M32A5M6N32A6M7N32AAMBN31A7N9O32A@NAO31B2E3F34B2F3H34BDFEG32BDGEI32B2H3I32B3I4K31BDIEJ32BCJDK32B4K5L32B5L6M31B6L7M32BBLCM31B7M8N32B@MAN31B9N;O32B;N@O32C2B3D32C8B9C31C?B@C32CEBFD31C3E4F31CDEEF34C3F5G33C3G4H32C4G5K32C3H4I32CCHDJ31C5I6L31C6K7L32CBKCL31C7L8M32C@LBM31C8M;N32C;M@N34D6A7B32DAABB31D3C4E31DDCEE31D4E6F31DCEDF34D5F6H34DCFDH31D5H6I31D6I7K32DBICK32DAJBL31D7K8L32D?KAL31D8L;M32D;L<M31D<L=M32D=L@M34E3A6B34EBAEB31E3B5C32E5B6C34E6B7C32E7B8C31E@BAC32EABBC32EBBEC31E4C6E31E6C7E31EACBD32EBCCD31ECCDE32EADBE31EBDCG31E6E8F34E@EAF31EAEBF31E6F7G34EAFBG32E6G7H32EAGBJ33EBGCH34E6H8I31E@HAJ32EBHCI32E7I8J31E=I@K31E7J9K31E;J=L32E@JAK31E8K;L31E=K?L32F7C9D31F?CAE31F7D8E32F8D9J32F9E:H33F:E;H32F=E?F31F?E@F31F7F8G33F;F<G34F<FAG32F7G8H34F;G<H32F<G@H33F@GAH34F9H:I32F:H<I31F<H@I31F9I=J31F9J;K31G:A;B32G=A>B34G9B:D32G>B?D32G9D:E33G:D=E32G=D>E31G>D?E33G;E=F31H;A<C32H<A=C31H:B;C32H=B>D34H:C=D')
  local far=stamp(4,'420;4<544095:6430:5<6420<5=642096;741192:342193:5411:3;4421;3<4441<3=4421:4;5421<4=5411=4>8421;6<8411<6=941197;841198:9421:8;9441;8<942199::41291:24228293412:2;3442;2<3412<2=3412=3>4412>4?544205184221526422>5?8422=8>9422899:412:9;:442;9<:412<9=:4129::;413:1;2423;1<2443<1=2413=2>3413>3?44430415413?4@64232536423?6@84231728413>8?9413=9>:413::;;423;:<;414>2?3414?3@44241425414>9?:424<:=;414=:>;44590:1435:0;1415=1>2415?8@94459;:<435:;;<447041542714254470718448051742815274298293429899:1238293123899:1440417124253612514261450718125172814790:1137:0;1127?3@4117=:>;1479;:<137:;;<118<1>2128>2?3128?8@9128>9?:129:1;2149;1<2129=2>3129>3?414904151291427119?4@6129?6@8129>8?9129=9>:129::;;149;:<;119<:=;12:91:212:829311::2;314:;2<312:<2=311:=3>411:>4?514:051812:>5?812:=8>912:899:11::9;:14:;9<:12:<9=:12:9::;11;92:312;93:511;:3<414;<3=412;:4=511;=4>813;;5<611;<5=611;97;811;<7=911;98:912;:8;914;;8<912;99::14<95:613<:5;612<96;714<;6<811<<6=75405284540435454074855404759540778:540587:5214465528223352892:3528293:52899::549506152960735192132529315253951635395365519719352991:251912235193243519334452942535294355519:2;35291325519233453963745497384519839451993:4529:3;5529243552934455496476529749552994:55490517539153653935565495567539759653995;6549;5<752916375393647549465852966775497689539869752996;7519173954937485395769539596;5496778549879851997;9529385953968795298899529192:519394:529495;529697<519799;529:9;:5192:3;5293:4;5299::;5495;6<52;405154;7;8<241628324143542416374241778:241597:22252632227385222446522247592225879223536421:213222:91:221:122321::2;322:192:22::9;:21:2:3;22:9::;22;607123;051723;;5<723;5;6<22<405122<:3;424<182924<7;8<22=506124=314221=819221=223321=92:324=132422=142521=:7;922=293:22=99::24=3:4;21=8:9;21=6;7<21>418221>324322>829321>233421>93:421>:4;721>152822>283922>98:921>394:22>899:21>4:8;21?425322?528321?334421?839521?243521?94:522?253822?95:822?374922?889921?495:22?598:21@436722@638421@344621@648721@859622@364722@869822@475821@577822@778921@486922@6879640597:6305:7;611293:621395:611799:62199::6113:4;6214:5=6117:8;6218:9;6213;4<6315;6<6216;8<6418;9<6413<4=6115<8>622283962298:9612192:612:9;:6122:3;6129::;6422;3<6429;:<6122<3=6128<9=6229<:=6123=5>6228=9>6124>5?6225>8?6131:2;613::;<6231;2<6431<2=643:<;=6132=3>6139=:>6133>4?6238>9?6134?6@6236?7@64430416447091624415262471926240;1<6141=2>614:=;>6142>3?6149>:?6143?4@6247?8@6148?9@645203164590:1625213263531426253243645091:645;9<:6350:1;635;:<;6250<1=646;;<<616;<<=647405164770816273152629283962998:9323283932398:93457081325718232621323363142326415232632433360;1<3260<1=3278192327091;327;9<;317;<<=348205134870:13283152348;;<<3181=2>318:=;>3282>3?3289>:?3283?4@3184?5@3288?9@3291:2;329::;;3491;2<349:;;<3191<2=319:<;=3292=3>3299=:>3193>4?3298>9?3195?6@3296?8@32:283932:98:932:192:32::9;:31:2:3;31:9::;34:2;3<34:9;:<31:2<3=31:3<4=32:9<:=31:3=4>32:7=9>31:4>5?32:5>8?31;293:32;395:31;799:32;99::31;3:4;32;4:5=31;7:8;32;8:9;32;3;4<33;5;6<32;6;8<34;8;9<31;5<9=31;4=7>34<597:33<5:7;')
  if ring then
    -- The repeated 3x2 leaf strip has no distinct trunk at its base. Use
    -- the same compiled Safari crown and fork as the interior of the map.
    -- A separate border record keeps the original crown fits unchanged.
    -- Stagger one row outside the posted paths and preserve the two near LODs.
    for z=0,H-1 do for x=0,W-1 do
      local c=at(x,z)
      if c and ring.cells[z*W+x+1] then
        local rx,rz=x+input.originX,z+input.originY
        local dx,dz=math.max(-rx,0,rx-ring.w+1),math.max(-rz,0,rz-ring.h+1)
        local d=math.max(dx,dz)
        local u=dx>dz and rz or rx
        if (d==4 and u%8==1 or d==6 and u%8==5) and math.min(dx,dz)<d-1 then
          context.trees[#context.trees+1]={x=x+.5,y=c.hgt,z=z+.5,near=near,far=far}
        end
      end
    end end
    return true
  end

  local smallNear,smallFar
  if seenPondTree then
    smallNear=stamp(1,'369607236990:2399627339992:33993344399<3=43490719349?7@9389091;389?9@;3191<2=319><?=3195?6@319:?;@36:709239:729339:243539:=4>539:152639:>5?631:2=3>31:==>>31:3>4?31:<>=?38:6?7@38:9?:@39;435439;;3<431;1;2<31;>;?<31;4>5?31;;><?31;7?9@39<537439<93;439<344539<<4=539<253639<=5>639<162739<>6?738<172938<>7?931<192;31<>9?;31<2<3=31<=<>=38<3=4>38<<==>31<5>6?31<:>;?39=739439=446539=:4<539=354639=<5=639=263739==6>738=273938==7>931=293<31==9><31=3<4=31=<<==38=4=6>38=:=<>31=6>:?39>64:539>456639>:5<639>364739><6=738>374938><7=931>394<31><9=<31>4;5=31>;;<=31>5<7=31>9<;=31>6=:>39?65:639?466734?66:739?:6<738?475934?577834?97;838?;7<938?586:34?687934?98:938?:8;:31?495;38?697;38?99:;31?;9<;31?5:6<31?::;<31?6;:<31?7<9=34@779938@799;6407799680799;69165:6691466764166:7691:6<76814759641577864197;8681;7<9681586:641687964198:9681:8;:611495;681697;68199:;611;9<;6115:6<611::;<6116;:<6117<9=69264:56924566692:5<66923647692<6=76823749682<7=9612394<612<9=<6124;5=612;;<=6125<7=6129<;=6126=:>69373946934465693:4<56933546693<5=66932637693=6>76832739683=7>9613293<613=9><6133<4=613<<==6834=6>683:=<>6136>:?694537469493;46943445694<4=56942536694=5>66941627694>6?76841729684>7?9614192;614>9?;6142<3=614=<>=6843=4>684<==>6145>6?614:>;?6954354695;3<46151;2<615>;?<6154>5?615;><?6157?9@666709269672936962435696=4>56961526696>5?66162=3>616==>>6163>4?616<>=?6866?7@6869?:@667607266790:2697627369792:36973344697<3=46470719647?7@9687091;687?9@;6171<2=617><?=6175?6@617:?;@1690627169092:1992637199293:19933441993<4=14970911497?9@18990;11899?;@119<1=2119<>=?119?5@6119?:@;16:072919:273919:425319:4=5>19:516219:5>6?11:=2>311:==>>11:>3?411:><?=18:?6@718:?9@:19;344519;3;4<11;;1<211;;><?11;>4?511;>;?<11;?7@919<354719<394;19<435419<4<5=19<526319<5=6>19<617219<6>7?18<719218<7>9?11<91;211<9>;?11<<2=311<<==>18<=3>418<=<>=11<>5?611<>:?;19=374919=445619=4:5<19=536419=5<6=19=627319=6=7>18=729318=7=9>11=92<311=9=<>11=<3=411=<<==18==4>618==:><11=>6?:19>465:19>546619>5:6<19>637419>6<7=18>739418>7<9=11>93<411>9<<=11>;4=511>;;=<11><5=711><9=;11>=6>:19?566:19?647614?667:19?6:7<18?749514?758714?798;18?7;9<18?85:614?869714?899:18?8::;11?94;518?96;718?99;:11?9;;<11?:5<611?::<;11?;6<:11?<7=914@779918@97;9440779948097;9491566:4916476441667:4916:7<48174954417587441798;4817;9<48185:64418697441899:4818::;41194;548196;748199;:4119;;<411:5<6411::<;411;6<:411<7=9492465:49254664925:6<49263744926<7=48273944827<9=41293<44129<<=412;4=5412;;=<412<5=7412<9=;412=6>:493374949344564934:5<49353644935<6=49362734936=7>48372934837=9>41392<34139=<>413<3=4413<<==483=4>6483=:><413>6?:4943547494394;49443544944<5=49452634945=6>49461724946>7?48471924847>9?41491;24149>;?414<2=3414<==>484=3>4484=<>=414>5?6414>:?;49534454953;4<415;1<2415;><?415>4?5415>;?<415?7@94660729496273949642534964=5>49651624965>6?416=2>3416==>>416>3?4416><?=486?6@7486?9@:4670627467092:4972637497293:49733444973<4=44770914477?9@48790;14879?;@417<1=2417<>=?417?5@6417?:@;28;071921;142521;1;2<21;415221;4>5?28;709128;7?9@21;;1<221;;><?21;>4?521;>;?<28;?7@921<152721<192;21<233421<2<3=21<324321<3=4>21<517221<5>7?21<91;221<9>;?21<<2=321<<==>21<=3>421<=<>=21<>5?721<>9?;21=172921=243621=2:3<21=334421=3<4=21=426321=4=6>21=719221=7>9?21=:2<321=:=<>21=<3=421=<<==21==4>621==:><21=>7?921>263:28>344628>3:4<28>435528>4;5=28>536428>5<6=21>62:321>6=:>28>:3<428>:<<=28>;4=528>;;=<28><5=628><:=;21>=6>:21?365:21?457621?4:7;21?54;521?566721?596:21?5;;<21?63:421?6<:=21?95<621?9:<;21?:6=721?:9=:21?;7=921@577928@667728@697:21@759729@779921@799;28@96:721@97;928@99::56067:95607697560799:59337695934577593497;59354;55935;;<593739459375<65937:<;5937<9=59396<759399<:593:7=9594263:5943447594394<59443555944;5=59453745945<7=59462:35946=:>59493<45949<<=594;4=5594;;=<594<5=7594<9=;594=6>:595162:59524365952:3<59533445953<4=59542635954=6>59561:25956>:?595:2<3595:=<>595<3=4595<<==595=4>6595=:><595>6?:59614265961:2<59623345962<3=59632435963=4>59641625964>6?596:1<2596:><?596<2=3596<==>596=3>4596=<>=596>4?6596>:?<547071954770915477?9@547?7@9',true)
    smallFar=stamp(4,'39300113933041394103134401223942132344314231402143841223314224331413243842334314334469010316400122690213264031426100214680122361022436101324680233461033446910011691304119300111930314194011314410221941223144132411420411842132114223411431421843243114334449001134401022490122344013244102041480213241022344103142480324341033444910011491031421400222840213214032421412332842031214214228423342143041284324321433445900143590103159013345410011541031454130415413344',true)
  end
  -- flixtkc hedge-bar 2d3f3e1. Only the 756 bush uses these native addresses.
  -- Keep the separate 671 tree at the pond lip and the original gate exclusions.
  local bushNear,bushFar
  if seenBush then
    local u,v,r,b=atlas.underRect(756)
    local pixels={}
    for i,ix in ipairs({21,22,39,53,58,71,72,84,86,89,91,101,106,115,124,130,132,134,141,148,149,155,164,166,169,179,181,186,188,195,196,197,199,200,203,204,212,213,214,217,218,219,230,231,232,233}) do
      pixels[i]={u+(ix%16+.5)*(r-u)/16,v+(floor(ix/16)+.5)*(b-v)/16}
    end
    bushNear=stamp(1,[=[3[960723[990:23R914253R9>4?53792;3<379=;><3794<5=379;<<=3\:70923W:62:33I:06193I:?6@93::1:2;3::>:?;3Y;33443Y;<3=43L;15263L;>5?63=;192:3=;>9?:35;3;4<35;<;=<3L;5<6=35;6<7=35;9<:=3L;:<;=3U<43543U<;3<43S<24353S<=4>53S<16273S<>6?73F<17293F<>7?93;<2:3;3;<=:>;3F<4;5<3F<;;<<3;<7<9=3V=53;43N=34453N=<4=53M=25363M==5>63?=283:3?==8>:3?=3:4;3?=<:=;34=5;6<3?=6;7<3?=9;:<34=:;;<3O>44753O>94<53J>35463O>45563O>;5<63J><5=63J>26373O>36473O><6=73J>=6>73@>27483@><7>83>>384:3>><8=:3>>495;3>>;9<;3>>5:6;3>>::;;3>>7;9<3Q?74963Q?55763Q?95;63Q?46673Q?:6<73D?47593E?57683E?:7;83D?;7<93D?58693D?:8;93<?596:3D?69::3<?:9;:3<?6::;3H@66:96H066:96Q174966Q155766Q195;66Q146676Q1:6<76D147596E157686E1:7;86D1;7<96D158696D1:8;96<1596:6D169::6<1:9;:6<16::;6O244756O294<56J235466O245566O2;5<66J2<5=66J226376O236476O2<6=76J2=6>76@227486@2<7>86>2384:6>2<8=:6>2495;6>2;9<;6>25:6;6>2::;;6>27;9<6V353;46N334456N3<4=56J325366J3=5>66>3283:6>3=8>:6>33:4;6>3<:=;6435;6<6>36;7<6>39;:<643:;;<6U443546U4;3<46O424356O4=4>56O416276O4>6?76D417296D4>7?96842:3;684=:>;6D44;5<6D4;;<<6847<9=6V533446V5<3=46K515266K5>5?66<5192:6<5>9?:6453;4<645<;=<6K55<6=6456<7=6459<:=6K5:<;=6\670926W662:36H606196H6?6@96961:2;696>:?;6[760726[790:26Q714256Q7>4?56672;3<667=;><6674<5=667;<<=1]906271]9092:1R941521R94>5?179;2<3179;=<>179<4=5179<;=<1^:07291X:263:1I:60911I:6?9@1:::1;21:::>;?1Y;33441Y;3<4=1L;51621L;5>6?1=;91:21=;9>:?15;;3<415;;<<=1L;<5=615;<6=715;<9=:1L;<:=;1Z<34451Z<3;4<1S<42531S<4=5>1S<61721S<6>7?1F<71921F<7>9?1;<:2;31;<:=;>1F<;4<51F<;;<<1;<<7=91V=354;1T=43541T=4<5=1M=52631M=5=6>1?=82:31?=8=:>1?=:3;41?=:<;=14=;5<61?=;6<71?=;9<:14=;:<;1O>44571O>495<1J>53641O>54651O>5;6<1J>5<6=1J>62731O>63741O>6<7=1J>6=7>1C>72841C>7<8>1>>83:41>>8<:=1>>94;51>>9;;<1>>:5;61>>::;;1>>;7<91Q?47691Q?55671Q?596;1Q?64761Q?6:7<1D?74951E?75861E?7:8;1D?7;9<1D?85961D?8:9;1<?95:61D?96::1<?9::;1<?:6;:1H@669:4H0669:4Q147694Q155674Q1596;4Q164764Q16:7<4D174954E175864E17:8;4D17;9<4D185964D18:9;4<195:64D196::4<19::;4<1:6;:4O244574O2495<4J253644O254654O25;6<4J25<6=4J262734O263744O26<7=4J26=7>4@272844@27<8>4>283:44>28<:=4>294;54>29;;<4>2:5;64>2::;;4>2;7<94V3354;4N343544N34<5=4J352634J35=6>4>382:34>38=:>4>3:3;44>3:<;=443;5<64>3;6<74>3;9<:443;:<;4U434454U43;4<4O442534O44=5>4O461724O46>7?4D471924D47>9?484:2;3484:=;>4D4;4<54D4;;<<484<7=94V533444V53<4=4K551624K55>6?4<591:24<59>:?445;3<4445;<<=4K5<5=6445<6=7445<9=:4K5<:=;4[607294W6263:4H660914H66?9@496:1;2496:>;?4\706274\7092:4Q741524Q74>5?467;2<3467;=<>467<4=5467<;=<2@822332@82=3>2@8=2>32@8==>>2B9061:2A914252A91;2<2A941522A94>5?2B960:12B96?:@2A9;1<22A9;><?2A9>4?52A9>;?<2B9?6@:2<:15262<:1:2;2<:23342<:2<3=2<:32432<:3=4>2<:51622<:5>6?2<::1;22<::>;?2<:<2=32<:<==>2<:=3>42<:=<>=2<:>5?62<:>:?;29;162:29;243729;293<29;334529;3;4=29;425429;4<5>29;527329;5=7>29;61:229;6>:?29;92<329;9=<>29;;3=429;;<==29;<4>529;<;><29;=5>729;=9>;29;>6?:26<274924<355626<365726<395:24<3:5;24<446524<4;6<24<536424<5<6=26<637526<6;7=26<729426<7<9>26<93:526<9;:=24<:3;524<:;;=24<;4<626<;6=726<;9=:24<;:<<24<<5=626<<7>924<<:=;23=47<921=556622=567722=597:21=5:6;22=657622=6:7;23=749723=799<22=95:722=99:;21=:5;622=:6;722=:9;:21=::;;5\067:95\076975\0799:5W266775W2697:5W296:75W299::5V3355;5V344<55V34;<<5V353;45P3556;5V35<;=5P365;65P36:;;5P3:6;:5V3;5=;5Q417395Q424375Q4293<5Q433455Q43;4=5Q442545Q44<5>5Q452<35Q45=<>5Q471925Q47>9?5Q4;3=45Q4;<==5Q4<4>55Q4<;><5Q4=5>;5Q4>7?95K515275K5192;5J523345J52<3=5J532435J53=4>5K551725K55>7?5K591;25K59>;?5J5<2=35J5<==>5J5=3>45J5=<>=5K5>5?75K5>9?;5H6061:5G614255G61;2<5H622335H62=3>5G641525G64>5?5H660:15H66?:@5G6;1<25G6;><?5H6=2>35H6==>>5G6>4?55G6>;?<5H6?6@:]=],true,pixels)
    bushFar=stamp(4,[=[4<031434H021334Q01123481304148133444D120314D123344O110214O113244V101131;330411;333441F320311F323341S310211S313241V301131<431431H421331Q411235\011335Q101135Q110315Q113345Q13143214113324401132441031244133424431436<013346H012336Q01132681031468133446D102136D132436O101126O131426V110313;303143;333443F302133F332433S301123S331423V310313<413343H412333Q41132]=],true,pixels)
  end
  local roots={}
  local function plant(x,z)
    local base=at(floor(x),floor(z))
    roots[#roots+1]={x=x,y=base.hgt,z=z,near=near,far=far}
  end
  local function grass(x,z)
    return ({8,9,16,17})[(x%2)+2*(z%2)+1]
  end
  for z=0,H-1 do for x=0,W-1 do
    local c=at(x,z)
    local m=c.mid
    -- Six blocked map-edge extensions between paired post rows looked like
    -- buildings to the generic block pass. Keep the original sand and collision.
    if (m==219 or m==221) and not c.walkable and c.coll==7 then
      c.safariSoil=m
    elseif m==756 or m==671 then
      -- 671 is a short tree drawn over the pond lip, split across
      -- the two layers. Leave the 307 land strip at its original height.
      c.safariSoil=m==671 and 307 or grass(x,z)
      if m==671 then c.suppressDecal=true end
      -- Two blocked setbacks in West run flush with the gate posts.
      -- The regular canopy already covers them. Keep its flat soil, omit
      -- just the continuous second row of round crowns behind the logs.
      local post
      if m==756 and input.safariApron and input.mapId=='FR_SAFARI_ZONE_WEST' then
        if z==24 and x>=40 and input.safariApron[27] and input.safariApron[27][W] then
          post=at(x,z+1)
        elseif x==28 and z<=5 and input.safariApron[-1] and input.safariApron[-1][31] then
          post=at(x+1,z)
        end
      end
      if not (post and post.mid==230 and not post.walkable) then
        context.trees[#context.trees+1]={x=x+.5,y=c.hgt,z=z+.5,near=m==756 and bushNear or smallNear,far=m==756 and bushFar or smallFar}
      end
    elseif identities[m] and m>=757 then
      if m>=776 and m<=778 then
        c.safariPosts=grass(x,z)
      elseif m>=768 and m<=770 or m>=784 and m<=786 then
        -- The original grass is still here. Only the OVER crown moves.
        c.suppressDecal=true
      else
        c.safariSoil=(m>=792 and m<=794) and m or grass(x,z)
        c.suppressDecal=true
      end
      if m==758 or m==774 or m==801 then
        plant(x+.5,math.min(H-.5,z+1+6/16))
      elseif m==806 and z==0 then
        plant(x+.5,6/16)
      end
    end
  end end
  -- The two halves cut off by the roof have no visible fork. The paired
  -- 809/812 roof tiles and the 766s behind them locate the two crowns.
  if input.mapId=='FR_SAFARI_ZONE_WEST' then
    for _,x in ipairs{11,14}do plant(x+.5,.375) end
  end
  for _,p in ipairs(roots) do
    context.trees[#context.trees+1]=p
    for z=floor(p.z-.8125),floor(p.z+.8125) do
      for x=floor(p.x-1.375),floor(p.x+1.375) do
        local c=at(x,z)
        if c and c.safariSoil and c.hgt==p.y then
          c.safariShade=c.safariShade or {}
          c.safariShade[#c.safariShade+1]=p
        end
      end
    end
  end
  grid.safariCanopy={shadow=shade,count=#roots}
  return true
end
function Context:safari(at,grid)
  if self.input.mapId and self.input.mapId:match('^FR_SAFARI_ZONE_') then
    return safariCanopy(self,at,grid)
  end
end


function Context:output()
  return {pair=self.input.pair,stamps=self.stamps,trees=self.trees}
end

return M
