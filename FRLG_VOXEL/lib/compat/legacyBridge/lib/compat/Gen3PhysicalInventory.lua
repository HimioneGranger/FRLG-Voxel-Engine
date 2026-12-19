-- Match the inventory adapter to the optional backpack supplied by the host.
local Host=...
local M={}
local current
function M.install(V)
 local contents=V.require('BackpackContents')
 local name=type(contents.pages)=='function' and 'Current' or 'Legacy'
 current=Host.require('compat/Gen3PhysicalInventory'..name)
 return current.install(V)
end
function M.status() if current then return current.status() end return {active=false} end
function M.happy(mon) if current then return current.happy(mon) end end
function M.spray(held) if current then return current.spray(held) end end
return M
