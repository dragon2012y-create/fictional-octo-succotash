--// DRAGON
--// ระบบคีย์สไตล์ "Key Verification" (รูปอนิเมะด้านซ้าย) — ต้องใส่คีย์ทุกครั้ง ไม่บันทึกคีย์

local CORRECT_KEY = "462023"

-- ลิงก์รูปอนิเมะ (ใส่ลิงก์ raw ของรูป เช่น GitHub raw / imgur .png)
-- หรือใส่เป็น "rbxassetid://ไอดีรูป" ก็ได้ ถ้าเว้นว่างจะเป็นพื้นดำเฉยๆ
local IMAGE_URL = "https://raw.githubusercontent.com/dragon2012y-create/effective-octo-eureka/refs/heads/main/file_0000000024948211ae4abd9ee23ce8ef.png"

-- รูปในปุ่มสี่เหลี่ยมเปิด/ปิดเมนู (อัปรูป DRAGON_button.png ขึ้น GitHub แล้วเอาลิงก์ raw มาใส่)
-- ถ้าเว้นว่าง จะใช้รูปเดียวกับหน้าคีย์
local BUTTON_IMAGE_URL = "https://raw.githubusercontent.com/dragon2012y-create/effective-octo-eureka/refs/heads/main/Messenger_creation_A877CE79-963A-42B0-A7AC-BFA4FB135FCC.png"

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")
local camera = workspace.CurrentCamera

--------------------------------------------------
-- โหลดรูป
--------------------------------------------------
local function loadImage(url)
    if url == "" then return nil end
    if url:find("^rbxassetid://") then return url end
    local ok, asset = pcall(function()
        local data = game:HttpGet(url)
        local fileName = "DRAGON_" .. (url:match("([^/]+)$") or "keyart.png")
        writefile(fileName, data)
        return getcustomasset(fileName)
    end)
    return ok and asset or nil
end

--------------------------------------------------
-- เปิด/ปิดเมนูด้วยการใช้ 3 นิ้วแตะจอพร้อมกัน
--   หลังใส่คีย์ถูก เมนูจะถูกซ่อนไว้ก่อน
--   ใช้ 3 นิ้ว "แตะจอพร้อมกัน" ให้ครบ REQUIRED_TAPS ครั้ง เมนูถึงจะขึ้น
--   (ทำท่าเดิมอีกครั้งเพื่อซ่อนเมนู)
--------------------------------------------------
local REQUIRED_FINGERS = 3     -- จำนวนนิ้วที่ต้องแตะพร้อมกัน
local REQUIRED_TAPS    = 2     -- แตะครบกี่ครั้งถึงจะเปิด (ใส่ 1 = แตะ 3 นิ้วครั้งเดียวก็เปิด)
local TAP_GAP          = 1.5   -- เว้นช่วงระหว่างแตะแต่ละครั้งได้ไม่เกินกี่วินาที ไม่งั้นนับใหม่

local UIOpen = false
local SetUIOpen = function() end

local function SetupThreeFingerToggle(Window)
    local function setOpen(open)
        if open == UIOpen then return end
        UIOpen = open
        local ok = pcall(function()
            if open then Window:Open() else Window:Close() end
        end)
        if not ok then pcall(function() Window:Toggle() end) end
    end
    SetUIOpen = setOpen

    local activeTouches = {}
    local armed = true      -- true = พร้อมนับครั้งต่อไป (ต้องปล่อยนิ้วก่อนถึงนับใหม่)
    local tapCount = 0
    local lastTap = 0

    local function countTouches()
        local n = 0
        for input in pairs(activeTouches) do
            if input.UserInputState == Enum.UserInputState.End
                or input.UserInputState == Enum.UserInputState.Cancel then
                activeTouches[input] = nil
            else
                n += 1
            end
        end
        return n
    end

    UserInputService.InputBegan:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.Touch then return end
        activeTouches[input] = true

        if armed and countTouches() >= REQUIRED_FINGERS then
            armed = false
            local now = os.clock()
            if now - lastTap > TAP_GAP then tapCount = 0 end
            lastTap = now
            tapCount += 1

            if tapCount >= REQUIRED_TAPS then
                tapCount = 0
                setOpen(not UIOpen)
            end
        end
    end)

    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.Touch then return end
        activeTouches[input] = nil
        -- ปล่อยนิ้วจนเหลือน้อยกว่าที่กำหนดแล้ว ถึงนับครั้งต่อไปได้
        if countTouches() < REQUIRED_FINGERS then
            armed = true
        end
    end)

    -- ถ้าปิดหน้าต่างถาวร (กด X / จุดแดง) ให้หยุดทำงาน
    pcall(function() Window:OnDestroy(function() SetUIOpen = function() end end) end)

    -- ซ่อนเมนูตั้งแต่เริ่ม รอให้หน้าต่างสร้างเสร็จก่อน
    UIOpen = true
    task.delay(0.4, function() setOpen(false) end)
