local Rayfield = loadstring(game:HttpGet("https://sirius.menu/rayfield"))()

local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local lp = Players.LocalPlayer
local pg = lp.PlayerGui
local Events = RS.Events
local Items = workspace.Items
local Inventory = lp.Inventory

local flags = {
    level_farm = false,
    auto_strength = false,
    auto_prestige = false,
    item_farm = false,
    node_farm = false,
}

local blacklist = {"DespairStone","rageStone","JoyStone"}
local skipList = {}
local lastPunch = 0

local MaxSlots = RS.GameSettings.MaxStorageSlots
local cap = (game:GetService("MarketplaceService"):UserOwnsGamePassAsync(lp.UserId, 869791407) and (MaxSlots.Value * 2)) or MaxSlots.Value

local specialItems = {
    Mask = {Name="Vampire Mask", ActualCap=30},
    Ceasers = {Name="Hamon Headband", ActualCap=30},
}

local quests = {
    {Level=1,  Enemy="Thug",      Giver="Thug Quest"},
    {Level=10, Enemy="Brute",     Giver="Brute Quest"},
    {Level=20, Enemy="🦍",        Giver="🦍😡💢 Quest", InternalName="GorillaQuest"},
    {Level=30, Enemy="Werewolf",  Giver="Werewolf Quest"},
    {Level=45, Enemy="Zombie",    Giver="Zombie Quest"},
    {Level=60, Enemy="Vampire",   Giver="Vampire Quest"},
    {Level=80, Enemy="HamonGolem",Giver="Golem Quest"},
}

local function getChar()
    local c = lp.Character
    if c then
        local h = c:FindFirstChildWhichIsA("Humanoid")
        return h and h.Health > 0 and c
    end
end

local function getLevel()
    local gui = pg:FindFirstChild("CoreGUI")
    if not gui then return end
    local lvl = gui.Frame.EXPBAR.Status.Level.Value
    local result = nil
    for _, q in ipairs(quests) do
        if q.Level <= lvl then result = q else break end
    end
    return result
end

local function getActiveQuest()
    for _, v in next, pg:GetChildren() do
        if v.Name == "Quest" then
            local c = v.Quest:FindFirstChild("Client", true)
            if c then
                return c.Parent and c.Parent.Name ~= "RepeatQuest" and c.Parent.Name
            end
        end
    end
end

local function teleport(cf, char)
    local c = char or getChar()
    if c then
        c.PrimaryPart.AssemblyAngularVelocity = Vector3.zero
        c.PrimaryPart.AssemblyLinearVelocity = Vector3.zero
        c:PivotTo(cf)
    end
end

local Window = Rayfield:CreateWindow({
    Name = "Stands Online Hub",
    LoadingTitle = "Stands Online",
    LoadingSubtitle = "Hub",
    ConfigurationSaving = { Enabled = false },
    Discord = { Enabled = false },
    KeySystem = false,
})

local FarmTab = Window:CreateTab("Farm", 4483362458)
local RemoteTab = Window:CreateTab("Buy Items", 4483362458)

FarmTab:CreateToggle({
    Name = "Level Farm",
    CurrentValue = false,
    Flag = "level_farm",
    Callback = function(v) flags.level_farm = v end,
})

FarmTab:CreateToggle({
    Name = "Auto Strength",
    CurrentValue = false,
    Flag = "auto_strength",
    Callback = function(v) flags.auto_strength = v end,
})

FarmTab:CreateToggle({
    Name = "Auto Prestige",
    CurrentValue = false,
    Flag = "auto_prestige",
    Callback = function(v) flags.auto_prestige = v end,
})

FarmTab:CreateToggle({
    Name = "Item Farm",
    CurrentValue = false,
    Flag = "item_farm",
    Callback = function(v) flags.item_farm = v end,
})

FarmTab:CreateToggle({
    Name = "Include Nodes",
    CurrentValue = false,
    Flag = "node_farm",
    Callback = function(v) flags.node_farm = v end,
})

for _, item in next, workspace.Purchasable:GetChildren() do
    local label = item.Nametag.NameLabel.Text
    RemoteTab:CreateButton({
        Name = label,
        Callback = function()
            fireclickdetector(item.ClickDetector)
        end,
    })
end

task.spawn(function()
    while true do
        task.wait(120)
        table.clear(skipList)
    end
end)

task.spawn(function()
    while true do
        task.wait(0.1)
        if flags.auto_strength then
            local gui = pg:FindFirstChild("CoreGUI")
            if gui then
                local pts = gui.Stats.Stats.aSkillPoints.Text:match("%d+")
                if tonumber(pts) > 0 then
                    gui.Stats.Stats.Stats:InvokeServer("Strength", pts)
                end
            end
        end
        if flags.auto_prestige then
            local gui = pg:FindFirstChild("CoreGUI")
            if gui then
                if gui.Frame.EXPBAR.Status.Level.Value == 100 then
                    Events.Prestige:InvokeServer()
                end
            end
        end
    end
end)

