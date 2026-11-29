-- FRLG_VOXEL / interiors team: props/Seat.lua -- chairs, stools, sofas,
-- benches and armchairs (wave 1, 2026-10-01; scout INVENTORY "Seats").
--
-- Today every seat is flat floor art. This type turns the walkable seat
-- cells into LOW pieces the player still walks through (user default,
-- scout Q2): a seat block SEAT_H high and, where the art shows one, a thin
-- back BACK_H high on the side the art draws it. Built with the shared
-- Relief builder (method after pokeemerald-3Ds-dualscreen, ZallaxDev, MIT;
-- licence text in Relief.lua): every texel is the room's own ROM art read
-- through the atlas, front rows on the front, top rows on the lid.
--
-- Cells are found by METATILE (pair + mid), not by behaviour: FRLG's
-- 0x30-0x33 "impassable east / west / north / south" bytes sit on the seat
-- AND on the floor cell beyond its back (Fan Clubs, Condos), and many chairs
-- carry no behaviour at all. The catalogue below was built offline from the
-- 263-map census (seat mids reviewed by eye on contact sheets; x extents
-- measured against the neighbouring floor tile). Each entry is the side of
-- the back ("w", "e", "n") or "-" (stool / no back) and the art's x extent
-- in pixels {l, r}; a 4th field true marks a sofa / armchair part that
-- joins its neighbours (single chairs side by side stay separate).
-- Sofas: cells of one sofa (same back side, adjacent along the back) are
-- built as ONE piece when every cell of the run was granted to this type.
-- The cell's ground becomes the plain floor of a walkable neighbour (the
-- rug / floor round the seat), so no seat picture stays flat underneath.
-- No debug / package / io (mod sandbox); state lives on ts only.
local V = ...
local _ = V
-- Generated family configuration is room/art gated; never mutate shared T defaults.
local mansionChair={
  seatHeight=.28,backHeight=.55,backThickness=3/16,closedUnderside=true,
  nativeSeatDepth=.5,
  projection={mids={752,753,858,859},mirroredMids={753,859},
    framePigment={2.5,10.5},backRect={1,1,4,7},apronRect={4,11,11,12},
    legPigment={2.5,14.5},sidePigment={6.5,11.5},seatThickness=.09,legWidth=.08}
}
local function profile(ctx)
 if ctx.pair=="building__rom_082d4f2c" and (ctx.mapId or ""):match("^FR_POKEMON_MANSION_") then
   local key=ctx.mapId=="FR_POKEMON_MANSION_B1F" and 646 or 644
   if not ctx._mansionChair then
     local p={};for k,v in pairs(mansionChair)do p[k]=v end
     p.groundMid=key;ctx._mansionChair=p
   end
   return ctx._mansionChair
 end
 local req=(ctx.env and ctx.env.require)or(V and V.require)
 if not req then return nil end
 local ok,m=pcall(req,"mesh/interiors/props/InteriorFurnitureProfile")
 if not ok or not m then return nil end
 return m.get(ctx,"Seat")
end
local function param(ctx,key,fallback)local p=profile(ctx);if p and p[key]~=nil then return p[key]end;return fallback end
local function nativeChair(p,mid)
 for _,id in ipairs(p and p.projection and p.projection.mids or{})do if id==mid then return true end end
 return false
end
local function piece(ctx,R,spec)
 local p=profile(ctx)
 if p then
  local req=(ctx.env and ctx.env.require)or(V and V.require)
  local H=req("mesh/interiors/props/FurnitureForm")
  local cell=ctx:at(math.floor(spec.x0),math.floor(spec.z0))
  if cell and nativeChair(p,cell.mid) then spec.nativeSeat={x=cell.x,y=cell.y,mid=cell.mid} end
  if cell and cell.mid==663 and ctx.mapId=='FR_PLAYERS_HOUSE_2F' then spec.nativeStool={x=cell.x,y=cell.y,mid=cell.mid} end
  if cell and p.projection and p.projection.upstairsStool then
   for _,mid in ipairs(p.projection.upstairsStool.mids or{})do if cell.mid==mid then spec.nativeStool={x=cell.x,y=cell.y,mid=cell.mid}end end
  end
  if cell and p.projection and p.projection.nativeSofa then
   local sofa=p.projection.nativeSofa
   if cell.x==sofa.sourceOrigin[1] and cell.y==sofa.sourceOrigin[2] then spec.nativeSofa=true end
  end
  return H.piece(ctx,R,spec,p)
 end
 return R.piece(ctx,spec)