end

--------------------------------------------------
-- จุดเขียว / เหลือง / แดง มุมซ้ายล่างของหน้าต่างหลัก
--   เขียว = ตกแต่ง, เหลือง = ซ่อนเมนู (ใช้ 3 นิ้วแตะเพื่อเปิดใหม่), แดง = ปิดสคริปต์
--------------------------------------------------
local function findMainFrame(Window)
    -- วิธีที่ 1: ดึงกรอบหลักจาก WindUI โดยตรง
    local ok, main = pcall(function() return Window.UIElements.Main end)
    if ok and typeof(main) == "Instance" then return main end

    -- วิธีที่ 2: หาเฟรมที่ใหญ่ที่สุดใน ScreenGui ของ WindUI
    local root = (gethui and gethui()) or game:GetService("CoreGui")
    local best, bestArea = nil, 0
    for _, g in ipairs(root:GetChildren()) do
        if g:IsA("ScreenGui") and g.Name:lower():find("wind") then
            for _, d in ipairs(g:GetDescendants()) do
                if d:IsA("Frame") or d:IsA("CanvasGroup") or d:IsA("ImageLabel") then
                    local a = d.AbsoluteSize.X * d.AbsoluteSize.Y
                    if a > bestArea and d.AbsoluteSize.X < camera.ViewportSize.X * 0.95 then
                        best, bestArea = d, a
                    end
                end
            end
        end
    end
    return best
end

local function AddTrafficDots(Window)
    task.spawn(function()
        local main
        for _ = 1, 30 do              -- รอให้หน้าต่างสร้างเสร็จ (สูงสุด ~3 วินาที)
            main = findMainFrame(Window)
            if main then break end
            task.wait(0.1)
        end
        if not main then return end

        local DOT = 13
        local holder = Instance.new("Frame")
        holder.Name = "DRAGON_Dots"
        holder.BackgroundTransparency = 1
        holder.AnchorPoint = Vector2.new(0, 1)
        holder.Position = UDim2.new(0, 16, 1, -14)
        holder.Size = UDim2.fromOffset(DOT * 3 + 8 * 2, DOT)
        holder.ZIndex = 100
        holder.Parent = main

        local layout = Instance.new("UIListLayout", holder)
        layout.FillDirection = Enum.FillDirection.Horizontal
        layout.Padding = UDim.new(0, 8)
        layout.SortOrder = Enum.SortOrder.LayoutOrder

        local function dot(order, color, onClick)
            local b = Instance.new("TextButton")
            b.LayoutOrder = order
            b.Size = UDim2.fromOffset(DOT, DOT)
            b.BackgroundColor3 = color
            b.BorderSizePixel = 0
            b.Text = ""
            b.AutoButtonColor = false
            b.ZIndex = 101
            b.Parent = holder
            Instance.new("UICorner", b).CornerRadius = UDim.new(1, 0)
            b.MouseEnter:Connect(function()
                TweenService:Create(b, TweenInfo.new(0.12), { BackgroundColor3 = color:Lerp(Color3.new(1, 1, 1), 0.25) }):Play()
            end)
            b.MouseLeave:Connect(function()
                TweenService:Create(b, TweenInfo.new(0.12), { BackgroundColor3 = color }):Play()
            end)
            if onClick then b.MouseButton1Click:Connect(onClick) end
        end

        dot(1, Color3.fromRGB(46, 204, 64), nil)                                       -- เขียว
        dot(2, Color3.fromRGB(245, 190, 40), function() SetUIOpen(false) end)  -- เหลือง
        dot(3, Color3.fromRGB(240, 75, 70), function() pcall(function() Window:Destroy() end) end)  -- แดง
    end)
