--[[ Compartment.lua: your addon's line in the minimap's addon compartment (the button with the
number of addons, under the minimap's clock), with its icon, its click and its tooltip.
Copy this file into your addon and list it in the .toc before the file that uses it.

  ns.AddToCompartment({
    text = "My Addon",
    icon = "Interface\\Icons\\INV_Misc_QuestionMark",   -- a file path, a FileDataID or an atlas
    onClick = function(mouseButton)                   -- "LeftButton", "RightButton"...
      if mouseButton == "RightButton" then page:Open() else win:SetShown(not win:IsShown()) end
    end,
    tooltip = function(tooltip) tooltip:AddLine("Left: window. Right: options.", 1, 1, 1) end,
  })

Forever has the compartment: no minimap button is needed, and none is drawn. No global either
(the TOC's ## AddonCompartmentFunc would need one): it registers by AddonCompartmentFrame:RegisterAddon.
Sources, wow-ui-source branch forever:
  AddonCompartmentFrame and AddonCompartmentMixin:RegisterAddon (text, icon, func, funcOnEnter, funcOnLeave):
    Interface/AddOns/Blizzard_Minimap/Mainline/AddonCompartment.lua, loaded for Forever with
    Blizzard_Minimap/Camelot/AddonCompartment.xml (Blizzard_Minimap.toc: [AllowLoadGameType camelot])
  func(data, menuInputData, menu), menuInputData.buttonName: the same file (CallAddonGlobalFunc)
  GameTooltip_SetTitle: Blizzard_SharedXML/SharedTooltipTemplates.lua
]]
local _, ns = ...

-- entry: text (shown), icon (optional), onClick(mouseButton), tooltip(GameTooltip) (optional).
-- Returns false only when the game has no compartment frame at all. When a game rule turns addons
-- off, the frame is there and takes the line; its UpdateDisplay just hides the whole compartment.
-- A FileDataID icon (134400) is given as text ("134400"): the compartment tries it as an atlas
-- first (C_Texture.GetAtlasInfo takes a string), as Blizzard does with a TOC's ## IconTexture.
function ns.AddToCompartment(entry)
  assert(type(entry) == "table" and type(entry.text) == "string" and type(entry.onClick) == "function",
    "ns.AddToCompartment({ text = ..., onClick = function(mouseButton) end })")
  if not (AddonCompartmentFrame and AddonCompartmentFrame.RegisterAddon) then
    return false
  end
  AddonCompartmentFrame:RegisterAddon({
    text = entry.text,
    icon = type(entry.icon) == "number" and tostring(entry.icon) or entry.icon,
    func = function(_, inputData)
      entry.onClick(inputData and inputData.buttonName or "LeftButton")
    end,
    funcOnEnter = function(button)
      GameTooltip:SetOwner(button, "ANCHOR_LEFT")
      GameTooltip_SetTitle(GameTooltip, entry.text)
      if entry.tooltip then
        entry.tooltip(GameTooltip)
      end
      GameTooltip:Show()
    end,
    funcOnLeave = function()
      GameTooltip:Hide()
    end,
  })
  return true
end