end


local T = {
  id = "Seat", version = "seat 0.1 (2026-10-01)",
  walkable = true,       -- seats are decoration on walkable cells (scout Q2)
  maxWalkH = 0.56,       -- G4: the highest piece over the floor (cells)
  walls = false,
  heightAt = false,
  supersedes = {},
  budget = 800,          -- hero rooms: Fan Clubs / Silph 1F / Game Corner (see RESULTS.md)
  sourceMids = nil,
  stretchedAllowed = 0,
  windingExempt = 0,
}

-- user defaults (scout PLAN Q2), one constant each
T.SEAT_H = 0.28          -- seat top over the floor (cells; 0.45 m)
T.BACK_H = 0.55          -- back top over the floor (cells; 0.88 m; G4 limit 0.56 incl. over-art lift)
T.FLAT = false           -- true: keep every seat flat (no claim, today's look)
local PXC = 1 / 16
local BACK_T = 3         -- back thickness (px)
local TOP, FOOT = 1, 15  -- art rows (px) of a seat's back edge and foot inside its cell
local MIN_IN = 1         -- px: the least inset from a cell edge
local WALL_IN = 2        -- px: the least inset from a wall / off-map side
local OVERLAP = 1        -- px: the seat block reaches into its back
local RECESS = 1 / 64    -- cells: the seat's other faces stay inside the back's planes (G6 > 0.004)

-- pair -> mid -> { back, l, r }
local W, E, N, S0 = "w", "e", "n", "-"
local CAT = {
  building__rom_082d4c2c = { [294] = { W, 0, 12 }, [295] = { E, 4, 16 }, [371] = { W, 2, 14 },
    [661] = { S0, 1, 15 }, [669] = { S0, 1, 15 } },
  building__rom_082d4cec = { [682] = { S0, 2, 14 }, [683] = { S0, 2, 14 }, [690] = { S0, 2, 14 },
    [691] = { S0, 2, 14 }, [698] = { S0, 2, 14 }, [699] = { S0, 2, 14 },
    [783] = { E, 1, 15, true }, [791] = { E, 1, 15, true } },
  building__rom_082d4e24 = { [359] = { E, 2, 14 }, [367] = { W, 2, 14 } },
  building__rom_082d4e6c = { [734] = { S0, 2, 14 }, [790] = { W, 1, 15 } },
  building__rom_082d4ecc = { [739] = { S0, 2, 14 }, [740] = { S0, 2, 14 }, [794] = { S0, 2, 14 },
    [902] = { S0, 2, 14 }, [837] = { S0, 1, 15 }, [842] = { S0, 1, 15 },
    [808] = { N, 1, 16, true }, [809] = { N, 0, 16, true }, [810] = { N, 0, 15, true },
    [866] = { E, 1, 15, true }, [874] = { E, 1, 15, true }, [867] = { W, 1, 15, true }, [875] = { W, 1, 15, true } },
  building__rom_082d4f14 = { [672] = { S0, 1, 15 }, [706] = { S0, 1, 15 }, [735] = { W, 2, 14 },
    [739] = { E, 2, 14 } },
  building__rom_082d4f2c = { [752] = { W, 1, 12 }, [753] = { E, 4, 15 }, [858] = { W, 1, 12 },
    [859] = { E, 4, 15 } },
  building__rom_082d4f44 = { [696] = { W, 1, 15, true }, [704] = { W, 1, 15, true }, [713] = { N, 2, 14 },
    [741] = { N, 2, 14 }, [717] = { E, 1, 12 }, [718] = { E, 4, 15 } },
  building__rom_082d4f5c = { [648] = { S0, 1, 15 } },
  building__rom_082d4f74 = { [704] = { W, 1, 15, true }, [712] = { W, 1, 15, true }, [705] = { E, 1, 15, true },
    [713] = { E, 1, 15, true }, [714] = { N, 1, 16, true }, [715] = { N, 0, 15, true } },
  building__rom_082d4f8c = { [692] = { S0, 2, 14 }, [715] = { E, 1, 15, true }, [772] = { E, 1, 15, true },
    [723] = { E, 1, 15, true }, [736] = { N, 1, 16, true }, [737] = { N, 0, 16, true }, [738] = { N, 0, 15, true } },
  building__rom_082d4fa4 = { [666] = { W, 1, 12 }, [675] = { W, 4, 15 } },
  general__rom_082d4d94 = { [771] = { E, 4, 15 }, [820] = { E, 4, 15 }, [780] = { N, 1, 15 } },
  house = { [75] = { W, 1, 12 }, [78] = { E, 4, 15 }, [359] = { E, 2, 14 }, [367] = { W, 2, 14 },
    [742] = { W, 1, 12 }, [743] = { E, 4, 15 } },
  network = { [679] = { E, 1, 15, true }, [687] = { E, 1, 15, true }, [757] = { S0, 1, 15 }, [765] = { S0, 1, 15 } },
  oak_lab = { [714] = { S0, 1, 15 }, [715] = { S0, 2, 14 }, [722] = { S0, 1, 15 }, [728] = { S0, 1, 15 },
    [760] = { S0, 2, 14 }, [780] = { S0, 2, 14 }, [784] = { S0, 2, 14 },
    [734] = { W, 1, 15, true }, [742] = { W, 1, 15, true }, [739] = { E, 1, 15, true }, [747] = { E, 1, 15, true } },
  player_house = { [75] = { W, 1, 12 }, [78] = { E, 4, 15 }, [198] = { W, 1, 12 }, [199] = { E, 4, 15 },
    [294] = { W, 1, 12 }, [295] = { E, 4, 15 }, [656] = { S0, 1, 15 }, [663] = { S0, 1, 15 } },
}
T.CATALOGUE = CAT -- (tests)

-- Additional native chairs must come from a complete room/art-gated profile.
-- Never widen the shared tileset catalogue for one newly reviewed room.
local function catalogue(ctx, pair)
  local P = CAT[pair]
  if ctx and (ctx.mapId=="FR_SILPH_CO_3F" or (ctx.mapId:match("^FR_SILPH_CO_[4-9]F$") or ctx.mapId=="FR_SILPH_CO_10F" or ctx.mapId=="FR_SILPH_CO_11F")) and pair=="building__rom_082d4ecc" then
    if not ctx.silphSeatCatalogue then
      local entries={}
      for mid,spec in pairs(P) do entries[mid]=spec end
      entries[786]=entries[902]
      ctx.silphSeatCatalogue=entries
    end
    return ctx.silphSeatCatalogue
  end
  local p = ctx and profile(ctx)
  if not p or not p.extraSeats then return P end
  local cached = ctx._furnitureSeatCatalogue
  if cached and cached.profile == p and cached.pair == pair then return cached.entries end
  local entries = {}
  for mid, spec in pairs(P or {}) do entries[mid] = spec end
  for _, spec in ipairs(p.extraSeats) do
    entries[spec.mid] = { spec.back, spec.leftPx, spec.rightPx }
  end
  ctx._furnitureSeatCatalogue = { profile = p, pair = pair, entries = entries }
  return entries
end
local function entry(pair, c, ctx)
  local P = catalogue(ctx, pair)
  return P and c and P[c.mid] or nil
end
T.entry = entry

function T.applies(ctx, idx)
  local P = catalogue(ctx, idx.pair)
  if not P or T.FLAT then return false end
  for mid in pairs(P) do if idx.byMid[mid] then return true end end
  return false
end

-- PURE: the walkable, role-free seat cells, row-major
function T.match(ctx, idx)
 if V.require("mesh/interiors/props/GameCornerStools").admitted(ctx)then return{}end
 if V.require("mesh/interiors/props/Department1Furniture").admitted(ctx)then return{}end
 if V.require("mesh/interiors/props/Department3Furniture").admitted(ctx)then return{}end
 if V.require("mesh/interiors/props/Department4Furniture").admitted(ctx)then return{}end

 if V.require("mesh/interiors/props/CinnabarLabFixtures").admitted(ctx)then return{}end
 if ctx.mapId=="FR_CELADON_CITY_CONDOMINIUMS_ROOF_ROOM"or ctx.mapId=="FR_VIRIDIAN_CITY_SCHOOL"then local m=ctx.env.require("mesh/interiors/props/InteriorFurnitureProfile");if m.get(ctx,"Table")then return{}end end
  local P = catalogue(ctx, idx.pair)
  local out = {}
  if not P then return out end
  local mids = {}
  for mid in pairs(P) do mids[#mids + 1] = mid end
  table.sort(mids)
  for _, mid in ipairs(mids) do
    for _, c in ipairs(idx.byMid[mid] or {}) do
      -- (a seat on the room's south void edge is left flat: the core's south
      -- wall pass casts from that cell's centre and would meet the piece)
      local s = ctx:at(c.x, c.y + 1)
      if c.walkable and c.role == nil and s ~= nil then out[#out + 1] = c end
    end
  end
  table.sort(out, function(a, b) if a.y ~= b.y then return a.y < b.y end return a.x < b.x end)
  return out
end

-- the plain ground under a seat: a walkable, role-free, non-seat neighbour (S, W, E, N)
local function groundOf(ctx, c)
  for _, o in ipairs({ { 0, 1 }, { -1, 0 }, { 1, 0 }, { 0, -1 } }) do
    local q = ctx:at(c.x + o[1], c.y + o[2])
    if q and q.walkable and q.role == nil and q.mid and not entry(ctx.pair, q, ctx) and (q.hgt or 0) == (c.hgt or 0) then
      return q.mid
    end
  end
  return nil
end

function T.classify(ctx, cells, ts)
  local p=profile(ctx)
  if p and p.fanClubSeats then
    -- Exact admitted OVER fragments are now the physical north sofa back.
    for _,x in ipairs{5,6}do local c=ctx:at(x,3);if c then ctx:set(c,"suppressDecal",true)end end
  end
  for _, c in ipairs(cells) do
    ctx:claim(c.x, c.y, p and p.fanClubSeats and 675 or nativeChair(profile(ctx),c.mid) and param(ctx,"groundMid",ctx.floorMid) or groundOf(ctx, c), param(ctx,"seatHeight",T.SEAT_H))
  end
end

-- runs: a sofa = sofa-marked cells with the same back side, adjacent along the back
-- (w / e: down a column; n: along a row), every cell granted, same ground
local function runs(ctx, ts)
  local used, out = {}, {}
  for _, c in ipairs(ts.cells) do
    if not used[c] then
      local e = entry(ctx.pair, c, ctx)
      local run = { c }
      used[c] = true
      if e and e[1] ~= S0 and e[4] then
        local dx, dy = 0, 1
        if e[1] == N then dx, dy = 1, 0 end
        local q = ctx:at(c.x + dx, c.y + dy)
        while q and ts.cellSet[q] and not used[q] and (q.hgt or 0) == (c.hgt or 0) do
          local eq = entry(ctx.pair, q, ctx)
          if not eq or eq[1] ~= e[1] or not eq[4] then break end
          run[#run + 1] = q
          used[q] = true
          q = ctx:at(q.x + dx, q.y + dy)
        end
      end
      out[#out + 1] = run
    end
  end
  return out
end

local function clampIn(l, r)
  return math.max(l, MIN_IN), math.min(r, 16 - MIN_IN)
end

-- Tile 902 projects the circular cushion across rows 0..8 and its lower
-- seam across rows 8..10. Rows 11..15 belong to the metal pedestal.
local function officeStool(ctx,cell,list,height)
  local atlas=ctx.env.underRect(cell.mid)
  local x,z,g=cell.x+.5,cell.y+.57,cell.hgt or 0
  -- Each course is given by height fraction, radius in native pixels,
  -- and one actual pigment address in the seat's metatile.
  local courses={
    {0,4.4,6,14},{.09,4.7,6,14},{.16,4.2,7,13},{.16,1.65,6,12},
    {.55,1.65,5,11},{.55,5.30,5,10},{.64,5.80,5,10},
    {.84,6,6,9},{.92,6,5,8},{.97,5.85,3,4},
    {1,5.3,4,4},{1,4.6,4,4},{1,0,7,4}
  }
  for j=2,#courses do
    local lo,hi=courses[j-1],courses[j]
    local u=atlas[1]+(hi[3]+.5)/16*(atlas[3]-atlas[1])
    local v=atlas[2]+(hi[4]+.5)/16*(atlas[4]-atlas[2])
    local rise=(hi[1]-lo[1])*height
    local up=(lo[2]-hi[2])/16
    local length=math.sqrt(rise*rise+up*up)
    for i=0,15 do
      local a,b=i*math.pi/8,(i+1)*math.pi/8
      local ca,sa,cb,sb=math.cos(a)/16,math.sin(a)/16,math.cos(b)/16,math.sin(b)/16
      local function contour(radius,c,sn)
        if radius<4.8 then return radius*c,radius*sn end
        local scale=((16*c)^4+(16*sn)^4)^(-.10)
        return radius*c*scale,radius*sn*scale
      end
      local ax,az=contour(lo[2],ca,sa)
      local bx,bz=contour(hi[2],ca,sa)
      local cx,cz=contour(hi[2],cb,sb)
      local dx,dz=contour(lo[2],cb,sb)
      ctx:quadV(list,x+ax,g+lo[1]*height,z+az,u,v,
        x+bx,g+hi[1]*height,z+bz,u,v,
        x+cx,g+hi[1]*height,z+cz,u,v,
        x+dx,g+lo[1]*height,z+dz,u,v,
        math.cos((a+b)/2)*rise/length,up/length,math.sin((a+b)/2)*rise/length)
    end
  end
end

function T.props(ctx, ts)
  if ctx.mapId=="FR_SILPH_CO_11F" and ctx.pair=="building__rom_082d4ecc" then return end
  local p=profile(ctx)
  if p and p.condoSeats then return ctx.env.require("mesh/interiors/props/CondoSeats").emit(ctx,ts,p)end
  if p and p.fanClubSeats then return ctx.env.require("mesh/interiors/props/FanClubSeats").emit(ctx,ts,p)end
  local R = ts.lib.Relief
  -- under art only: no catalogue seat has over art, and Relief's over lift
  -- (0.003) sits inside the G6 z-fight band (request in RESULTS.md)
  local under, over = ctx:buffer("opaque"), nil
  local sh, bh = param(ctx,"seatHeight",T.SEAT_H), param(ctx,"backHeight",T.BACK_H)
  local bt = param(ctx,"backThickness",BACK_T * PXC)
  local seatRuns=runs(ctx,ts)
  if (ctx.mapId:match("^FR_SILPH_CO_[2-9]F$") or ctx.mapId=="FR_SILPH_CO_10F" or ctx.mapId=="FR_SILPH_CO_11F") and ctx.pair=="building__rom_082d4ecc" then
    local other={}
    for _,run in ipairs(seatRuns) do
      if ctx.mapId=="FR_SILPH_CO_7F" and #run==2 and run[1].x==30 and run[1].y==16 and run[1].mid==866 and run[2].mid==874 then
        local g=run[1].hgt
        local rect=ctx.env.underRect(874)
        local function pigment(u,v)
          local a=rect[1]+(u+.5)/16*(rect[3]-rect[1])
          local b=rect[2]+(v+.5)/16*(rect[4]-rect[2])
          return {a,b,a,b}
        end
        local outline,shade,blue,light=pigment(1,4),pigment(10,4),pigment(9,4),pigment(5,4)
        local function part(l,t,r,b,low,high,cap,side)
          l,r=30+l/16,30+r/16
          t,b=16+t/16,16+b/16
          local function edge(ax,az,bx,bz,nx,nz)
            ctx:quadV(under,ax,g+low,az,side[1],side[2],bx,g+low,bz,side[1],side[2],
              bx,g+high,bz,side[1],side[2],ax,g+high,az,side[1],side[2],nx,0,nz)
          end
          edge(l,b,r,b,0,1);edge(r,t,l,t,0,-1)
          edge(l,t,l,b,-1,0);edge(r,b,r,t,1,0)
          ctx:hquad(under,l,t,r,b,g+high,cap)
        end
        part(1,4,15,31,0,.20,shade,outline)
        part(1,5,12,30,.20,.36,outline,shade)
        part(2,6,11,29,.36,.38,blue,blue)
        part(3,7,10,28,.38,.39,light,blue)
        part(11,3,15,31,.20,.73,outline,shade)
        part(12,4,15,30,.73,.75,blue,blue)
        for _,z in ipairs({5,26}) do
          part(1,z,12,z+4,.21,.50,outline,shade)
          part(2,z+.5,11,z+3.5,.50,.52,blue,blue)
        end
      elseif #run==1 and (run[1].mid==902 or run[1].mid==786) then officeStool(ctx,run[1],under,sh)
      else other[#other+1]=run end
    end
    seatRuns=other
  end
  for _,run in ipairs(seatRuns) do
    local c0, c1 = run[1], run[#run]
    local e = entry(ctx.pair, c0, ctx)
    local back = e[1]
    local g = c0.hgt or 0
    -- footprint (cells)
    local x0, x1, z0, z1
    if back == N then
      local l = clampIn(e[2], e[3])
      local _, r = clampIn(entry(ctx.pair, c1, ctx)[2], entry(ctx.pair, c1, ctx)[3])
      x0, x1 = c0.x + l * PXC, c1.x + r * PXC
    else
      local l, r = clampIn(e[2], e[3])
      for _, q in ipairs(run) do
        local eq = entry(ctx.pair, q, ctx)
        local ql, qr = clampIn(eq[2], eq[3])
        if ql < l then l = ql end
        if qr > r then r = qr end
      end
      x0, x1 = c0.x + l * PXC, c0.x + r * PXC
    end
    -- beside a wall (or off-map) keep WALL_IN off the cell edge: clear of the
    -- core's synthetic wall plane (inset 0.06) by more than the z-fight band
    local function walled(x, y)
      local q = ctx:at(x, y)
      return q == nil or q.role == "wall" or q.exitFrame
    end
    local xe = (back == N) and c1.x or c0.x
    if walled(c0.x - 1, c0.y) then x0 = math.max(x0, c0.x + WALL_IN * PXC) end
    if walled(xe + 1, c1.y) then x1 = math.min(x1, xe + 1 - WALL_IN * PXC) end
    z0, z1 = c0.y + TOP * PXC, c1.y + FOOT * PXC
    local seatDepth=param(ctx,"nativeSeatDepth",nil)
    if seatDepth and #run==1 then z0=c0.y+.5-seatDepth/2;z1=z0+seatDepth end
    -- the seat reaches OVERLAP into the back, so no seat face lies in the
    -- back's inner face plane (no coincident opposite-facing pair)
    -- (and stays RECESS inside the back's other face planes, so no seat face
    -- shares a plane with a back face either way)
    local ov = OVERLAP * PXC
    local sx0, sx1, sz0, sz1 = x0, x1, z0, z1
    if back == W then sx0 = x0 + bt - ov; sz0 = z0 + RECESS; sz1 = z1 - RECESS
    elseif back == E then sx1 = x1 - bt + ov; sz0 = z0 + RECESS; sz1 = z1 - RECESS
    elseif back == N then sz0 = z0 + bt - ov; sx0 = x0 + RECESS; sx1 = x1 - RECESS end
    -- the seat block
    piece(ctx, R, { x0 = sx0, x1 = sx1, z0 = sz0, z1 = sz1, h = sh, g = g, first = sz0,
      under = under, over = over, tag = "seat" })
    -- the back
    if back == W then
      piece(ctx, R, { x0 = x0, x1 = x0 + bt, z0 = z0, z1 = z1, h = bh, g = g, first = z0,
        under = under, over = over, tag = "back" })
    elseif back == E then
      piece(ctx, R, { x0 = x1 - bt, x1 = x1, z0 = z0, z1 = z1, h = bh, g = g, first = z0,
        under = under, over = over, tag = "back" })
    elseif back == N then
      -- a thin slab along the north edge. A long couch whose back the game
      -- paints in the (solid) row above shows those rows on its front (ring
      -- art); a chair whose back is drawn inside its own cell repeats its own
      -- top rows instead (never the floor of a walkable row above)
      local above = true
      for _, q in ipairs(run) do
        local a = ctx:at(q.x, q.y - 1)
        if not a or a.walkable then above = false end
      end
      piece(ctx, R, { x0 = x0, x1 = x1, z0 = z0, z1 = z0 + bt, h = bh, g = g,
        first = above and (z0 + bt - bh) or z0, under = under, over = over, tag = "back" })
    end
  end
end

return T
