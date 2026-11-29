local V = ...
local require = assert(V and V.require, "mod-local profile loader required")
-- Native, exact-source guarded profiles. No global building-family override.
local providers={
 require("mesh/VermilionHouseProfiles"),
 require("mesh/PewterHouseProfiles"),
 require("mesh/SeviiPurpleProfiles"),
 require("mesh/SafariNorthProfiles"),
 require("mesh/ThreeIslandProfiles"),
 require("mesh/LaboratoryProfiles"),
 require("mesh/CinnabarProfiles"),
 require("mesh/UnresolvedSpecialProfiles"),
 require("mesh/SilphProfiles"),
 require("mesh/CeladonBuildingProfiles"),
 require("mesh/MuseumProfiles"),
 require("mesh/SaffronYellowProfiles"),
 require("mesh/NetworkCenterProfiles"),
 require("mesh/SpecialBuildingProfiles"),
 require("mesh/Route12Profiles"),
 require("mesh/TanobyProfiles"),
}
local AnimationAdmission=require('mesh/FrlgBuildingAnimationAdmission')
local P={}
P.seviiRoofTemplate=require('mesh/SeviiPurpleProfiles').roofTemplate
P.seviiWallTemplates=require('mesh/SeviiPurpleProfiles').wallTemplates
local terrain=require('mesh/FrlgElevationProfiles').terrain
P.terrain=function(input,atlas,C) input,atlas=AnimationAdmission.wrap(input,atlas);return terrain(input,atlas,C)end
for _,method in ipairs({"match","ownership","connected","water"})do
 P[method]=function(input,comp,atlas)
  input,atlas=AnimationAdmission.wrap(input,atlas)
  for _,provider in ipairs(providers)do
   local fn=provider[method]
   if fn then local result=fn(input,comp,atlas);if result then return result end end
  end
 end
end
return P