end

--------------------------------------------------
-- UI หลัก (เปิดหลังใส่คีย์ถูกเท่านั้น)
--------------------------------------------------
local function LoadMainUI()
    local WindUI = loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()

    local Window = WindUI:CreateWindow({
        Title = "DRAGON HUB",                -- ชื่อค่าย (แก้ได้)
        Icon = loadImage(IMAGE_URL) or "",   -- รูปค่ายมุมซ้ายบน
        IconSize = 40,
        Folder = "MyTestHub",
        Size = UDim2.fromOffset(500, 400),
        Theme = "Dark",
    })

    -- ปิดปุ่มเปิดเมนูของ WindUI (ไม่มีปุ่มบนจอ ใช้ 3 นิ้วแตะแทน)
    pcall(function()
        Window:EditOpenButton({ Enabled = false })
    end)
    SetupThreeFingerToggle(Window)
    AddTrafficDots(Window)

    ------------------------------------------------------------
    -- ฟังก์ชันออโต้ไข่ (หน้าหลัก)
    ------------------------------------------------------------
    local RS = game:GetService("ReplicatedStorage")
    local lp = Players.LocalPlayer

    local function notify(title, content)
        pcall(function()
            WindUI:Notify({ Title = title, Content = content, Duration = 3 })
        end)
    end

    local function getHRP()
        local c = lp.Character
        return c and c:FindFirstChild("HumanoidRootPart")
    end

    -- หาฐานของเรา (เทียบ OwnerUserId)
    local function getMyBase()
        local map = workspace:FindFirstChild("Map")
        local bases = map and map:FindFirstChild("Bases")
        if not bases then return nil end
        for _, b in ipairs(bases:GetChildren()) do
            if b:GetAttribute("OwnerUserId") == lp.UserId then return b end
        end
    end

    local function basePosition()
        local base = getMyBase()
        if not base then return nil end
        local machine = base:FindFirstChild("EggMachine")
        local cf = (machine and machine:GetPivot()) or base:GetPivot()
        return cf + Vector3.new(0, 6, 0)
    end

    -- ให้คะแนนความโหดของไข่ (ความหายากก่อน แล้วค่อยดู Rank)
    local okData, PetData = pcall(function()
        return require(RS:WaitForChild("PetGame"):WaitForChild("Data"))
    end)

    local function eggScore(inst)
        local creature, rank
        local cur = inst
        while cur and cur ~= workspace do
            creature = creature or cur:GetAttribute("Creature")
            rank = rank or cur:GetAttribute("Rank")
            cur = cur.Parent
        end
        rank = tonumber(rank) or 1
        local rarity = 0
        if okData and creature then
            local ok, info = pcall(function() return PetData.info(PetData.key(creature, rank)) end)
            if ok and info and info.rarity then rarity = info.rarity end
        end
        return rarity * 1000 + rank
    end

    -- หาปุ่ม "Steal" ของไข่ที่ลอยอยู่ในแมพ
    local function findBestEgg()
        local best, bestScore = nil, -1
        for _, folderName in ipairs({ "Eggs", "EggsGlow", "EggsRare" }) do
            local folder = workspace:FindFirstChild(folderName)
            if folder then
                for _, d in ipairs(folder:GetDescendants()) do
                    if d:IsA("ProximityPrompt") and d.ActionText == "Steal" and d.Enabled then
                        local s = eggScore(d)
                        if s > bestScore then best, bestScore = d, s end
                    end
                end
            end
        end
        return best
    end

    local function promptPart(prompt)
        local p = prompt.Parent
        if p and p:IsA("Attachment") then p = p.Parent end
        if p and p:IsA("BasePart") then return p end
        local m = prompt:FindFirstAncestorOfClass("Model")
        return m and (m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart", true))
    end

    local function carryCount()
        local c = lp.Character
        return c and tonumber(c:GetAttribute("Carry")) or 0
    end

    local function triggerPrompt(prompt)
        prompt.HoldDuration = 0
        prompt.RequiresLineOfSight = false
        if fireproximityprompt then
            fireproximityprompt(prompt)
        else
            prompt:InputHoldBegin()
            task.wait(0.1)
            prompt:InputHoldEnd()
        end
    end

    local RunService = game:GetService("RunService")
    local autoOn = false
    local flySpeed = 120
    local flyHeight = 14        -- บินสูงจากพื้นกี่ studs ระหว่างเดินทาง

    -- ปิดการชนชั่วคราวระหว่างบิน กันติดสิ่งกีดขวาง
    local saved = {}
    local function setNoclip(on)
        local c = lp.Character
        if not c then return end
        for _, p in ipairs(c:GetDescendants()) do
            if p:IsA("BasePart") then
                if on then
                    if saved[p] == nil then saved[p] = p.CanCollide end
                    p.CanCollide = false
                elseif saved[p] ~= nil then
                    p.CanCollide = saved[p]
                    saved[p] = nil
                end
            end
        end
    end

    -- บินไปที่จุดหมายแบบลื่นๆ (ไม่วาป) คืน true เมื่อถึง
    local function flyTo(target)
        while autoOn do
            local hrp = getHRP()
            if not hrp then return false end
            local delta = target - hrp.Position
            local dist = delta.Magnitude
            if dist < 2 then return true end
            local dt = RunService.Heartbeat:Wait()
            local step = math.min(dist, flySpeed * dt)
            local rot = hrp.CFrame - hrp.CFrame.Position
            hrp.CFrame = CFrame.new(hrp.Position + delta.Unit * step) * rot
            hrp.AssemblyLinearVelocity = Vector3.zero
        end
        return false
    end

    -- ขึ้นสูง -> บินข้าม -> ลงจุดหมาย
    local function flyVia(target)
        local hrp = getHRP()
        if not hrp then return false end
        local up = Vector3.new(hrp.Position.X, math.max(hrp.Position.Y, target.Y) + flyHeight, hrp.Position.Z)
        if not flyTo(up) then return false end
        if not flyTo(Vector3.new(target.X, up.Y, target.Z)) then return false end
        return flyTo(target)
    end

    local function farmOnce()
        local home = basePosition()
        if not home then notify("หน้าหลัก", "หาฐานของเราไม่เจอ"); return false end

        local prompt = findBestEgg()
        local part = prompt and promptPart(prompt)
        if not (prompt and part) then return false end   -- ไม่มีไข่ รอรอบหน้า

        local before = carryCount()
        if not flyVia(part.Position + Vector3.new(0, 3, 0)) then return false end

        for _ = 1, 10 do                                  -- กดหยิบ ลองซ้ำถ้ายังไม่ติด
            if not autoOn then return false end
            local hrp = getHRP()
            if not hrp then return false end
            hrp.CFrame = CFrame.new(part.Position + Vector3.new(0, 3, 0))
            hrp.AssemblyLinearVelocity = Vector3.zero
            triggerPrompt(prompt)
            task.wait(0.25)
            if carryCount() > before or not prompt.Parent or not prompt.Enabled then break end
        end

        flyVia(home.Position)                             -- ลอยกลับฐาน
        return true
    end

    local function startAuto()
        if autoOn then return end
        autoOn = true
        task.spawn(function()
            setNoclip(true)
            while autoOn do
                if not getHRP() then task.wait(1) else
                    local ok, err = pcall(farmOnce)
                    if not ok then warn("[DRAGON] " .. tostring(err)) end
                    task.wait(0.6)
                end
            end
            setNoclip(false)
        end)
    end

    ------------------------------------------------------------
    -- แท็บ
    ------------------------------------------------------------
    local HomeTab = Window:Tab({ Title = "หน้าหลัก", Icon = "house" })
    HomeTab:Toggle({
        Title = "ออโต้เก็บไข่โหดสุด (บิน)",
        Desc = "ติ๊กเพื่อเปิด: บินไปไข่ที่หายากที่สุด กดหยิบอัตโนมัติ แล้วลอยกลับฐาน วนไปเรื่อยๆ",
        Type = "Checkbox",
        Value = false,
        Callback = function(state)
            if state then
                startAuto()
            else
                autoOn = false
            end
        end,
    })
    HomeTab:Slider({
        Title = "ความเร็วบิน",
        Value = { Min = 30, Max = 300, Default = 120 },
        Callback = function(v) flySpeed = tonumber(v) or 120 end,
    })

    local LookTab = Window:Tab({ Title = "มอง", Icon = "eye" })
    local SettingsTab = Window:Tab({ Title = "การตั้งค่า", Icon = "settings" })
end

--------------------------------------------------
-- ตัวช่วยสร้าง UI
--------------------------------------------------
local function new(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    o.Parent = parent
    return o
end

local function corner(obj, r)
    new("UICorner", { CornerRadius = UDim.new(0, r) }, obj)
end

local function stroke(obj, color, thick, transp)
    return new("UIStroke", {
        Color = color, Thickness = thick, Transparency = transp or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, obj)
end

--------------------------------------------------
-- หน้าจอคีย์
--------------------------------------------------
local gui = new("ScreenGui", {
    Name = "DRAGON_KeySystem",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, (gethui and gethui()) or game:GetService("CoreGui"))

-- เบลอฉากเกมด้านหลัง
local blur = new("BlurEffect", { Size = 0 }, Lighting)
TweenService:Create(blur, TweenInfo.new(0.4), { Size = 20 }):Play()

-- พื้นหลังมืด
local bg = new("Frame", {
    Size = UDim2.fromScale(1, 1),
    BackgroundColor3 = Color3.fromRGB(10, 10, 12),
    BackgroundTransparency = 0.25,
    BorderSizePixel = 0,
}, gui)

-- ลายพู่กันเฉียงตกแต่งพื้นหลัง
local strokes = {
    { 0.10, 0.20, 0.55, 0.06, -25, 0.88 },
    { 0.70, 0.15, 0.50, 0.05, -25, 0.90 },
    { 0.05, 0.80, 0.45, 0.05, -25, 0.90 },
    { 0.75, 0.85, 0.55, 0.06, -25, 0.88 },
}
for _, s in ipairs(strokes) do
    local f = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(s[1], s[2]),
        Size = UDim2.fromScale(s[3], s[4]),
        Rotation = s[5],
        BackgroundColor3 = Color3.fromRGB(200, 200, 200),
        BackgroundTransparency = s[6],
        BorderSizePixel = 0,
    }, bg)
    new("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(0.5, 0),
            NumberSequenceKeypoint.new(1, 1),
        }),
    }, f)