task.spawn(function()
    while true do
        task.wait()
        if not flags.item_farm then continue end
        local char = getChar()
        if not char then continue end

        local normal = {}
        local nodes = {}

        for _, obj in next, Items:GetChildren() do
            local item = obj:FindFirstChildWhichIsA("Model") or (not obj.Name:match("%d") and obj)
            if not item then continue end
            if table.find(blacklist, item.Name) then continue end
            if table.find(skipList, item) then continue end

            local name = item.Name
            local itemCap = cap
            local special = nil

            for k, v in next, specialItems do
                if k == name or v.Name == name then special = v break end
            end

            if special then name = special.Name or name; itemCap = special.ActualCap end

            local slot = Inventory:FindFirstChild(name)
            if slot and slot.Value >= itemCap then continue end

            if item.Name == "MiningNode" then
                table.insert(nodes, item)
            else
                table.insert(normal, item)
            end
        end

        if #normal > 0 then
            for _, target in next, normal do
                if not target:IsDescendantOf(workspace) then continue end
                if not flags.item_farm then break end

                char = getChar()
                if not char then break end

                teleport(target:GetPivot(), char)

                local touch = target:FindFirstChildWhichIsA("TouchTransmitter", true)
                if touch then
                    firetouchinterest(char.PrimaryPart, touch.Parent, 0)
                    firetouchinterest(char.PrimaryPart, touch.Parent, 1)
                else
                    local click = target:FindFirstChildWhichIsA("ClickDetector", true)
                    if click then fireclickdetector(click) end
                end

                task.wait(0.05)

                if target:IsDescendantOf(workspace) then
                    table.insert(skipList, target)
                end
            end

        elseif flags.node_farm and #nodes > 0 then
            for _, node in next, nodes do
                if not node:FindFirstChild("ItemSpawn") then continue end
                char = getChar()
                if not char then break end

                local pickaxe = lp.Backpack:FindFirstChild("Pickaxe") or char:FindFirstChild("Pickaxe")
                if not pickaxe then continue end

                local prompt = node:FindFirstChildWhichIsA("ProximityPrompt", true)
                if not prompt or not prompt.Enabled then continue end

                teleport(node:GetPivot(), char)
                pickaxe.Parent = char

                local t = tick()
                while prompt and prompt.Enabled and flags.item_farm and flags.node_farm and (tick() - t) < 7 do
                    char = getChar()
                    if not char then break end
                    teleport(node:GetPivot(), char)
                    pickaxe.Parent = char
                    fireproximityprompt(prompt)
                    task.wait(0.05)
                end
            end
        end
    end
end)

task.spawn(function()
    while true do
        task.wait()
        if not flags.level_farm then continue end
        local char = getChar()
        if not char then continue end

        local quest = getLevel()
        if not quest then continue end

        local active = getActiveQuest()
        local questName = quest.InternalName or quest.Giver:gsub(" ", "")

        if not active or active ~= questName then
            local giver = workspace:FindFirstChild(quest.Giver)
            if not giver then continue end
            char:PivotTo(giver:GetPivot())
            fireproximityprompt(giver.ProximityPrompt)
            task.wait(0.1)
        else
            local standOut = char.Status.StandOut.Value
            if not standOut then
                pg.CoreGUI.Events.SummonStand:InvokeServer()
                task.wait(0.5)
            else
                local bestEnemy = nil
                local lowestHp = math.huge

                for _, obj in next, workspace:GetChildren() do
                    if obj.Name == quest.Enemy then
                        local h = obj:FindFirstChildWhichIsA("Humanoid")
                        if h and h.Health > 0 and h.Health < lowestHp then
                            lowestHp = h.Health
                            bestEnemy = obj
                        end
                    end
                end

                if bestEnemy then
                    char.Humanoid.PlatformStand = true
                    char.PrimaryPart.AssemblyLinearVelocity = Vector3.zero
                    char:PivotTo(bestEnemy:GetPivot() * CFrame.new(0, 0, 2))

                    local now = tick()
                    if (now - lastPunch) > 0.1 then
                        lastPunch = now
                        task.spawn(function()
                            pg.CoreGUI.StandMoves.Punch.Fire:InvokeServer()
                        end)
                    end
                end
            end
        end
    end
end)

Rayfield:Notify({
    Title = "Loaded",
    Content = "Stands Online Hub ready",
    Duration = 3,
})
