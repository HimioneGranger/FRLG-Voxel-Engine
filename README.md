# FRLG Voxel Engine — beta

A 3D voxel/render engine for FireRed and LeafGreen: reviewed buildings,
20 cave maps, foliage and optional mod adapters.

**Engine only:** requires a compatible Gen1Recomp Gen 3 host and your own game
data. The host, ROMs, saves and optional gameplay mods are not included.

## Beta 0.9.1 · build 3360

- The renderer now defaults to medium voxel trees. Existing tree choices stay in place.
- Updated cliffs, terraces, caves, the Indigo Plateau approach, the Power Plant, Celadon and gym roof trim.
- Updated map preparation, adjacent route streaming, camera movement and stereo rendering.
- Added the renderer side of the TM Case, including three slots, quick browsing, direct pickup and tablet alignment.

Install the FRLG_VOXEL folder in a compatible Gen 3 host's mods directory and keep your local game data. Installations with the older backpack integration keep their existing inventory controls. The new grips and complete physical backpack require a matching interaction mod and host. The Quest APK, host menus, optional gameplay mods, live window data and game assets are separate. Standard window textures remain available. First use can require map preparation. Physical headset testing of this revision is pending.

## Beta 0.9.1 · build 3347

- Round shrubs curve inward at the base across 18 maps. The Safari Zone uses the new bush shape at its original one-tile height in all four areas.
- The existing hedge runs, pond trees and open gate paths are preserved.
- Thanks to [flixtkc](https://github.com/flixtkc/FRLG-Voxel-Engine/commit/2d3f3e1940ec1968c8e4ea8d1bda505776c3c362) for the round shrub and Safari bush models.

Desktop checks covered 203 round shrubs and 133 Safari bushes. The full-detail Safari mesh has more triangles than in 3346. Quest performance testing is pending.

Install the FRLG_VOXEL folder from the ZIP in a compatible Gen 3 host's mods directory. Keep your existing game data. The renderer will refresh affected map caches. The Quest APK and weather mod are distributed separately.

## Beta 0.9.1 · build 3346

- Forests use new tree meshes and share more geometry between trees. The Safari Zone gets its own canopy, pond edges and distant scenery.
- Connected routes can prepare nearby terrain while you walk. Safari crossings now keep the path open between the posts.
- Water continues under Nugget Bridge. Raised docks, hedges and ledges have updated edges.
- VR rendering skips more offscreen equipment and redundant map redraws on compatible hosts.

Install the FRLG_VOXEL folder from the release ZIP in your host's mods directory. Keep your existing game data. Initial preparation and gate transitions can still pause briefly. The standalone renderer requires a compatible Gen 3 host. Quest controls, gameplay mods and weather are distributed separately.

Beta 0.9.1 updates Route 4 cliff tiers and corners, reuses flipped cliff art on matching north-facing walls, raises Nugget Bridge to meet its stairs, and adjusts the two pond surfaces beside Bill's house. It also fixes the belt-switch recall and send-out sequence.

Beta 9 brings the reviewed FireRed interior models, walls, ceilings, furniture, stairs and room-specific details into the engine. Trainer Tower floors 4F through 8F use the matching singles, doubles or knockout course. The Union Room includes the approved angled corner stripes and repaired floor edges.

**Beta 8** adds the approved round shrubs, Saffron railing cleanup,
watch-refresh and memory-cleanup improvements, and send-out/roamer fixes.
It includes **Trees: Cards / Voxel / Voxel Low Res** and the beta 7 controls and
item adapters. Thanks to [flixtkc](https://github.com/flixtkc) for the original
trees in [PR #1](https://github.com/HimioneGranger/FRLG-Voxel-Engine/pull/1).
See the [change notes](docs/CHANGELOG.md) for details and limits.

## What has been overhauled

- **Buildings:** shaped roofs, trim and complete side/rear walls.
- **Caves:** shelves, walls, stairs and ladders across Mt. Moon, Rock Tunnel,
  Seafoam, Victory Road, Cerulean Cave and more.
- **Water:** native animation and Seafoam waterfall drops.
- **Foliage:** native-art canopies, near/far geometry, grass and upright flowers.

### Buildings

![Reviewed Saffron building roofs and exteriors](docs/screenshots/buildings.png)

### Mt. Moon B2F

![Mt. Moon B2F rendered by the beta engine](docs/screenshots/mt-moon.png)

### Seafoam Islands B3F

![Seafoam B3F shelves, water and waterfall elevation](docs/screenshots/seafoam.png)

Development previews; Mt. Moon B2F retains a polish note. These images do not
establish headset performance.

## Install and try the trees

1. Use a compatible Gen 3 host and your own game data.
2. Download the ZIP from **Releases**.
3. Extract **only `FRLG_VOXEL`** into the host's mods folder, replacing the old
   engine folder. No separate compatibility mod is required.
4. Under **OUTDOOR LOOK**, choose **Trees: Cards / Voxel / Voxel Low Res**.
   Cards keeps flat trees. Voxel uses detailed 3D trees. Voxel Low Res uses
   coarser 3D trees for slower systems. The default remains Cards.
   The two voxel modes switch immediately; switching to/from Cards rebuilds
   nearby maps.

Keep your saves. Remove beta 1's old `VRITK_FRLG_HOST` folder if present.
Changed geometry may prepare once; compatible completed caches are reused.

Reference engine baseline: FireRed lab 3297 with the reviewed FireRed interior compiler output, engine 0.3.33/mod API 2/LÖVE, with OpenXR on
Quest. Preparation and controls need matching host services. This ZIP does not
update the host, install the custom title/Oak mod or supply a Steam Frame launcher.
The separate Windows PCVR host trial is not bundled in this engine ZIP.

The lab's embedded Gen 5 provider is omitted. Beta 4's external-provider
adapter remains; without a compatible provider/pack, native battle art is used.

## Optional mod compatibility

**Mods are supplied separately.** These are reviewed lab versions; other
versions and combinations remain unverified.

| Mod / integration | Included adapter scope |
| --- | --- |
| VRITK 0.3.1-gen-compat.1 | Discovery, hands/backpack and interactions; use the lookup updater |
| Wilds of Hoenn 1.10.1 | Pokémon, followers, nearby population refresh and ambient birds |
| Untamed Advanced / FRLG overworld mons | Requires its separate Overworld Mons provider |
| Lightweight Weather & Skies 1.2.0 (lab build) | Weather/rendering hooks; earlier TWS paths retained |
| FRLG Catch 0.4.0-lab8.2 | Capture adapters and discovery; use the lookup updater |
| Kanto Gear 3.4.0 | Belt/party/naming adapters and discovery; use the lookup updater |
| Portal MR | Optional mixed-reality rendering link |
| FRLG RTC / Emerald Clock bridge | Clock integration hooks |

Earlier Wilds 1.5.0/1.7.1 adapter paths are retained.

For the pinned VRITK, Catch and Gear versions, close the game and run this
from its folder after installing the engine:

```sh
python mods/FRLG_VOXEL/tools/update_consumer_lookups.py --mods-dir mods --apply
```

Requires Python 3. Omit `--apply` for a dry run. The updater verifies supported
files and keeps backups; absent or unknown mods are untouched.
[Details](docs/CONSUMER_UPDATES.md).

The renderer works without optional mods. Dense forests and cold loads can
still hitch. See [host requirements and testing limits](docs/TECHNICAL_NOTES.md).

## Working on foliage

Start in `FRLG_VOXEL/lib/mesh/FrlgGeneralFoliage.lua`, `FrlgFoliageCompiler.lua`
and `FrlgTreeModels.lua`. Preserve native leaf groups, placement, buildings and
caves. Include multi-angle near/far comparisons. Never submit ROMs or saves.

## License

Private, noncommercial beta use under [LICENSE.txt](LICENSE.txt). Public
releases of beta-derived forks require **HimioneGranger's explicit written
permission**, subject to GitHub-required viewing/forking and third-party rights.
This is source-available beta code. The engine's original code will become
open source at full release, under the license named then.
See [third-party notices](THIRD_PARTY_NOTICES.md).