end

-- กล่องหลัก
local PANEL_W, PANEL_H = 620, 232
local panel = new("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(PANEL_W, PANEL_H),
    BackgroundColor3 = Color3.fromRGB(6, 6, 8),
    BorderSizePixel = 0,
    ClipsDescendants = true,
}, bg)
corner(panel, 22)
local panelStroke = stroke(panel, Color3.fromRGB(220, 220, 220), 1.5, 0.35)

-- ย่อขนาดอัตโนมัติบนจอเล็ก (มือถือ)
local scale = new("UIScale", {}, panel)
local function updateScale()
    local vp = camera.ViewportSize
    scale.Scale = math.min(1, (vp.X - 30) / PANEL_W, (vp.Y - 30) / PANEL_H)
end
updateScale()
camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)

-- รูปอนิเมะด้านซ้าย (จางหายไปทางขวา)
local art = new("ImageLabel", {
    Size = UDim2.new(0, 330, 1, 0),
    BackgroundTransparency = 1,
    ScaleType = Enum.ScaleType.Crop,
    Image = loadImage(IMAGE_URL) or "",
    ImageColor3 = Color3.fromRGB(235, 235, 235),
}, panel)
new("UIGradient", {
    Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0),
        NumberSequenceKeypoint.new(0.7, 0),
        NumberSequenceKeypoint.new(1, 1),
    }),
}, art)

