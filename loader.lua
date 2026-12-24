-- UI made by claude and @aqrip with love for user deadlink.cc
-- Вставь RAW-ссылку на src.luau
local GITHUB_URL = "https://raw.githubusercontent.com/Botfatherxd/ui/refs/heads/main/src.luau"
local Library = loadstring(game:HttpGet(GITHUB_URL))()

Library:AddIcon("aim", "crosshair") -- свой алиас

local Window = Library:CreateWindow({
	Title = "My HvH",
	MenuKey = Enum.KeyCode.RightShift,
	Icons = {Logo = "crosshair"}, -- имя Lucide или "rbxassetid://ID"
})

local Main = Window:AddTab("Main", "house")
local Combat = Window:AddTab("Combat", "swords")
local Visuals = Window:AddTab("Visuals", "eye")

local general = Main:AddGroup("General", "Left")
general:AddButton("Test button", function() print("click") end)

local aim = Combat:AddGroup("Aimbot", "Left", "target")
local enabled = aim:AddToggle("Enabled", true, function(v) print("Enabled", v) end)
aim:AddDropdown("Hitboxes", {"Head", "Chest", "Stomach"}, {"Head"}, true)
aim:AddSlider("Minimum hit chance", 0, 100, 80, "%")
aim:AddSlider("Minimum damage", 0, 100, 55)

local other = Combat:AddGroup("Other", "Right")
other:AddToggle("Double tap")
other:AddDropdown("Double tap mode", {"Aimbot only", "Always"})

local esp = Visuals:AddGroup("Player ESP", "Left")
esp:AddToggle("Box")
esp:AddColorPicker("Box color", Color3.fromRGB(255, 60, 60), function(color) print(color) end)

local sky = Visuals:AddGroup("Sky", "Right", "globe")
sky:AddImageList("Skybox", {
	{Name = "Default", Image = ""}, -- вставь "rbxassetid://ID"
	{Name = "Night", Image = ""},
	{Name = "Space", Image = "", Wide = true},
}, "Default", function(selected) print("Sky:", selected) end)

print(enabled.Get())
Window:Notify("Loaded")

-- всегда в самом конце, после всех элементов
Window:LoadAutoConfig()