-- เส้นเฉียงตกแต่งมุมขวาบนในกล่อง
for i, y in ipairs({ -10, 30 }) do
    local line = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(1, -60 - i * 20, 0, y),
        Size = UDim2.fromOffset(220, 2),
        Rotation = -30,
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 0.75,
        BorderSizePixel = 0,
    }, panel)
    new("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(0.5, 0.2),
            NumberSequenceKeypoint.new(1, 1),
        }),
    }, line)
end

-- โซนด้านขวา
local right = new("Frame", {
    Position = UDim2.fromOffset(330, 0),
    Size = UDim2.new(1, -330 - 26, 1, 0),
    BackgroundTransparency = 1,
}, panel)

-- ไอคอนโล่ + หัวข้อ
new("TextLabel", {
    Position = UDim2.fromOffset(0, 28),
    Size = UDim2.fromOffset(40, 40),
    BackgroundTransparency = 1,
    Text = "🛡",
    TextSize = 30,
    TextColor3 = Color3.fromRGB(255, 255, 255),
    Font = Enum.Font.GothamBold,
}, right)

new("TextLabel", {
    Position = UDim2.fromOffset(48, 26),
    Size = UDim2.new(1, -48, 0, 28),
    BackgroundTransparency = 1,
    Text = "Key Verification",
    TextXAlignment = Enum.TextXAlignment.Left,
    TextSize = 24,
    TextColor3 = Color3.fromRGB(255, 255, 255),
    Font = Enum.Font.GothamMedium,
}, right)

new("TextLabel", {
    Position = UDim2.fromOffset(48, 54),
    Size = UDim2.new(1, -48, 0, 18),
    BackgroundTransparency = 1,
    Text = "กรุณากรอกคีย์เพื่อเข้าใช้งาน",
    TextXAlignment = Enum.TextXAlignment.Left,
    TextSize = 14,
    TextColor3 = Color3.fromRGB(190, 190, 190),
    Font = Enum.Font.Gotham,
}, right)

-- ช่องใส่คีย์
local keyFrame = new("Frame", {
    Position = UDim2.fromOffset(0, 88),
    Size = UDim2.new(1, 0, 0, 50),
    BackgroundColor3 = Color3.fromRGB(14, 14, 16),
    BorderSizePixel = 0,
}, right)
corner(keyFrame, 14)
local keyStroke = stroke(keyFrame, Color3.fromRGB(255, 255, 255), 1, 0.85)

new("TextLabel", {
    Position = UDim2.fromOffset(14, 0),
    Size = UDim2.new(0, 28, 1, 0),
    BackgroundTransparency = 1,
    Text = "🔑",
    TextSize = 18,
    TextColor3 = Color3.fromRGB(200, 200, 200),
    Font = Enum.Font.Gotham,
}, keyFrame)

local box = new("TextBox", {
    Position = UDim2.fromOffset(52, 0),
    Size = UDim2.new(1, -64, 1, 0),
    BackgroundTransparency = 1,
    Text = "",
    PlaceholderText = "Enter Key",
    PlaceholderColor3 = Color3.fromRGB(130, 130, 130),
    TextColor3 = Color3.fromRGB(255, 255, 255),
    TextXAlignment = Enum.TextXAlignment.Left,
    TextSize = 17,
    Font = Enum.Font.Gotham,
    ClearTextOnFocus = false,
}, keyFrame)

box.Focused:Connect(function()
    TweenService:Create(keyStroke, TweenInfo.new(0.2), { Transparency = 0.5 }):Play()
end)
box.FocusLost:Connect(function()
    TweenService:Create(keyStroke, TweenInfo.new(0.2), { Transparency = 0.85 }):Play()
end)

-- ปุ่ม Exit / Submit
local function makeButton(text, icon, pos, size, color)
    local b = new("TextButton", {
        Position = pos,
        Size = size,
        BackgroundColor3 = color,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
    }, right)
    corner(b, 14)
    stroke(b, Color3.fromRGB(255, 255, 255), 1, 0.88)

    new("TextLabel", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = icon .. "   " .. text,
        TextSize = 17,
        TextColor3 = Color3.fromRGB(255, 255, 255),
        Font = Enum.Font.GothamBold,
    }, b)

    local base = color
    b.MouseEnter:Connect(function()
        TweenService:Create(b, TweenInfo.new(0.15), {
            BackgroundColor3 = base:Lerp(Color3.new(1, 1, 1), 0.08),
        }):Play()
    end)
    b.MouseLeave:Connect(function()
        TweenService:Create(b, TweenInfo.new(0.15), { BackgroundColor3 = base }):Play()
    end)
    return b
end

local exitBtn = makeButton("Exit", "⇥",
    UDim2.fromOffset(0, 152), UDim2.new(0.46, 0, 0, 46), Color3.fromRGB(14, 14, 16))
local submitBtn = makeButton("Submit", "→",
    UDim2.new(0.54, 0, 0, 152), UDim2.new(0.46, 0, 0, 46), Color3.fromRGB(70, 70, 72))

-- ข้อความแจ้งผล
local status = new("TextLabel", {
    Position = UDim2.fromOffset(0, 202),
    Size = UDim2.new(1, 0, 0, 20),
    BackgroundTransparency = 1,
    Text = "",
    TextSize = 13,
    TextColor3 = Color3.fromRGB(255, 100, 100),
    Font = Enum.Font.Gotham,
}, right)

--------------------------------------------------
-- เปิด/ปิดหน้าจอคีย์
--------------------------------------------------
panel.Size = UDim2.fromOffset(PANEL_W * 0.9, PANEL_H * 0.9)
TweenService:Create(panel, TweenInfo.new(0.35, Enum.EasingStyle.Back), {
    Size = UDim2.fromOffset(PANEL_W, PANEL_H),
}):Play()

local function closeKeyScreen()
    TweenService:Create(blur, TweenInfo.new(0.3), { Size = 0 }):Play()
    TweenService:Create(bg, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
    TweenService:Create(panel, TweenInfo.new(0.3), { Size = UDim2.fromOffset(0, 0) }):Play()
    task.wait(0.32)
    blur:Destroy()
    gui:Destroy()
end

--------------------------------------------------
-- ตรวจคีย์
--------------------------------------------------
local busy = false

local function shake()
    local orig = panel.Position
    for i = 1, 6 do
        panel.Position = orig + UDim2.fromOffset((i % 2 == 0) and 7 or -7, 0)
        task.wait(0.035)
    end
    panel.Position = orig
end

local function checkKey()
    if busy then return end
    local input = (box.Text or ""):gsub("%s+", "")

    if input == CORRECT_KEY then
        busy = true
        status.TextColor3 = Color3.fromRGB(120, 255, 150)
        status.Text = "✔ คีย์ถูกต้อง กำลังเข้าสู่ระบบ..."
        panelStroke.Color = Color3.fromRGB(120, 255, 150)
        task.wait(0.8)
        closeKeyScreen()
        LoadMainUI()
    else
        status.TextColor3 = Color3.fromRGB(255, 100, 100)
        status.Text = "✖ คีย์ไม่ถูกต้อง ลองใหม่อีกครั้ง"
        box.Text = ""
        task.spawn(shake)
    end
end

submitBtn.MouseButton1Click:Connect(checkKey)
box.FocusLost:Connect(function(enterPressed)
    if enterPressed then checkKey() end
end)
exitBtn.MouseButton1Click:Connect(function()
    if busy then return end
    busy = true
    closeKeyScreen()
end)
