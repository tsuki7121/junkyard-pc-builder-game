-- 垃圾佬的装机日常 v0.5 · 竖屏 1080x1920
-- 循环：选点位 → 看货（6 个检查点选 3/5/4 个）→ 问价 → 买回店 → 插电测试 → 修/不修 → 上架 → 卖
local UI = require("urhox-libs/UI")

local W, H = 1080, 1920
local PAD = 40
local CW = W - PAD * 2

local C = {
    -- 像素风基座：底板/卡片一律不透明硬边，去掉半透明叠色造成的糊边
    sea   = { 33, 30, 27, 255 },
    sea2  = { 33, 30, 27, 255 },
    card  = { 52, 44, 38, 255 },
    card2 = { 38, 32, 27, 255 },
    cardD = { 30, 26, 22, 255 },
    edge  = { 96, 88, 78, 255 },
    -- 像素描边色：比 edge 更硬，用在卡片外框与按钮底边
    line  = { 18, 16, 14, 255 },
    text  = { 245, 233, 206, 255 },
    dim   = { 190, 205, 196, 255 },
    -- 暖米纸 #F4E6C9 + 深褐字：只给前台订单/交付小票用
    paper = { 244, 230, 201, 255 },
    paperInk = { 46, 36, 28, 255 },
    ink   = { 46, 36, 28, 255 },
    gold  = { 245, 183, 59, 255 },
    amber = { 245, 183, 59, 255 },
    green = { 69, 196, 150, 255 },
    mint  = { 69, 196, 150, 255 },
    red   = { 217, 68, 68, 255 },
    warn  = { 217, 68, 68, 255 },
    blue  = { 236, 100, 75, 255 },
    coral = { 236, 100, 75, 255 },
    -- 浅色纸卡专用：深砖红 / 深森林绿，保证纸底上也能一眼看清
    warnInk = { 172, 48, 38, 255 },
    greenInk = { 24, 122, 82, 255 },
    goldInk = { 146, 96, 20, 255 },
    -- 按钮纯色皮肤：面色 + 底边暗色，替代旧的图片皮肤
    btnPrimary    = { 245, 183, 59, 255 },
    btnPrimaryD   = { 150, 104, 22, 255 },
    btnSecondary  = { 74, 80, 88, 255 },
    btnSecondaryD = { 38, 42, 48, 255 },
    btnSuccess    = { 69, 196, 150, 255 },
    btnSuccessD   = { 26, 112, 84, 255 },
    btnDanger     = { 186, 62, 54, 255 },
    btnDangerD    = { 108, 32, 28, 255 },
}

local SPOTS = nil
local rnd = math.random

local function pick(t)
    if type(t) ~= "table" or #t == 0 then return "" end
    return t[rnd(#t)]
end

local function tryRequire(name, fb)
    local ok, m = pcall(require, name)
    if ok and type(m) == "table" then return m end
    print("[垃圾佬] 载入 " .. name .. " 失败: " .. tostring(m))
    return fb
end

local MODELS      = tryRequire("data/models", {})
local HARDWARE    = tryRequire("data/hardware", {})
local EVENTS      = tryRequire("data/events", {})

-- 型号总数按硬件表动态统计（后续做收集页时直接复用）
local TOTAL_MODELS = 0
for _, list in pairs(HARDWARE.pc or {}) do TOTAL_MODELS = TOTAL_MODELS + #list end

-- 新版进货只剩两个点位参数：废品站按斤收，电脑城卖新件
local PLACES = {
    { key = "yard", name = "城东废品站", price = { 0.10, 0.25 }, floor = 0.55,
      inspect = 3, personality = { key = "greedy", patience = 3 } },
    { key = "market", name = "电脑城", mode = "new", price = { 0.55, 0.65 },
      floor = 0.95, inspect = 0, canTest = true,
      personality = { key = "steady", patience = 4 } },
}
local PLACE_BY_KEY = {}
for _, p in ipairs(PLACES) do PLACE_BY_KEY[p.key] = p end

-- 旧版手机/笔记本/显示器/打印机品类已整体下线：全站只保留 PC 整机 + PC 六大类散件
local KINDS = {
    { key = "pc", name = "台式主机", buy = 120, sell = 560, fix = 80, junk = 130,
      icon = "assets/image/icon_pc.png", feel = "沉，机箱里哗啦响",
      faults = { "电源烧了", "硬盘有坏道", "主板虚焊", "风扇卡死", "内存条坏" } },
}

local KIND_BY_KEY = {}
for _, k in ipairs(KINDS) do KIND_BY_KEY[k.key] = k end

local RENT = 0
local G = { money = 50, day = 1, ap = 5, apMax = 5, screen = "shop", shopLv = 1,
    msg = "", own = {},
    rep = 0, place = "yard", firstDay = true, communityUnlocked = false,
    marketFactors = {}, trends = {}, warranty = {}, nightWarrantyDone = false, goal = nil,
    dailyEvent = nil, eventCustomerBonus = 0, eventMarketFactor = 1.0, eventNote = "",
    skill = 0, skillXp = 0,
    tools = {}, partsStock = {}, partsInv = {}, partSeq = 0,
    assemblyUnlocked = true,
    firstBuildDone = false, buildOrder = nil, orderSeq = 0, lastOrderDay = 0,
    uiScale = 1.0, sfxMuted = false, bgmMuted = false, stockTab = "machines",
    partsFilter = "all", marketPartsKind = "pc", marketSlot = "cpu",
    led = { buy = 0, parts = 0, income = 0, tools = 0, ad = 0, shop = 0, afterSale = 0, rent = 0, event = 0 },
    rentPaid = false, rentDebt = 0, rareFound = 0, lastShopLevel = 1, levelUp = nil,
    showcase = {}, benchItem = nil, openedToday = false, tutorialDone = false,
    coffeeToday = 0, svcOpened = false, svcItem = nil,
    display = {}, slots = 3, facade = 1, rumor = nil, rumorFor = 0,
    frontGuest = nil, marketFavor = 0, marketChatDay = 0,
    marketCounter = "hi", yangSlot = "cpu", afterSaleOffer = nil,
    visitedMarketToday = false, visitedUsedToday = false, visitedYardToday = false,
    soldToday = 0, usedOffers = nil, usedOfferDay = 0, deliver = nil,
    starterGiven = false, firstFrontDone = false, dex = {}, dexCount = 0,
    birdDate = nil, birdToday = false, yardFirstDone = false, yardVisitMachine = false, yardSel = 1,
    tutStep = 0, tutSawMarket = false,
    adsToday = false, confirmClear = false, confirmReset = false }

local function newGoal()
    -- 第一天只要求开张，别把新手吓跑；第二天起恢复到 2–3 台
    if G and G.day == 1 and not G.tutorialDone then
        return { kind = "sell", target = 1, progress = 0, reward = 160, done = false, first = true }
    end
    local target = 2 + ((rnd() < 0.35) and 1 or 0)
    return { kind = "sell", target = target, progress = 0, reward = 120 + target * 60, done = false }
end

local function todayKey()
    local ok, d = pcall(os.date, "%Y-%m-%d")
    if ok and d then return d end
    return tostring(math.floor(os.time() / 86400))
end

-- 店铺等级：提升体力上限、预算台阶，并推进年代（Lv1=T1 .. Lv4=T4，不再限制客流）
local SHOP_LEVELS = {
    { lv = 1, name = "街边小摊", cost = 0,
      apMax = 5, guests = 3, tierMax = 1, budgetMin = 650, budgetMax = 1600,
      budgetStep = 50, rent = 35 },
    { lv = 2, name = "社区维修间", cost = 1500,
      apMax = 6, guests = 4, tierMax = 2, budgetMin = 1900, budgetMax = 3400,
      budgetStep = 100, rent = 90 },
    { lv = 3, name = "电脑城熟脸", cost = 5000,
      apMax = 7, guests = 5, tierMax = 3, budgetMin = 4000, budgetMax = 6800,
      budgetStep = 200, rent = 220 },
    { lv = 4, name = "旗舰装机馆", cost = 12000,
      apMax = 8, guests = 6, tierMax = 4, budgetMin = 7500, budgetMax = 20000,
      budgetStep = 250, rent = 480 },
}
local function shopLevelDef(lv)
    lv = math.max(1, math.min(#SHOP_LEVELS, lv or 1))
    return SHOP_LEVELS[lv], lv
end
local function shopLevel()
    local d, lv = shopLevelDef(G.shopLv or 1)
    return lv, d.name
end
local function rentForDay(day)
    if (day or 1) <= 1 then return 0 end
    return shopLevelDef(shopLevel()).rent or 35
end
-- 房租水电：留最少 50 币周转，不够的记欠租；付清当日房租后若现金超 100 币，自动偿还往日欠租
function chargeRent()
    local rent = rentForDay(G.day)
    local paid = math.min(rent, math.max(0, (G.money or 0) - 50))
    G.money = math.max(0, (G.money or 0) - paid)
    G.led.rent = (G.led.rent or 0) + paid
    local repaid = 0
    if rent > paid then
        G.rentDebt = (G.rentDebt or 0) + (rent - paid)
    elseif (G.rentDebt or 0) > 0 and (G.money or 0) > 100 then
        repaid = math.min(G.rentDebt, G.money - 100)
        G.money = G.money - repaid
        G.rentDebt = G.rentDebt - repaid
        G.led.rent = (G.led.rent or 0) + repaid
    end
    G.rentRepaidToday = repaid
    return paid, rent, repaid
end
local function apMaxForLevel(lv) return shopLevelDef(lv).apMax end
local function eraTierMax(lv) return shopLevelDef(lv).tierMax end
-- 年代推进：Lv1=T1 / Lv2=T2 / Lv3=T3 / Lv4=T4；T0 只做淘汰底仓，洋垃圾单独成区
local ERA_INDEX = { T0 = 0, T1 = 1, T2 = 2, T3 = 3, T4 = 4, yang = 9 }
local function eraIndex(era)
    return ERA_INDEX[era] or 0
end
local function eraOfLevel(lv)
    return "T" .. math.max(1, math.min(4, lv or 1))
end
local function hwEraOk(hw, maxEra)
    return hw and hw.channel ~= "yang" and eraIndex(hw.era) <= (maxEra or 0)
end
local function eraBudget(lv, day)
    local d = shopLevelDef(lv)
    if (lv or 1) == 1 and (day or 1) == 1 then return 1000 + rnd(6) * 100 end
    local step = d.budgetStep or 100
    local steps = math.max(0, math.floor((d.budgetMax - d.budgetMin) / step))
    return d.budgetMin + (rnd(steps + 1) - 1) * step
end
-- 拆机工位不再按天限制（第一阶段减负）

local function skillLabel()
    local s = G.skill or 0
    return (s <= 0) and "见习" or ("Lv" .. s)
end

-- 修理/通电都算练手：成功 +2，失败 +1；每 5 点升一级，等级直接加修理成功率
function addSkillXp(n)
    G.skillXp = (G.skillXp or 0) + (n or 1)
    local extra = ""
    while G.skillXp >= 5 and (G.skill or 0) < 20 do
        G.skillXp = G.skillXp - 5
        G.skill = math.min(20, (G.skill or 0) + 1)
        extra = extra .. " 手艺升到 Lv" .. G.skill .. "。"
    end
    if (G.skill or 0) >= 20 then G.skillXp = math.min(G.skillXp, 4) end
    return extra
end

local function checkShopLevelUp()
    local lv, name = shopLevel()
    G.apMax = apMaxForLevel(lv)
    if (G.lastShopLevel or 1) < lv then
        G.lastShopLevel = lv
        G.levelUp = { lv = lv, name = name }
        if lv >= 2 then G.slots = math.max(G.slots or 3, 4) end
    end
    G.lastShopLevel = lv
end

-- 整机售价档位：用于给维修/组装挑同档配件
local SELL_TIERS = { 1200, 3400, 7200, 99999 }
local function sellTier(sell)
    sell = sell or 600
    for i, v in ipairs(SELL_TIERS) do
        if sell <= v then return i end
    end
    return 7
end
local RUMORS = tryRequire("data/rumors", {})

local TOOLS = {
    { key = "air", group = "清灰", name = "橡皮擦+小毛刷", price = 180,
      short = "清灰 +3 成色，小毛病一眼看穿", ico = "ico_toolBrush.png",
      desc = "擦擦金手指，清灰时成色多加 3 点，小毛病一眼看透" },
    { key = "turbine", group = "清灰", name = "涡轮小吹风机", price = 650,
      short = "清灰 +5，修机成功率 +10%", ico = "ico_power.png",
      desc = "呼呼一吹积灰全飞，清灰成色 +5，修机成功率 +10%" },
    { key = "ultrasonic", group = "清灰", name = "超声波洗板机", price = 1800,
      short = "清灰 +10，修机成功率 +8%", ico = "ico_trashcan.png",
      desc = "老古董泡个澡直接翻新，清灰成色 +10，修机成功率 +8%" },
    { key = "meter", group = "检测", name = "指针万用表", price = 380,
      short = "通电点亮率 +3%", ico = "ico_cpu.png",
      desc = "先测短路再通电，通电点亮率 +3%，少闻几回焦糊味" },
    { key = "diagcard", group = "检测", name = "主板诊断卡", price = 900,
      short = "工作台与装机点亮率 +5%", ico = "ico_menuGrid.png",
      desc = "滴滴两声报代码，工作台和装机点亮率 +5%" },
    { key = "infrared", group = "检测", name = "红外测温枪", price = 2000,
      short = "点亮率再 +8%", ico = "ico_warning.png",
      desc = "哪个芯片发烧一扫就红，点亮率 +8%，大概率不翻车" },
    { key = "tape", group = "装机", name = "扎带热缩管套装", price = 120,
      short = "修理与装机卖价 +3%", ico = "ico_wrench.png",
      desc = "走线理得像豆腐块，修理和装机成品卖价 +3%" },
    { key = "grease", group = "装机", name = "防静电硅脂套装", price = 520,
      short = "修机成功率 +8%", ico = "ico_toolBrush.png",
      desc = "涂平不手抖，修机成功率 +8%" },
    { key = "rgb", group = "装机", name = "RGB 试机展示架", price = 1500,
      short = "装机点亮率 +3%，售价 +5%", ico = "icon_pc_rgb.png",
      desc = "灯一亮身价翻倍，装机点亮率 +3%，售价 +5%" },
    { key = "ledger", group = "生意", name = "牛皮纸记账本", price = 260,
      short = "每笔成交多赚 3%", ico = "ico_coin.png",
      desc = "账算得比谁都精，每笔成交多赚 3%" },
    { key = "marketbook", group = "生意", name = "电脑城行情小抄", price = 800,
      short = "电脑城新件便宜 4%", ico = "ico_coin.png",
      desc = "档口全价表烂熟于心，电脑城买新件便宜 4%" },
    { key = "vipcard", group = "生意", name = "老陈贵宾卡", price = 2200,
      short = "老陈好感直接 +10", ico = "ico_medal1.png",
      desc = "在老陈二手档直接好感 +10，砍成自家兄弟价" },
}

local function pickCase(k, place)
    local r = rnd()
    if r < 0.30 then return "sideglass"
    elseif r < 0.75 then return "solid"
    elseif r < 0.95 then return "brand"
    else return "server" end
end

local function rollTest(place)
    local t = (place and place.test) or { ok = 0.35, flaky = 0.15, dead = 0.50 }
    local r = rnd()
    if r < (t.ok or 0.35) then return "ok" end
    if r < (t.ok or 0.35) + (t.flaky or 0.15) then return "flaky" end
    return "dead"
end

local function newItem(k, place)
    place = place or PLACE_BY_KEY[G.place] or PLACES[1]
    local pm = (place and place.kindPrice and place.kindPrice[k.key])
        or (place and place.price) or { 0.10, 0.25 }
    local it = { kind = k, place = (place and place.key) or "yard",
        sell = math.floor(k.sell * (0.85 + rnd() * 0.4)),
        fix = math.floor(k.fix * (0.7 + rnd() * 0.8)),
        junk = 0,
        faults = {}, revealed = {}, checked = {}, state = "yard",
        inspectMax = (place and place.inspect) or 3,
        tested = false, testResult = nil, rare = false, cleaned = false }
    if not (place and place.mode == "new") then
        local ml = MODELS[k.key]
        if ml and #ml > 0 then
            it.model = ml[rnd(#ml)]
            -- 旧货按二手行情打折，PC 整机最不值钱
            local used = { 0.18, 0.32 }
            it.sell = math.floor(it.model.sell * (used[1] + rnd() * (used[2] - used[1])))
        end
    end
    it.junk = math.floor(it.sell * (0.08 + rnd() * 0.07))
    it.ask = math.floor(it.sell * (pm[1] + rnd() * (pm[2] - pm[1])))
    if it.ask < 15 then it.ask = 15 end
    it.price = it.ask
    it.floor = math.floor(it.ask * ((place and place.floor) or 0.55))
    local perk = place and place.personality
    if perk and perk.key == "steady" then
        it.ask = math.floor(it.ask * 0.98)
        it.price = it.ask
        it.floor = it.ask
    elseif perk and perk.key == "timid" and G.rep >= 12 then
        it.ask = math.floor(it.ask * 0.95)
        it.price = it.ask
        it.floor = it.ask
    end
    -- 废品站的 PC 按铁价/重量收，老板不看配置；这正是捡漏的信息差
    if place and place.key == "yard" and k.key == "pc" then
        it.weight = 6.5 + rnd() * 5.5
        it.scrapPrice = math.max(25, math.floor(it.weight * 4 + 8 + rnd() * 12))
        it.ask = it.scrapPrice
        it.price = it.ask
        it.floor = it.ask
    end
    local per = place and place.personality
    it.patience = (per and per.patience) or 3
    it.patMax = it.patience
    it.case = pickCase(k, place)
    if it.case == "server" then it.gpu = "none"
    elseif rnd() < 0.22 then it.gpu = "high"
    elseif rnd() < 0.55 then it.gpu = "low"
    else it.gpu = "none" end
    it.psu = (rnd() < 0.35) and "good" or "junk"
    it.opened = rnd() < 0.40
    it.dirty = rnd() < 0.65
    it.old = rnd() < 0.60
    it.testResult = rollTest(place)
    local ct = place and place.canTest
    if ct == true or (type(ct) == "number" and rnd() < ct) then it.tested = true end
    return it
end

-- ===== 拆机台：部件数据与实例 =====
local PARTS = tryRequire("data/parts", {})
local function pcPartDef(kind, slot)
    local d = PARTS and PARTS[kind or "pc"]
    for _, v in ipairs((d and d.parts) or {}) do
        if v.key == slot then return v end
    end
    return nil
end
local FAULTS = {
    bulge = { name = "鼓包", fixable = false, risk = 0.00, verb = "换" },
    burnt = { name = "烧黑", fixable = true,  risk = 0.15, verb = "修理" },
    cut   = { name = "断线", fixable = true,  risk = 0.08, verb = "修理" },
    worn  = { name = "磨损", fixable = true,  risk = 0.10, verb = "修理" },
    oxid  = { name = "氧化", fixable = true,  risk = 0.05, verb = "修理" },
}
local FAULT_NOTE = {
    bulge = "电容顶起来一块，修不了只能换",
    burnt = "板子发黑飘焦味，得看手法救",
    cut   = "铜丝翘着，接一接兴许还有救",
    worn  = "金手指磨秃了，晃一下就接触不良",
    oxid  = "接口一圈绿锈，刷刷看能不能救",
}

local BA = { busy = false }
local NOW, AFTER = 0, {}

local function after(delay, fn)
    AFTER[#AFTER + 1] = { at = NOW + (delay or 0), fn = fn }
end

local function deferRender()
    G.pendingRender = true
end

local function bpin(w, style)
    if w and w.SetStyle then w:SetStyle(style) end
end

local function btween(w, kf, dur, easing, final)
    if not w then return end
    w:Animate {
        keyframes = kf,
        duration = dur or 0.3,
        easing = easing or "easeOut",
        fillMode = "both",
        onComplete = final and function() bpin(w, final) end or nil,
    }
end

local function hardwareFor(cat, key, sell)
    local list = HARDWARE[cat] and HARDWARE[cat][key]
    if not list then return nil end
    -- 新表按 tier 分档；整机内部件只从当前时代及更早的件里挑，洋垃圾不混进普通整机
    local tier = sellTier(sell)
    local maxEra = (cat == "pc") and shopLevel() or 4
    local pool, fallback = {}, {}
    for _, h in ipairs(list) do
        if hwEraOk(h, maxEra) then
            if h.tier == tier then pool[#pool + 1] = h end
            if (h.tier or 1) <= tier then fallback[#fallback + 1] = h end
        end
    end
    if #pool > 0 then return pool[rnd(#pool)] end
    if #fallback > 0 then return fallback[rnd(#fallback)] end
    for _, h in ipairs(list) do
        if hwEraOk(h, maxEra) then return h end
    end
    return list[#list]
end

function applyHwToPart(p, hw)
    if not hw then return end
    p.model = hw.name
    p.name = hw.name
    p.price = hw.price
    p.year = hw.year
    p.tier = hw.tier
    p.used = hw.used
    p.platform = hw.platform
    p.mem = hw.mem
    p.era = hw.era
    p.channel = hw.channel
    p.tdp = hw.tdp
    p.watt = hw.watt
    p.noIgpu = hw.noIgpu and true or false
    p.noDisplayOut = hw.noDisplayOut and true or false
    p.legend = hw.legend and true or false
    p.lore = hw.lore
end

local function newBench(it, mode)
    local d = PARTS[it.kind.key]
    if not d then return nil end
    local b = { step = "shell", sub = 1, parts = {}, result = nil, metered = false }
    local scale = math.max(0.55, math.min(2.4, (it.sell or 600) / 1200))
    for _, pd in ipairs(d.parts) do
        local hw = hardwareFor(it.kind.key, pd.key, it.sell)
        b.parts[#b.parts + 1] = {
            key = pd.key, name = pd.name, model = hw and hw.name or nil,
            x = pd.x, y = pd.y,
            price = hw and hw.price or math.floor(pd.price * scale),
            year = hw and hw.year or nil,
            tier = hw and hw.tier or nil,
            used = hw and hw.used or nil,
            platform = hw and hw.platform or nil,
            mem = hw and hw.mem or nil,
            era = hw and hw.era or nil,
            channel = hw and hw.channel or nil,
            tdp = hw and hw.tdp or nil,
            watt = hw and hw.watt or nil,
            noIgpu = hw and hw.noIgpu and true or false,
            noDisplayOut = hw and hw.noDisplayOut and true or false,
            legend = hw and hw.legend and true or false,
            lore = hw and hw.lore or "",
            faults = pd.faults, seen = false, replaced = false, repaired = false,
            fault = nil, hidden = false,
        }
    end
    -- PC 的 CPU/主板/内存必须同平台同代次，不能生成一台“插不上”的机器
    if it.kind.key == "pc" then
        local tier = sellTier(it.sell)
        local lv = shopLevel()
        local cands = {}
        local function cpuList() 
            local out = {}
            for _, cpu in ipairs(HARDWARE.pc and HARDWARE.pc.cpu or {}) do
                if hwEraOk(cpu, lv) then out[#out + 1] = cpu end
            end
            return out
        end
        local function mbList()
            local out = {}
            for _, mb in ipairs(HARDWARE.pc and HARDWARE.pc.mb or {}) do
                if hwEraOk(mb, lv) then out[#out + 1] = mb end
            end
            return out
        end
        local function ramList()
            local out = {}
            for _, ram in ipairs(HARDWARE.pc and HARDWARE.pc.ram or {}) do
                if hwEraOk(ram, lv) then out[#out + 1] = ram end
            end
            return out
        end
        local cpus, mbs, rams = cpuList(), mbList(), ramList()
        for _, cpu in ipairs(cpus) do
            if cpu.tier == tier then
                for _, mb in ipairs(mbs) do
                    if mb.tier == tier and mb.platform == cpu.platform then
                        for _, ram in ipairs(rams) do
                            if ram.tier == tier and ram.mem == mb.mem then
                                cands[#cands + 1] = { cpu = cpu, mb = mb, ram = ram }
                            end
                        end
                    end
                end
            end
        end
        if #cands == 0 then
            for _, cpu in ipairs(cpus) do
                for _, mb in ipairs(mbs) do
                    if mb.platform == cpu.platform then
                        for _, ram in ipairs(rams) do
                            if ram.mem == mb.mem then
                                cands[#cands + 1] = { cpu = cpu, mb = mb, ram = ram }
                            end
                        end
                    end
                end
            end
        end
        if #cands > 0 then
            local c = cands[rnd(#cands)]
            for _, p in ipairs(b.parts) do
                if p.key == "cpu" then applyHwToPart(p, c.cpu)
                elseif p.key == "mb" then applyHwToPart(p, c.mb)
                elseif p.key == "ram" then applyHwToPart(p, c.ram) end
            end
        end
        -- 无输出矿卡必须配带核显的 U；生成整机时直接换掉不合规组合
        local cpuPart, gpuPart = nil, nil
        for _, p in ipairs(b.parts) do
            if p.key == "cpu" then cpuPart = p
            elseif p.key == "gpu" then gpuPart = p end
        end
        if cpuPart and gpuPart and cpuPart.noIgpu and gpuPart.noDisplayOut then
            local igpu
            for _, h in ipairs(HARDWARE.pc and HARDWARE.pc.cpu or {}) do
                if hwEraOk(h, lv) and not h.noIgpu and h.tier == (cpuPart.tier or 1)
                    and h.platform == cpuPart.platform then
                    igpu = h; break
                end
            end
            if igpu then applyHwToPart(cpuPart, igpu) end
        end
        -- 电源必须留 20% 余量：生成整机时自动换成够瓦数的，避免一上台就跳闸卡死
        local needPower, psuPart = 0, nil
        for _, p in ipairs(b.parts) do
            if p.key == "psu" then psuPart = p
            else needPower = needPower + partPower(p) end
        end
        if psuPart and psuWatt(psuPart) < math.floor(needPower * 1.2) then
            local best
            for _, h in ipairs(HARDWARE.pc and HARDWARE.pc.psu or {}) do
                if hwEraOk(h, lv) and (h.watt or 0) >= math.floor(needPower * 1.2) then
                    if not best or (h.watt or 0) < (best.watt or 0) then best = h end
                end
            end
            if best then applyHwToPart(psuPart, best) end
        end
    end
    -- 故障数量按测试结果来：flaky 只坏一个便宜件，dead 可能坏两个
    local n = 1
    if mode == "dead" then
        n = 1 + ((rnd() < 0.55) and 1 or 0)
    elseif mode ~= "flaky" then
        n = 1 + ((rnd() < 0.40) and 1 or 0)
    end
    if it.wet then n = n + 1 end
    for _ = 1, n do
        local total = 0
        for _, p in ipairs(b.parts) do
            if not p.fault then
                local w
                if mode == "dead" then
                    w = math.max(10, p.price)
                else
                    w = math.max(10, math.floor(100000 / math.max(1, p.price)))
                end
                total = total + w
            end
        end
        if total <= 0 then break end
        local r = rnd() * total
        local choice
        for _, p in ipairs(b.parts) do
            if not p.fault then
                local w
                if mode == "dead" then
                    w = math.max(10, p.price)
                else
                    w = math.max(10, math.floor(100000 / math.max(1, p.price)))
                end
                r = r - w
                if r <= 0 then choice = p break end
            end
        end
        choice = choice or b.parts[1]
        choice.fault = choice.faults[rnd(#choice.faults)]
    end
    -- 暗病：flaky 一半，其余四分之一
    local hiddenChance = (mode == "flaky") and 0.50 or ((mode == "dead") and 0.15 or 0.25)
    if rnd() < hiddenChance then
        local cand = {}
        for _, p in ipairs(b.parts) do
            if not p.fault then cand[#cand + 1] = p end
        end
        if #cand > 0 then
            local p = cand[rnd(#cand)]
            p.fault = p.faults[rnd(#p.faults)]
            p.hidden = true
        end
    end
    if it.wet then
        for _, p in ipairs(b.parts) do
            if not p.fault then p.fault = "oxid" break end
        end
    end
    return b
end

-- ===== 配件实例：拆机产出、配件仓、自由装机共用 =====
local PART_SLOT_NAMES = {
    pc = { cpu = "CPU", mb = "主板", ram = "内存", gpu = "显卡", hdd = "硬盘", psu = "电源" },
    nb = { mb = "主板", ram = "内存", cool = "散热", hdd = "硬盘", bat = "电池" },
    ph = { lcd = "屏幕", mb = "主板", bat = "电池", cam = "摄像头", shell = "外壳" },
}
local ASSEMBLY_SLOTS = {
    pc = { "cpu", "mb", "ram", "gpu", "hdd", "psu" },
    nb = { "mb", "ram", "cool", "hdd", "bat" },
    ph = { "lcd", "mb", "bat", "cam", "shell" },
}
local PART_ICONS = {
    cpu = "assets/image/part_cpu.png",
    mb = "assets/image/part_mb.png",
    ram = "assets/image/part_ram.png",
    gpu = "assets/image/part_gpu.png",
    hdd = "assets/image/part_hdd.png",
    psu = "assets/image/part_psu.png",
}
function partIcon(kind, slot)
    return PART_ICONS[slot] or "assets/image/icon_pc.png"
end
function partSlotName(kind, slot)
    return (PART_SLOT_NAMES[kind] and PART_SLOT_NAMES[kind][slot]) or slot
end
function partQuality(p)
    local q = p.quality or (40 + (p.tier or 1) * 8)
    if p.fault then
        local f = FAULTS[p.fault]
        q = q - (f and (f.name == "鼓包" and 22 or 14) or 12)
    end
    return math.max(5, math.min(100, q))
end

GRADE_GREEN = { name = "入门", col = { 96, 208, 132, 255 } }
GRADE_BLUE = { name = "主流", col = { 88, 148, 228, 255 } }
GRADE_PURPLE = { name = "进阶", col = { 176, 132, 228, 255 } }
GRADE_GOLD = { name = "旗舰", col = { 245, 183, 59, 255 } }
function partGrade(p)
    local t = p.tier or 1
    if t <= 1 then return GRADE_GREEN end
    if t <= 2 then return GRADE_BLUE end
    if t <= 3 then return GRADE_PURPLE end
    return GRADE_GOLD
end

function psuWatt(p)
    if p and p.watt and p.watt > 0 then return p.watt end
    local s = (p and (p.model or p.name)) or ""
    local n = tonumber(string.match(s, "(%d+)W"))
    if n then return n end
    local map = { 300, 400, 500, 550, 650, 750, 850, 1000, 1200 }
    return map[math.min(p and p.tier or 1, #map)] or 300
end

PART_POWER = {
    cpu = { 65, 75, 95, 110, 125, 150, 180 },
    mb  = { 30, 40, 45, 50, 55, 65, 75 },
    ram = { 5, 6, 7, 8, 9, 10, 12 },
    gpu = { 75, 120, 160, 200, 250, 300, 350 },
    hdd = { 8, 8, 8, 10, 10, 10, 12 },
}
function partPower(p)
    if not p or (p.slot or p.key) == "psu" then return 0 end
    if p.tdp and p.tdp > 0 then return p.tdp end
    local arr = PART_POWER[p.slot or p.key]
    if not arr then return 0 end
    return arr[math.min(p.tier or 1, #arr)] or 0
end

function partScore(p)
    local t = p.tier or 1
    local q = partQuality(p)
    local base = t * 100 + q * 2
    if p.slot == "psu" then base = t * 60 + q end
    if p.slot == "hdd" then base = t * 80 + q end
    return math.floor(base)
end

-- 真正的新件：电脑城全新柜台买来、没修过、没翻新
function partIsGenuineNew(p)
    return p and p.source == "market" and not p.repaired
        and p.condition ~= "used" and not p.polished
end
-- 配件诚实价：全新件薄利 +12%；二手/翻新件优先按配件自身 used 字段（保值率已写进硬件表）
function partHonestPrice(p)
    if not p then return 1 end
    if partIsGenuineNew(p) then
        return math.max(1, math.floor((p.price or 50) * 1.12))
    end
    local u = p.used or math.floor((p.price or 50) * 0.52)
    local qMult = 1.16 + 0.16 * math.max(0, (partQuality(p) - 40) / 60)
    local v = u * qMult
    if p.repaired then v = v * 0.92 end
    return math.max(1, math.floor(v))
end
-- 散件上门安装调试手工费：35~45 币，同一件稳定不跳价
function partInstallFee(p)
    return 35 + ((p and (p.uid or 0)) or 0) % 11
end
-- 当全新卖的目标参考价
function partNewRefPrice(p)
    if not p then return 1 end
    local hp = partHonestPrice(p)
    return math.max(hp + 10, math.floor((p.price or math.floor(hp * 1.6)) * 1.10))
end
-- 一台整机的统一估值：诚实价 / 全新参考价 / 平均成色 / 旧件数 / 修过件数
function buildValuation(partsList, applyTools)
    local honestSum, newRefSum, qsum, usedCount, repairedCount, n = 0, 0, 0, 0, 0, 0
    for _, p in ipairs(partsList or {}) do
        n = n + 1
        local hp = partHonestPrice(p)
        honestSum = honestSum + hp
        newRefSum = newRefSum + math.max(hp, math.floor((p.price or p.used or 50) * 1.12))
        qsum = qsum + partQuality(p)
        if not partIsGenuineNew(p) then usedCount = usedCount + 1 end
        if p.repaired then repairedCount = repairedCount + 1 end
    end
    if applyTools then
        if G.tools and G.tools.tape then
            honestSum = honestSum * 1.03
            newRefSum = newRefSum * 1.03
        end
        if G.tools and G.tools.rgb then
            honestSum = honestSum * 1.05
            newRefSum = newRefSum * 1.05
        end
    end
    local honest = math.max(120, math.floor(honestSum))
    return {
        honest = honest,
        newRef = math.max(honest, math.floor(newRefSum)),
        avgQuality = (n > 0) and (qsum / n) or 0,
        usedCount = usedCount,
        repairedCount = repairedCount,
    }
end
function addPart(p)
    G.partsInv = G.partsInv or {}
    G.partSeq = (G.partSeq or 0) + 1
    p.uid = p.uid or G.partSeq
    p.quality = p.quality or (40 + (p.tier or 1) * 8)
    G.partsInv[#G.partsInv + 1] = p
    G.dex = G.dex or {}
    if p.model and not G.dex[p.model] then
        G.dex[p.model] = true
        G.dexCount = (G.dexCount or 0) + 1
    end
    return p
end

-- 新手开局：150 币 + 仓库里一台积灰待修旧整机（不再白送 6 个散件）
-- 新手开局：0 整机、50 币、只带 1 条入门内存，第 1 天走强制引导
function giveStarter()
    if G.starterGiven then return end
    G.starterGiven = true
    G.money = 50
    G.own = {}
    G.svcItem = nil
    G.partsInv = G.partsInv or {}
    local hw = HARDWARE.pc and HARDWARE.pc.ram and HARDWARE.pc.ram[1]
    if hw then
        addPart({ kind = "pc", slot = "ram", name = hw.name, model = hw.name,
            platform = hw.platform, mem = hw.mem, year = hw.year, tier = hw.tier,
            price = hw.price, used = hw.used, quality = 88,
            source = "used", condition = "used",
            era = hw.era, channel = hw.channel, tdp = hw.tdp, watt = hw.watt,
            noIgpu = hw.noIgpu and true or false,
            noDisplayOut = hw.noDisplayOut and true or false,
            legend = hw.legend and true or false, lore = hw.lore })
    end
    G.firstFrontDone = false
    G.firstBuildDone = false
    G.tutStep = 1
    G.tutSawMarket = false
    G.tutorialDone = false
end
function removePartByRef(p)
    for i = #G.partsInv, 1, -1 do
        if G.partsInv[i] == p then table.remove(G.partsInv, i); return true end
    end
    return false
end
-- 从配件仓拿一个同槽位的件（优先高质量）；修机换件用
function takePart(kind, slot)
    local best, bestIdx, bestQ = nil, nil, -1
    for i, p in ipairs(G.partsInv or {}) do
        -- 带故障的库存件不能当“换件”用：换上坏件等于白换，会把修坏的机器算成修好
        if p.kind == kind and p.slot == slot and not p.fault and not p.undetected then
            local q = partQuality(p)
            if q > bestQ then best, bestIdx, bestQ = p, i, q end
        end
    end
    if best then table.remove(G.partsInv, bestIdx); return best end
    return nil
end
function countParts(kind, slot)
    local n = 0
    for _, p in ipairs(G.partsInv or {}) do
        if p.kind == kind and p.slot == slot and not p.fault and not p.undetected then n = n + 1 end
    end
    return n
end
function randomHwPart(kind, slot, opts)
    opts = opts or {}
    local src = HARDWARE[kind] and HARDWARE[kind][slot] or {}
    local list = {}
    for _, hw in ipairs(src) do
        local ok = true
        if opts.maxTier and (hw.tier or 1) > opts.maxTier then ok = false end
        if opts.eraMax and eraIndex(hw.era) > opts.eraMax then ok = false end
        if opts.eraBelow and eraIndex(hw.era) >= opts.eraBelow then ok = false end
        if opts.channel and hw.channel ~= opts.channel then ok = false end
        if opts.noYang and hw.channel == "yang" then ok = false end
        if ok then list[#list + 1] = hw end
    end
    if #list == 0 then return nil end
    local hw = list[rnd(#list)]
    local p = {
        kind = kind, slot = slot, name = hw.name, model = hw.name,
        platform = hw.platform, mem = hw.mem, year = hw.year, tier = hw.tier,
        price = hw.price, used = hw.used or math.floor((hw.price or 0) * 0.55),
        quality = opts.quality or (80 + rnd(16)), source = opts.source or "used",
        era = hw.era, channel = hw.channel, tdp = hw.tdp, watt = hw.watt,
        noIgpu = hw.noIgpu and true or false,
        noDisplayOut = hw.noDisplayOut and true or false,
        legend = hw.legend and true or false, lore = hw.lore,
    }
    if opts.undetected then
        p.undetected = true
        p.dirty = true
        p.quality = opts.quality or (35 + rnd(55))
        if rnd() < (opts.faultChance or 0.22) then
            local def = pcPartDef(kind, slot)
            local faults = def and def.faults or {}
            if #faults > 0 then p.fault = faults[rnd(#faults)]; p.hidden = true end
        end
    end
    return p
end

function marketDiscount()
    -- 二手档只认好感折扣；行情小抄只对新件生效，贵宾卡靠好感 +10 说话
    local f = G.marketFavor or 0
    local d = 1.0
    if f >= 90 then d = 0.85 elseif f >= 60 then d = 0.90 elseif f >= 30 then d = 0.95 end
    return math.max(0.6, d)
end

function rollUsedOffers()
    local out = {}
    local lv = shopLevel()
    local favor = (G.marketFavor or 0) >= 50
    for idx = 1, 3 do
        local slot = ASSEMBLY_SLOTS.pc[rnd(#ASSEMBLY_SLOTS.pc)]
        local p
        if favor and idx == 1 then
            -- 老陈好感 ≥ 50：第 1 件专门给熟客留同代新退下来的高成色好货
            p = randomHwPart("pc", slot,
                { quality = 88 + rnd(10), source = "used", eraMax = lv, noYang = true })
            if p then p.favorPick = true end
        end
        if not p then
            -- 二手店默认收淘汰年代：Lv1 只有 T0，Lv2 才轮到 T1 新品退下来
            p = randomHwPart("pc", slot,
                { quality = 80 + rnd(16), source = "used", eraBelow = lv, noYang = true })
        end
        if p then out[#out + 1] = p end
    end
    return out
end

function partFromBench(it, p)
    local q = p.quality
    if not q then
        q = 40 + (p.tier or 1) * 8
        if p.replaced then q = 95
        elseif p.repaired then q = q - 12
        elseif p.fault then q = q - 18 end
    end
    return {
        kind = it.kind.key, slot = p.key, name = p.name, model = p.model,
        platform = p.platform, mem = p.mem, year = p.year, tier = p.tier,
        price = p.price, used = p.used or math.floor((p.price or 0) * 0.52),
        quality = math.max(5, math.min(100, q)),
        fault = (p.fault and not p.replaced and not p.repaired) and p.fault or nil,
        repairFailed = p.repairFailed and true or false,
        hidden = p.hidden or false,
        condition = p.condition,
        source = p.source or "scrap",
        era = p.era, channel = p.channel, tdp = p.tdp, watt = p.watt,
        noIgpu = p.noIgpu and true or false,
        noDisplayOut = p.noDisplayOut and true or false,
        legend = p.legend and true or false, lore = p.lore,
    }
end

local function ensureAssembledBench(it)
    if it.bench or not (it.assembled and it.build and it.build.parts) then return end
    local d = PARTS.pc
    if not d then return end
    local b = { step = "inside", sub = 1, parts = {}, result = nil, metered = false }
    for _, pd in ipairs(d.parts) do
        local bp
        for _, x in ipairs(it.build.parts) do if x.slot == pd.key then bp = x break end end
        local hw
        if bp and HARDWARE.pc and HARDWARE.pc[pd.key] then
            for _, h in ipairs(HARDWARE.pc[pd.key]) do
                if h.name == bp.name then hw = h break end
            end
        end
        local price = (bp and bp.price) or (hw and hw.price) or pd.price
        b.parts[#b.parts + 1] = {
            key = pd.key, name = pd.name,
            model = (bp and bp.name) or (hw and hw.name) or pd.name,
            x = pd.x, y = pd.y,
            price = price,
            used = (bp and bp.used) or (hw and hw.used) or math.floor(price * 0.52),
            year = (bp and bp.year) or (hw and hw.year),
            tier = (bp and bp.tier) or (hw and hw.tier) or 1,
            platform = (bp and bp.platform) or (hw and hw.platform),
            mem = (bp and bp.mem) or (hw and hw.mem),
            era = (bp and bp.era) or (hw and hw.era),
            channel = (bp and bp.channel) or (hw and hw.channel),
            tdp = (bp and bp.tdp) or (hw and hw.tdp),
            watt = (bp and bp.watt) or (hw and hw.watt),
            noIgpu = ((bp and bp.noIgpu) or (hw and hw.noIgpu)) and true or false,
            noDisplayOut = ((bp and bp.noDisplayOut) or (hw and hw.noDisplayOut)) and true or false,
            legend = ((bp and bp.legend) or (hw and hw.legend)) and true or false,
            lore = (bp and bp.lore) or (hw and hw.lore),
            quality = (bp and bp.quality) or 75,
            condition = bp and bp.condition,
            source = (bp and bp.source) or "scrap",
            faults = pd.faults, seen = true, replaced = false, repaired = false,
            fault = bp and bp.fault or nil, hidden = false,
        }
    end
    it.bench = b
end

-- 把一台整机拆成配件实例；返回件数
function harvestParts(it)
    if it.kind.key ~= "pc" then return 0 end
    ensureAssembledBench(it)
    if not it.bench then it.bench = newBench(it) end
    if not it.bench then return 0 end
    local n = 0
    for _, p in ipairs(it.bench.parts) do
        local part = partFromBench(it, p)
        addPart(part)
        n = n + 1
    end
    return n
end
function repairChance(p)
    -- 30% 起步；手艺每级 +3%，最多 +30%；工具按描述精确叠加
    local c = 0.30 + math.min(0.30, (G.skill or 0) * 0.03)
    if G.tools and G.tools.turbine then c = c + 0.10 end
    if G.tools and G.tools.ultrasonic then c = c + 0.08 end
    if G.tools and G.tools.grease then c = c + 0.08 end
    if p.fault == "burnt" then c = c - 0.08
    elseif p.fault == "cut" then c = c - 0.02
    elseif p.fault == "oxid" then c = c + 0.05 end
    return math.max(0.10, math.min(0.90, c))
end

function dismantleLabel(it)
    return "全拆成散件"
end

function catalogFor(kind, slot)
    local list = HARDWARE[kind] and HARDWARE[kind][slot] or {}
    local out = {}
    for _, h in ipairs(list) do out[#out + 1] = h end
    return out
end

local function weightedPick(w)
    local total = 0
    for _, v in pairs(w or {}) do total = total + v end
    if total <= 0 then return "pc" end
    local r = rnd() * total
    for k, v in pairs(w) do
        r = r - v
        if r <= 0 then return k end
    end
    return "pc"
end

local playSfx -- 前置声明：测试回调与音效预加载共用
local recomputeMachineStats -- 前置声明：测试点亮时重算整机参数

local function resolveTest(it)
    it.tested = true
    local r = it.testResult or "dead"
    if playSfx then playSfx("power", 1.0, 0.75) end
    if r == "ok" then
        it.state = "fixed"
        recomputeMachineStats(it)
        if playSfx then playSfx("repair_ok", 1.0, 0.6) end
        G.msg = "插电一次点亮！" .. ((it.model and it.model.name) or it.kind.name)
            .. " 状态良好，可以摆上展架卖了。"
    else
        it.state = "needfix"
        if not it.bench then it.bench = newBench(it, r) end
        if it.bench then it.bench.step = "shell" end
        if playSfx then playSfx("repair_fail", 0.92, 0.55) end
        G.msg = (r == "flaky") and "插电点亮了但不太稳，送去工作台排查暗病。"
            or "插电没反应，有部件坏了，上工作台拆开修。"
    end
    if render then render() end
    return r
end

-- ===== 每日随机事件 =====
local function rollDailyEvent()
    G.dailyEvent = nil
    G.eventCustomerBonus = 0
    G.eventMarketFactor = 1.0
    G.eventNote = ""
    if #EVENTS == 0 then return end
    local pool, total = {}, 0
    for _, e in ipairs(EVENTS) do
        if G.day >= (e.minDay or 1) then
            pool[#pool + 1] = e
            total = total + (e.weight or 10)
        end
    end
    if #pool == 0 or total <= 0 then return end
    local r = rnd() * total
    local ev = pool[#pool]
    for _, e in ipairs(pool) do
        r = r - (e.weight or 10)
        if r <= 0 then ev = e break end
    end
    G.dailyEvent = ev
    G.eventCustomerBonus = ev.customerBonus or 0
    G.eventMarketFactor = ev.marketFactor or 1.0
    local notes = {}
    if ev.money then
        G.money = math.max(0, G.money + ev.money)
        G.led.event = (G.led.event or 0) + ev.money
        notes[#notes + 1] = (ev.money > 0 and "进账 " or "支出 ") .. math.abs(ev.money) .. " 币"
    end
    if ev.rep then
        G.rep = math.max(0, G.rep + ev.rep)
        notes[#notes + 1] = "信誉 " .. (ev.rep > 0 and "+" or "") .. ev.rep
    end
    if ev.ap then
        G.ap = math.max(0, math.min(G.apMax, G.ap + ev.ap))
        notes[#notes + 1] = "行动点 " .. (ev.ap > 0 and "+" or "") .. ev.ap
    end
    if ev.stockKind and KIND_BY_KEY[ev.stockKind] then
        local cost = ev.stockPrice or 0
        if cost > 0 and G.money < cost then
            notes[#notes + 1] = "钱不够，货没接"
        else
            if cost > 0 then
                G.money = G.money - cost
                G.led.buy = G.led.buy + cost
                notes[#notes + 1] = "收了一台，" .. cost .. " 币"
            else
                notes[#notes + 1] = "白捡一台"
            end
            local it = newItem(KIND_BY_KEY[ev.stockKind], PLACE_BY_KEY["yard"])
            it.state = "new"
            it.place = "event"
            G.own[#G.own + 1] = it
        end
    end
    G.eventNote = table.concat(notes, " · ")
end

local function rollRumorFor(day)
    G.rumor = nil
    G.rumorFor = day or G.day
    if #RUMORS == 0 then return end
    local r = RUMORS[rnd(#RUMORS)]
    G.rumor = { pileKey = r.pile, text = r.text, find = r.find or 0.15, treasure = r.treasure or 0.03 }
end

local function rollRumor()
    rollRumorFor(G.day)
end

-- ===== 存档（本地 File + cjson，引擎自动按项目+用户隔离） =====
local SAVE_FILE = "save.json"
local SAVE_VER = 3

-- 旧存档兜底：修好/上架的整机如果缺跑分、功耗、旧件数，就从 build/bench 里的配件重新算
recomputeMachineStats = function(it)
    if not it or (it.state ~= "fixed" and it.state ~= "listed") then return end
    if it.score ~= nil and it.power ~= nil and it.usedPartCount ~= nil
        and it.newRefSell ~= nil and it.avgQuality ~= nil and it.repairedCount ~= nil then return end
    local parts = (it.build and it.build.parts) or (it.bench and it.bench.parts)
    if not parts or #parts == 0 then return end
    local score, power, used = 0, 0, 0
    for _, p in ipairs(parts) do
        local slot = p.slot or p.key
        local fp = { slot = slot, tier = p.tier or 1, quality = p.quality or 55, tdp = p.tdp }
        score = score + partScore(fp)
        if slot ~= "psu" then power = power + partPower(fp) end
        if p.source ~= "market" or p.condition == "used" then used = used + 1 end
    end
    it.score, it.power, it.usedPartCount = score, power, used
    local val = buildValuation(parts, true)
    if it.newRefSell == nil then it.newRefSell = val.newRef end
    if it.avgQuality == nil then it.avgQuality = val.avgQuality end
    if it.repairedCount == nil then it.repairedCount = val.repairedCount end
end

local function packItem(it)
    local r = { kind = it.kind.key, state = it.state, sell = it.sell, fix = it.fix, junk = it.junk,
        ask = it.ask, price = it.price, floor = it.floor, patience = it.patience,
        weight = it.weight, scrapPrice = it.scrapPrice,
        wet = it.wet or false, metered = it.metered or false, patMax = it.patMax,
        case = it.case, gpu = it.gpu, psu = it.psu,
        opened = it.opened and true or false, dirty = it.dirty and true or false,
        old = it.old and true or false, rare = it.rare and true or false,
        rareTreasure = it.rareTreasure and true or false,
        tested = it.tested and true or false, testResult = it.testResult,
        inspectMax = it.inspectMax, place = it.place, treasureNote = it.treasureNote,
        isNew = it.isNew and true or false, model = it.model, repairedCount = it.repairedCount,
        prevState = it.prevState,
        assembled = it.assembled and true or false, build = it.build,
        score = it.score, power = it.power, usedPartCount = it.usedPartCount,
        newRefSell = it.newRefSell, avgQuality = it.avgQuality,
        cleaned = it.cleaned and true or false, svcInit = it.svcInit and true or false,
        svcOpened = it.svcOpened and true or false,
        tutorialMachine = it.tutorialMachine and true or false,
        tutDirtyInit = it.tutDirtyInit and true or false,
        tutPrepared = it.tutPrepared and true or false,
        faults = {}, revealed = {}, clueSpots = {}, checkedSpots = {}, clues = {} }
    for _, f in ipairs(it.faults) do r.faults[#r.faults + 1] = f end
    for _, c in ipairs(it.revealed) do r.revealed[#r.revealed + 1] = c.txt end
    for sp, c in pairs(it.clueMap or {}) do
        r.clueSpots[#r.clueSpots + 1] = sp
        r.clues[#r.clues + 1] = { spot = sp, txt = c.txt, say = c.say, d = c.d }
    end
    for sp in pairs(it.checked or {}) do r.checkedSpots[#r.checkedSpots + 1] = sp end
    if it.bench then
        r.bench = { step = it.bench.step, sub = it.bench.sub, result = it.bench.result,
            metered = it.bench.metered, parts = {} }
        for _, p in ipairs(it.bench.parts) do
            r.bench.parts[#r.bench.parts + 1] = { key = p.key, fault = p.fault, hidden = p.hidden,
                price = p.price, model = p.model, year = p.year, tier = p.tier, used = p.used,
                platform = p.platform, mem = p.mem, quality = p.quality,
                condition = p.condition, source = p.source,
                era = p.era, channel = p.channel, tdp = p.tdp, watt = p.watt,
                noIgpu = p.noIgpu and true or false,
                noDisplayOut = p.noDisplayOut and true or false,
                legend = p.legend and true or false, lore = p.lore,
                seen = p.seen, replaced = p.replaced, repaired = p.repaired,
                repairFailed = p.repairFailed and true or false,
                dirtySlot = p.dirtySlot and true or false }
        end
    end
    return r
end

local function unpackItem(r)
    local k = KIND_BY_KEY[r.kind]
    if not k then return nil end
    local it = newItem(k)
    it.state = r.state or "new"
    it.sell = r.sell or it.sell
    it.fix = r.fix or it.fix
    it.junk = r.junk or it.junk
    it.ask = r.ask or it.ask
    it.price = r.price or it.ask
    it.floor = r.floor or it.floor
    it.weight = r.weight or it.weight
    it.scrapPrice = r.scrapPrice or it.scrapPrice
    it.patience = r.patience or it.patience
    it.wet = r.wet and true or false
    it.metered = r.metered and true or false
    it.patMax = r.patMax or it.patience
    it.case = r.case or it.case
    it.gpu = r.gpu or it.gpu
    it.psu = r.psu or it.psu
    it.opened = r.opened and true or false
    it.dirty = r.dirty and true or false
    it.old = r.old and true or false
    it.rare = r.rare and true or false
    it.rareTreasure = r.rareTreasure and true or false
    it.tested = r.tested and true or false
    it.testResult = r.testResult
    it.inspectMax = r.inspectMax or it.inspectMax
    it.place = r.place or it.place or "yard"
    it.treasureNote = r.treasureNote
    it.isNew = r.isNew and true or false
    it.assembled = r.assembled and true or false
    it.build = r.build
    it.score = r.score
    it.power = r.power
    it.usedPartCount = r.usedPartCount
    it.newRefSell = r.newRefSell
    it.avgQuality = r.avgQuality
    it.model = r.model
    it.repairedCount = r.repairedCount or 0
    it.prevState = r.prevState
    it.cleaned = r.cleaned and true or false
    it.svcInit = r.svcInit and true or false
    it.svcOpened = r.svcOpened and true or false
    it.tutorialMachine = r.tutorialMachine and true or false
    it.tutDirtyInit = r.tutDirtyInit and true or false
    it.tutPrepared = r.tutPrepared and true or false
    it.checked = {}
    for _, sp in ipairs(r.checkedSpots or {}) do it.checked[sp] = true end
    it.faults = {}
    for _, f in ipairs(r.faults or {}) do it.faults[#it.faults + 1] = f end
    it.clueMap = {}
    it.revealed = {}
    if r.bench and PARTS[it.kind.key] then
        local b = { step = r.bench.step or "inside", sub = r.bench.sub or 1,
            result = r.bench.result, metered = r.bench.metered or false, parts = {} }
        for _, pd in ipairs(PARTS[it.kind.key].parts) do
            local rp
            for _, q in ipairs(r.bench.parts or {}) do if q.key == pd.key then rp = q break end end
            b.parts[#b.parts + 1] = { key = pd.key, name = pd.name, x = pd.x, y = pd.y,
                price = (rp and rp.price) or pd.price, model = rp and rp.model or nil,
                year = rp and rp.year or nil, tier = rp and rp.tier or nil, used = rp and rp.used or nil,
                platform = rp and rp.platform or nil, mem = rp and rp.mem or nil,
                era = rp and rp.era or nil, channel = rp and rp.channel or nil,
                tdp = rp and rp.tdp or nil, watt = rp and rp.watt or nil,
                noIgpu = rp and rp.noIgpu and true or false,
                noDisplayOut = rp and rp.noDisplayOut and true or false,
                legend = rp and rp.legend and true or false,
                lore = rp and rp.lore or "",
                faults = pd.faults, seen = rp and rp.seen or false,
                quality = rp and rp.quality or nil,
                condition = rp and rp.condition or nil,
                source = rp and rp.source or nil,
                replaced = rp and rp.replaced or false,
                repaired = rp and rp.repaired or false, fault = rp and rp.fault or nil,
                hidden = rp and rp.hidden or false,
                repairFailed = rp and rp.repairFailed or false,
                dirtySlot = rp and rp.dirtySlot or false }
        end
        it.bench = b
    elseif it.state == "open" then
        it.bench = newBench(it)
        if it.bench then it.bench.step = "inside" end
    end
    recomputeMachineStats(it)
    return it
end

function packPart(p)
    return { kind = p.kind, slot = p.slot, name = p.name, model = p.model,
        platform = p.platform, mem = p.mem, year = p.year, tier = p.tier,
        price = p.price, used = p.used, quality = p.quality, fault = p.fault,
        hidden = p.hidden and true or false, source = p.source,
        condition = p.condition, repaired = p.repaired and true or false,
        polished = p.polished and true or false,
        undetected = p.undetected and true or false, dirty = p.dirty and true or false,
        rarePart = p.rarePart and true or false,
        cleanedFromScrap = p.cleanedFromScrap and true or false,
        repairFailed = p.repairFailed and true or false,
        isNew = p.isNew and true or false, uid = p.uid,
        era = p.era, channel = p.channel, tdp = p.tdp, watt = p.watt,
        noIgpu = p.noIgpu and true or false,
        noDisplayOut = p.noDisplayOut and true or false,
        legend = p.legend and true or false, lore = p.lore }
end

function unpackPart(r)
    if type(r) ~= "table" or not r.kind or not r.slot then return nil end
    return { kind = r.kind, slot = r.slot, name = r.name, model = r.model,
        platform = r.platform, mem = r.mem, year = r.year, tier = r.tier,
        price = r.price, used = r.used, quality = r.quality, fault = r.fault,
        hidden = r.hidden and true or false, source = r.source,
        condition = r.condition, repaired = r.repaired and true or false,
        polished = r.polished and true or false,
        undetected = r.undetected and true or false, dirty = r.dirty and true or false,
        rarePart = r.rarePart and true or false,
        cleanedFromScrap = r.cleanedFromScrap and true or false,
        repairFailed = r.repairFailed and true or false,
        isNew = r.isNew and true or false, uid = r.uid,
        era = r.era, channel = r.channel, tdp = r.tdp, watt = r.watt,
        noIgpu = r.noIgpu and true or false,
        noDisplayOut = r.noDisplayOut and true or false,
        legend = r.legend and true or false, lore = r.lore }
end

-- 旧档补字段：按型号回查新硬件表，补齐 tdp / watt / 传奇 / 无核显等元数据
local function backfillPartMeta(p)
    if type(p) ~= "table" then return p end
    if p.tdp and p.era then return p end
    local slot = p.slot or p.key
    local list = HARDWARE.pc and HARDWARE.pc[slot] or {}
    for _, hw in ipairs(list) do
        if hw.name == p.model or hw.name == p.name then
            p.era = p.era or hw.era
            p.channel = p.channel or hw.channel
            p.tdp = p.tdp or hw.tdp
            p.watt = p.watt or hw.watt
            p.noIgpu = hw.noIgpu and true or false
            p.noDisplayOut = hw.noDisplayOut and true or false
            p.legend = hw.legend and true or false
            p.lore = p.lore or hw.lore
            if p.used == nil then p.used = hw.used end
            return p
        end
    end
    p.noIgpu = p.noIgpu and true or false
    p.noDisplayOut = p.noDisplayOut and true or false
    p.legend = p.legend and true or false
    return p
end
local function backfillItemParts(it)
    if not it then return end
    for _, p in ipairs((it.bench and it.bench.parts) or {}) do backfillPartMeta(p) end
    for _, p in ipairs((it.build and it.build.parts) or {}) do backfillPartMeta(p) end
end

-- 存档写盘：先写 .tmp，把旧档留成 .bak，再换名顶上。
-- 直接覆盖写 save.json 的话，中途崩溃/掉电会留下一个截断的档，整局进度就没了。
local function writeSaveFile(txt)
    local function writeTo(path)
        local ok, wrote = pcall(function()
            local f = File(path, FILE_WRITE)
            if f and f:IsOpen() then f:WriteString(txt); f:Close(); return true end
            return false
        end)
        return (ok and wrote) and true or false
    end
    local tmp = SAVE_FILE .. ".tmp"
    if not writeTo(tmp) then
        -- 连临时档都写不出来（目录不可写等），只能直接覆盖，至少别什么都不写
        return writeTo(SAVE_FILE)
    end
    local okBak = pcall(function()
        if fileSystem:FileExists(SAVE_FILE) then
            fileSystem:Rename(SAVE_FILE, SAVE_FILE .. ".bak", true)
        end
    end)
    local okMove = pcall(function() fileSystem:Rename(tmp, SAVE_FILE, true) end)
    if okBak and okMove then return true end
    -- 引擎换名不可用时退化成直接覆盖，别把进度留在 .tmp 里
    local direct = writeTo(SAVE_FILE)
    pcall(function() fileSystem:Delete(tmp) end)
    return direct
end

-- 落盘请求：交互里只置脏标记，真正写盘由帧回调按节流节奏执行（见 ensureAnimTick）
local savePending, lastSaveAt = false, -999
local function requestSave()
    savePending = true
end

local function saveGame()
    if G.saving then return false end
    G.saving = true
    local okTime, nowTime = pcall(os.time)
    local offlineAt = okTime and nowTime or nil
    local d = { v = SAVE_VER, day = G.day, money = G.money, ap = G.ap, apMax = G.apMax,
        rel = nil, rep = G.rep, place = G.place, firstDay = G.firstDay, rentDebt = G.rentDebt,
        rareFound = G.rareFound, lastShopLevel = G.lastShopLevel, offlineAt = offlineAt,
        communityUnlocked = G.communityUnlocked, tutorialDone = G.tutorialDone,
        tutStep = G.tutStep or 0, tutSawMarket = G.tutSawMarket and true or false,
        visitedMarketToday = G.visitedMarketToday and true or false,
        visitedUsedToday = G.visitedUsedToday and true or false,
        visitedYardToday = G.visitedYardToday and true or false,
        marketCounter = G.marketCounter or "hi",
        yangSlot = G.yangSlot or "cpu",
        afterSaleOffer = G.afterSaleOffer,
        yardSel = G.yardSel or 1,
        marketFactors = G.marketFactors, trends = G.trends, warranty = G.warranty, goal = G.goal,
        partsStock = G.partsStock, partsInv = {}, partSeq = G.partSeq or 0,
        assemblyUnlocked = G.assemblyUnlocked and true or false,
        orderSeq = G.orderSeq, lastOrderDay = G.lastOrderDay,
        firstBuildDone = G.firstBuildDone and true or false,
        buildOrder = G.buildOrder, uiScale = G.uiScale,
        sfxMuted = G.sfxMuted and true or false, bgmMuted = G.bgmMuted and true or false,
        dailyEvent = G.dailyEvent, eventCustomerBonus = G.eventCustomerBonus,
        eventMarketFactor = G.eventMarketFactor, eventNote = G.eventNote,
        skill = G.skill, skillXp = G.skillXp,
        slots = G.slots, facade = G.facade, rumor = G.rumor, rumorFor = G.rumorFor or 0,
        marketFavor = G.marketFavor or 0, marketChatDay = G.marketChatDay or 0,
        soldToday = G.soldToday or 0,
        shopLv = G.shopLv or 1, starterGiven = G.starterGiven and true or false,
        coffeeToday = G.coffeeToday or 0, tutorialDone = G.tutorialDone and true or false,
        firstFrontDone = G.firstFrontDone and true or false,
        dexCount = G.dexCount or 0, birdDate = G.birdDate,
        yardFirstDone = G.yardFirstDone and true or false,
        yardVisitMachine = G.yardVisitMachine and true or false,
        adsToday = G.adsToday,
        openedToday = G.openedToday,
        tools = G.tools, led = G.led, msg = G.msg,
        own = {}, shelf = {}, showcase = {} }
    for _, it in ipairs(G.own) do d.own[#d.own + 1] = packItem(it) end
    for _, e in ipairs(G.display) do
        local pk = packItem(e.it); pk.listPrice = e.price; d.shelf[#d.shelf + 1] = pk
    end
    for _, it in ipairs(G.showcase) do d.showcase[#d.showcase + 1] = packItem(it) end
    for _, p in ipairs(G.partsInv or {}) do
        d.partsInv[#d.partsInv + 1] = packPart(p)
    end
    -- 废品站当天 3 处结果必须进档，退游重进不能重刷
    if G.yardSpots then
        d.yardSpots = {}
        for _, sp in ipairs(G.yardSpots) do
            local rec = { key = sp.key, name = sp.name, hint = sp.hint, btn = sp.btn,
                searched = sp.searched and true or false, bought = sp.bought and true or false,
                haggled = sp.haggled and true or false, skipped = sp.skipped and true or false,
                price = sp.price }
            if sp.found then
                rec.found = { kind = sp.found.kind }
                if sp.found.kind == "machine" and sp.found.item then
                    rec.found.item = packItem(sp.found.item)
                elseif sp.found.part then
                    rec.found.part = packPart(sp.found.part)
                end
            end
            d.yardSpots[#d.yardSpots + 1] = rec
        end
    end
    local okc, txt = pcall(cjson.encode, d)
    G.saving = false
    if not okc then print("[垃圾佬] 存档编码失败: " .. tostring(txt)); return false end
    if not writeSaveFile(txt) then print("[垃圾佬] 存档写入失败"); return false end
    lastSaveAt = NOW
    return true
end

-- Day1 新线：卖完内存后，直接在店里生成一台 780 币教学整机
local function ensureDay1TutorialMachine()
    for _, x in ipairs(G.own or {}) do
        if x.tutorialMachine then
            G.svcItem = G.svcItem or x
            return x
        end
    end
    local it = newItem(KIND_BY_KEY.pc, PLACE_BY_KEY.yard)
    it.state = "junk"; it.dirty = true; it.tested = false
    it.opened = false; it.cleaned = false; it.bench = nil; it.svcOpened = false
    it.tutorialMachine = true
    it.price = 0; it.ask = 0; it.floor = 0; it.junk = 0
    it.sell = 780
    G.own = G.own or {}
    G.own[#G.own + 1] = it
    G.svcItem = it
    return it
end

local function loadGame()
    local ok, exists = pcall(function() return fileSystem:FileExists(SAVE_FILE) end)    if not (ok and exists) then return false, "new" end
    local txt
    local okr = pcall(function()
        local f = File(SAVE_FILE, FILE_READ)
        if f and f:IsOpen() then txt = f:ReadString(); f:Close(); return true end
        return false
    end)
    if not okr or not txt then return false, "unreadable" end
    local okd, d = pcall(cjson.decode, txt)
    if not okd or type(d) ~= "table" or not d.v then
        pcall(function()
            local bad = File(SAVE_FILE .. ".bad", FILE_WRITE)
            if bad and bad:IsOpen() then bad:WriteString(txt); bad:Close() end
        end)
        return false, "bad"
    end

    G.day = d.day or 1
    G.money = d.money or 800
    G.ap = d.ap or 3
    G.apMax = d.apMax or 3
    G.rep = d.rep or 0
    G.rentDebt = d.rentDebt or 0
    G.rareFound = d.rareFound or 0
    G.lastShopLevel = d.lastShopLevel or (shopLevel())
    G.assemblyUnlocked = true
    G.orderSeq = d.orderSeq or 0
    G.lastOrderDay = d.lastOrderDay or 0
    G.firstBuildDone = d.firstBuildDone and true or false
    G.buildOrder = d.buildOrder
    -- 旧档字号基准是 1.35 / 1.2，统一归正到 1.0 标准档
    local savedScale = d.uiScale
    if savedScale == nil or savedScale == 1.35 or savedScale == 1.2 then savedScale = 1.0 end
    G.uiScale = savedScale
    -- 老存档没有声音开关字段：缺省视为开启
    G.sfxMuted = d.sfxMuted and true or false
    G.bgmMuted = d.bgmMuted and true or false
    if G.assemblyUnlocked and not G.firstBuildDone and not G.buildOrder then
        G.buildOrder = { name = "装机客", budget = eraBudget(shopLevel(), G.day),
            use = (shopLevel() <= 1) and "开黑打团战" or "高帧打瓦",
            priority = "gpu", day = G.day }
    end
    G.partSeq = d.partSeq or 0
    G.stockTab = "machines"
    G.partsFilter = "all"
    G.place = d.place or "yard"
    G.firstDay = d.firstDay ~= false
    G.communityUnlocked = d.communityUnlocked and true or false
    G.tutorialDone = d.tutorialDone and true or false
    G.tutStep = d.tutStep or 0
    G.tutSawMarket = d.tutSawMarket and true or false
    G.yardSel = d.yardSel or 1
    G.marketFavor = d.marketFavor or 0
    G.marketChatDay = d.marketChatDay or 0
    G.soldToday = d.soldToday or 0
    G.shopLv = d.shopLv or 1
    G.starterGiven = d.starterGiven and true or false
    G.firstFrontDone = d.firstFrontDone and true or false
    G.visitedMarketToday = d.visitedMarketToday and true or false
    G.visitedUsedToday = d.visitedUsedToday and true or false
    G.visitedYardToday = d.visitedYardToday and true or false
    G.marketCounter = d.marketCounter or "hi"
    G.yangSlot = d.yangSlot or "cpu"
    G.afterSaleOffer = d.afterSaleOffer
    G.dexCount = d.dexCount or 0
    G.dex = {}
    G.birdDate = d.birdDate
    G.yardFirstDone = d.yardFirstDone and true or false
    G.yardVisitMachine = d.yardVisitMachine and true or false
    G.usedOffers = nil
    G.usedOfferDay = 0
    G.frontGuest = nil
    G.marketFactors = d.marketFactors or {}
    G.trends = d.trends or {}
    G.warranty = d.warranty or {}
    G.partsStock = d.partsStock or {}
    G.partsInv = {}
    for _, r in ipairs(d.partsInv or {}) do
        local p = unpackPart(r)
        if p then
            backfillPartMeta(p)
            G.partsInv[#G.partsInv + 1] = p
            if p.model then G.dex[p.model] = true end
        end
    end
    -- 型号去重计数，避免读档时把已有计数再累加一遍
    local dexN = 0
    for _ in pairs(G.dex) do dexN = dexN + 1 end
    G.dexCount = math.max(G.dexCount or 0, dexN)
    -- v1 存档迁移：旧的数量表转成通用配件实例
    if #G.partsInv == 0 and type(d.partsStock) == "table" then
        for key, n in pairs(d.partsStock) do
            local kind, slot = string.match(key, "^([^:]+):(.+)$")
            if kind and slot then
                local hw = HARDWARE[kind] and HARDWARE[kind][slot] and HARDWARE[kind][slot][1]
                for _ = 1, (tonumber(n) or 0) do
                    addPart({ kind = kind, slot = slot, name = hw and hw.name or slot,
                        model = hw and hw.name or slot, platform = hw and hw.platform or nil,
                        mem = hw and hw.mem or nil, year = hw and hw.year or nil,
                        tier = hw and hw.tier or 1, price = hw and hw.price or 0,
                        used = hw and hw.used or 0, quality = 60, source = "legacy",
                        era = hw and hw.era or nil, channel = hw and hw.channel or nil,
                        tdp = hw and hw.tdp or nil, watt = hw and hw.watt or nil,
                        noIgpu = hw and hw.noIgpu and true or false,
                        noDisplayOut = hw and hw.noDisplayOut and true or false,
                        legend = hw and hw.legend and true or false,
                        lore = hw and hw.lore or "" })
                end
            end
        end
    end
    G.goal = d.goal or newGoal()
    -- 废品站当天翻找结果回档
    G.yardSpots = nil
    if type(d.yardSpots) == "table" and #d.yardSpots > 0 then
        G.yardSpots = {}
        for _, r in ipairs(d.yardSpots) do
            local sp = { key = r.key, name = r.name, hint = r.hint, btn = r.btn,
                searched = r.searched and true or false, bought = r.bought and true or false,
                haggled = r.haggled and true or false, skipped = r.skipped and true or false,
                price = r.price }
            if r.found then
                if r.found.kind == "machine" and r.found.item then
                    sp.found = { kind = "machine", item = unpackItem(r.found.item) }
                elseif r.found.part then
                    sp.found = { kind = "part", part = unpackPart(r.found.part) }
                end
            end
            G.yardSpots[#G.yardSpots + 1] = sp
        end
    end
    G.dailyEvent = d.dailyEvent
    G.eventCustomerBonus = d.eventCustomerBonus or 0
    G.eventMarketFactor = d.eventMarketFactor or 1.0
    G.eventNote = d.eventNote or ""
    G.skill = d.skill or 0
    G.skillXp = d.skillXp or 0
    G.slots = d.slots or 3
    G.facade = d.facade or 1
    G.coffeeToday = d.coffeeToday or 0
    G.rumor = d.rumor or nil
    G.rumorFor = d.rumorFor or 0
    G.adsToday = d.adsToday and true or false
    G.openedToday = d.openedToday and true or false
    G.tools = d.tools or {}
    G.apMax = apMaxForLevel(G.shopLv)
    if G.ap > G.apMax + 4 then G.ap = G.apMax + 4 end
    G.led = d.led or { buy = 0, parts = 0, income = 0, tools = 0, ad = 0, shop = 0 }
    G.msg = d.msg or ""

    G.own = {}
    for _, r in ipairs(d.own or {}) do
        local it = unpackItem(r); if it then backfillItemParts(it); G.own[#G.own + 1] = it end
    end
    -- 旧存档兜底：第 1 天引导中途退出时，唯一那台待修机补回 tutorialMachine 标记
    if G.day == 1 and not G.tutorialDone and (G.tutStep or 0) >= 4 and #G.own == 1 then
        local only = G.own[1]
        if only and only.kind and only.kind.key == "pc"
            and (only.state == "junk" or only.state == "needfix" or only.state == "open") then
            only.tutorialMachine = true
        end
    end
    -- 旧版 2/3 步（跑电脑城/废品站）存档，直接并到第 4 步并补一台店内教学机
    if G.day == 1 and not G.tutorialDone and (G.tutStep == 2 or G.tutStep == 3) then
        G.tutStep = 4
        ensureDay1TutorialMachine()
    end
    G.display = {}
    for _, r in ipairs(d.shelf or {}) do
        local it = unpackItem(r)
        if it then it.state = "listed"; backfillItemParts(it); G.display[#G.display + 1] = { it = it, price = r.listPrice or it.sell } end
    end
    G.showcase = {}
    for _, r in ipairs(d.showcase or {}) do
        local it = unpackItem(r)
        if it then it.state = "showcase"; backfillItemParts(it); G.showcase[#G.showcase + 1] = it end
    end
    if not G.rumor or (G.rumorFor or 0) < G.day then rollRumorFor(G.day) end
    G.offlineReport = nil
    if d.offlineAt and G.tools and G.tools.apprentice then
        local okT, now = pcall(os.time)
        if okT and now and now > d.offlineAt + 60 then
            local hours = math.min(8, (now - d.offlineAt) / 3600)
            local gain = math.min(2000, math.floor(hours * (10 + #G.display * 4)))
            if gain > 0 then
                G.money = G.money + gain
                G.led.income = (G.led.income or 0) + gain
                G.offlineReport = { hours = hours, gain = gain }
            end
        end
    end
    return true, "loaded"
end

-- 纯单机离线：第一阶段移除 clientCloud 联网调用

-- 按对象删除，绝不用循环下标（闭包里 i 是共享上值，会删错东西）
local function dropOwn(it)
    for k = #G.own, 1, -1 do
        if G.own[k] == it then table.remove(G.own, k) return true end
    end
    return false
end

local function showcaseCap()
    return 3 + ((shopLevel() >= 7) and 1 or 0)
end

local function showcaseItem(it)
    if #G.showcase >= showcaseCap() then
        G.msg = "展示位满了，先取回一件。"
        return
    end
    dropOwn(it)
    it.prevState = it.state      -- 取回时按原状态还回去，不能一律洗成“修好了”
    it.state = "showcase"
    G.showcase[#G.showcase + 1] = it
    G.msg = "把" .. ((it.model and it.model.name) or it.kind.name) .. "摆上了镇店之宝。"
end

local function shelfFull() return #G.display >= G.slots end

-- 每天来几位客人：店铺时代给基础客流，门面/员工再小幅加成
local function listItem(it)
    if shelfFull() then return false end
    for _, e in ipairs(G.display) do if e.it == it then return false end end
    dropOwn(it)
    it.state = "listed"
    G.display[#G.display + 1] = { it = it, price = it.sell }
    return true
end

local function unlist(entry)
    for i, e in ipairs(G.display) do
        if e == entry then table.remove(G.display, i) break end
    end
    entry.it.state = "fixed"
    G.own[#G.own + 1] = entry.it
end

local function removeDisplay(entry)
    for i, e in ipairs(G.display) do
        if e == entry then table.remove(G.display, i) return true end
    end
    return false
end

function buildPartTier(it, slot)
    for _, bp in ipairs(it.build and it.build.parts or {}) do
        if bp.slot == slot then return bp.tier or 0 end
    end
    return 0
end

local function needMatches(e, need)
    if not need then return true end
    if need.kind and e.it.kind.key ~= need.kind then return false end
    if need.gpu and e.it.gpu ~= need.gpu then return false end
    if need.isNew and not e.it.isNew then return false end
    if need.assembled and not e.it.assembled then return false end
    if need.maxSell and e.price > need.maxSell then return false end
    if need.cpuTier and buildPartTier(e.it, "cpu") < need.cpuTier then return false end
    if need.gpuTier and buildPartTier(e.it, "gpu") < need.gpuTier then return false end
    if need.ramTier and buildPartTier(e.it, "ram") < need.ramTier then return false end
    return true
end

-- ===== 音效（脚本合成，WAV）=====
local SFX_DIR = "assets/audio/sfx/"
local _sfxCache = {}
local _sfxScene, _sfxSource

local function ensureAudio()
    if _sfxSource then return true end
    local ok = pcall(function()
        _sfxScene = Scene()
        local node = _sfxScene:CreateChild("SFX")
        _sfxSource = node:CreateComponent("SoundSource")
    end)
    if not ok then print("[垃圾佬] 音频初始化失败") end
    return _sfxSource ~= nil
end

playSfx = function(name, pitch, gain)
    if not ensureAudio() then return end
    local snd = _sfxCache[name]
    if snd == nil then
        local ok, r = pcall(function() return cache:GetResource("Sound", SFX_DIR .. name .. ".wav") end)
        snd = (ok and r) or false
        _sfxCache[name] = snd
    end
    if not snd then return end
    -- 预加载用 gain=0 只灌缓存，不发声；静音时同样保留缓存、只拦播放
    if G.sfxMuted == true or (gain or 0.85) <= 0 then return end
    pcall(function()
        _sfxSource:Play(snd, snd:GetFrequency() * (pitch or 1), gain or 0.85)
    end)
end

local function sfxCount()
    local n = 0
    for _, v in pairs(_sfxCache) do if v then n = n + 1 end end
    return n
end

-- BGM：店铺/市场与废品站两条循环，切场景时只换一次
local BGM_DIR = "assets/audio/bgm/"
local _bgmScene, _bgmSource, _bgmName, _bgmSound
local function ensureBgm()
    if _bgmSource then return true end
    local ok = pcall(function()
        _bgmScene = Scene()
        local node = _bgmScene:CreateChild("BGM")
        _bgmSource = node:CreateComponent("SoundSource")
        _bgmSource.soundType = SOUND_MUSIC
    end)
    if not ok then print("[垃圾佬] BGM 初始化失败") end
    return _bgmSource ~= nil
end

local function playBgm(name)
    if G.bgmMuted == true then
        if _bgmSource then pcall(function() _bgmSource:Stop() end) end
        _bgmName = nil
        return
    end
    if _bgmName == name or not name then return end
    if not ensureBgm() then return end
    local ok, snd = pcall(function() return cache:GetResource("Sound", BGM_DIR .. name .. ".wav") end)
    if not ok or not snd then return end
    snd.looped = true
    _bgmSound = snd
    pcall(function()
        _bgmSource:Stop()
        _bgmSource:Play(snd, 0, 0.32)
    end)
    _bgmName = name
end

-- ===== UI 小工具 =====
-- 1080 宽下以 1.0 为标准档，可在“添置家伙”里切大/特大
local function uiFontScale()
    return G.uiScale or 1.0
end
-- 金额展示统一：去掉 G/¥/$ 前缀，改成后缀“币”，避免和 8G/512G 混淆
local function fmtCoin(t)
    if type(t) ~= "string" then return t end
    -- 全角字符不能塞进 Lua 字符类（按字节匹配会误伤中文），逐个模式处理
    t = string.gsub(t, "^G%s*(%d+)", "%1 币")
    t = string.gsub(t, "^Ｇ%s*(%d+)", "%1 币")
    t = string.gsub(t, "([^%w])G%s*(%d+)", "%1%2 币")
    t = string.gsub(t, "([^%w])Ｇ%s*(%d+)", "%1%2 币")
    t = string.gsub(t, "¥%s*(%d+)", "%1 币")
    t = string.gsub(t, "￥%s*(%d+)", "%1 币")
    t = string.gsub(t, "(%d+)%s*元", "%1 币")
    return t
end
-- 字号收敛到 6 档：避免同一语义角色出现 21/26/27/30 这类零散字号
local FONT_STEPS = { 18, 27, 36, 45 }
local function snapFont(s)
    s = s or 22
    local best, bd = FONT_STEPS[1], math.huge
    for _, v in ipairs(FONT_STEPS) do
        local d = math.abs(v - s)
        if d < bd then best, bd = v, d end
    end
    return best
end
local function lbl(t, s, col, w)
    -- 手机竖屏清晰度底线：全站正文/标签不低于 20px
    return UI.Label { text = fmtCoin(t), fontSize = math.max(18, math.floor(snapFont(s) * uiFontScale() + 0.5)),
        fontColor = col or C.text, width = w, lineHeight = 0.7 }
end
local function wrap(t, s, col, w, maxl)
    return UI.Label { text = fmtCoin(t), fontSize = math.max(18, math.floor(snapFont(s) * uiFontScale() + 0.5)),
        fontColor = col or C.text, width = w, whiteSpace = "normal", maxLines = maxl or 3, lineHeight = 0.7 }
end
-- 像素硬阴影：blur=0 不模糊，直接给面板景深；inset 顶部亮线做出倒角
local SHADOW_CARD = {
    { x = 4, y = 5, blur = 0, spread = 0, color = { 0, 0, 0, 255 } },
    { x = 0, y = -2, blur = 0, spread = 0, color = { 255, 255, 255, 34 }, inset = true },
}
local SHADOW_BTN = {
    { x = 3, y = 4, blur = 0, spread = 0, color = { 0, 0, 0, 255 } },
    { x = 0, y = -2, blur = 0, spread = 0, color = { 255, 255, 255, 60 }, inset = true },
}
-- 按钮皮肤：纯色硬边（面色 + 底边暗色），替代旧图片皮肤
local BTN_SKIN = {
    primary   = { bg = "btnPrimary",   edge = "btnPrimaryD" },
    secondary = { bg = "btnSecondary", edge = "btnSecondaryD" },
    success   = { bg = "btnSuccess",   edge = "btnSuccessD" },
    danger    = { bg = "btnDanger",    edge = "btnDangerD" },
    error     = { bg = "btnDanger",    edge = "btnDangerD" },
}
local function btn(t, fn, v, w, h, fs)
    local variant = v or "secondary"
    local skin = BTN_SKIN[variant] or BTN_SKIN.secondary
    local fg = C.text
    if variant == "primary" or variant == "success" then fg = C.paperInk
    elseif variant == "danger" or variant == "error" then fg = C.paper end
    -- 按钮高度先定下来，再用高度算字号上限：高按钮允许更大字号，不再压成小字
    local hSafe = h or 80
    local maxFs = math.max(18, math.floor(hSafe * 0.54))
    local fontSize = math.min(maxFs, math.max(18, math.floor(snapFont(fs or 22) * uiFontScale())))
    return UI.Button { text = fmtCoin(t), variant = variant, width = w or 300, height = hSafe,
        fontSize = fontSize, onClick = function() playSfx("ui_click", 1.0, 0.28); fn() end,
        backgroundColor = C[skin.bg], textColor = fg,
        borderWidth = 2, borderColor = C[skin.edge], borderRadius = 0, boxShadow = SHADOW_BTN }
end

-- 仓库整机槽的破坏性操作二次确认：模块内临时状态，不进存档
local ownConfirmItem, ownConfirmLabel = nil, nil

local function row(kids, opts)
    opts = opts or {}
    local p = { flexDirection = "row", alignItems = opts.align or "center",
        justifyContent = opts.justify or "flex-start", gap = opts.gap or 16, width = opts.width or CW,
        children = kids }
    for k2, v2 in pairs(opts) do
        if k2 ~= "align" and k2 ~= "justify" and k2 ~= "gap" and k2 ~= "width" then p[k2] = v2 end
    end
    return UI.Panel(p)
end

function itemIcon(it)
    if it and (it.state == "junk" or it.dirty) then
        return "assets/image/icon_pc_junk.png"
    end
    return (it and it.kind and it.kind.icon) or "assets/image/icon_pc.png"
end

function moneyRow(name, v, col, big)
    local sign = v > 0 and "+" or (v < 0 and "-" or "")
    return row({ lbl(name, big and 30 or 26, C.dim),
        lbl(sign .. math.abs(v) .. " 币", big and 40 or 30, col or C.text) },
        { width = CW, padding = 16, backgroundColor = C.card, boxShadow = SHADOW_CARD, borderRadius = 0, justify = "space-between" })
end

-- 全站页面骨架：标题、说明、卡片、统计块、双列动作区
function pageTitle(t)
    return lbl(t, 40, C.gold)
end

function pageHead(t, sub)
    local kids = { pageTitle(t) }
    if sub and sub ~= "" then
        kids[#kids + 1] = wrap(sub, 21, C.dim, CW - 28, 2)
    end
    return UI.Panel { width = CW, padding = 14, flexDirection = "column", alignItems = "flex-start",
        gap = 4, backgroundColor = C.card, boxShadow = SHADOW_CARD, borderRadius = 0,
        borderWidth = 1, borderColor = C.edge, children = kids }
end

function sectionHead(t, right)
    local kids = { lbl(t, 24, C.text) }
    if right then kids[#kids + 1] = lbl(right, 20, C.dim) end
    return row(kids, { width = CW, justify = "space-between", gap = 10 })
end

function cardPanel(children, opts)
    opts = opts or {}
    return UI.Panel { width = opts.width or CW, padding = opts.padding or 14,
        gap = opts.gap or 10, backgroundColor = opts.bg or C.card,
        borderRadius = opts.radius or 16, borderWidth = opts.borderWidth or 2,
        borderColor = opts.borderColor or C.edge, flexDirection = "column",
        alignItems = "flex-start", children = children }
end

function statTile(label, value, sub, col)
    return UI.Panel { flexGrow = 1, flexBasis = 0, minWidth = 0,
        padding = 12, gap = 2, backgroundColor = C.card2, borderRadius = 0,
        borderWidth = 1, borderColor = C.edge,
        flexDirection = "column", alignItems = "flex-start", children = {
            lbl(label, 20, C.dim),
            lbl(value, 28, col or C.text),
            sub and lbl(sub, 20, C.dim) or nil,
        } }
end

function actionBtn(label, fn, v, fs)
    return btn(label, fn, v, math.floor((CW - 34) / 2), 72, fs or 22)
end

function actionGrid(actions, width)
    local w = width or (CW - 24)
    local rows = {}
    for i = 1, #actions, 2 do
        local cells = { actions[i] }
        if actions[i + 1] then cells[#cells + 1] = actions[i + 1] end
        rows[#rows + 1] = row(cells, { width = w, gap = 10 })
    end
    return UI.Panel { width = w, flexDirection = "column", gap = 8, children = rows }
end

local icon -- 前置声明：升级卡也要配小图标
function upgradeCard(title, desc, actionLabel, actionFn, variant, locked, icoPath)
    local textW = CW - 32 - 46 - 10 - 230 - 10
    return cardPanel({
        row({
            icon(icoPath or "assets/image/ico_home.png", 46),
            UI.Panel { width = textW, flexDirection = "column", alignItems = "flex-start", gap = 2,
                children = {
                    lbl(title, 27, locked and C.dim or C.text, textW),
                    wrap(desc, 21, C.dim, textW, 1),
                } },
            btn(actionLabel, actionFn, variant, 230, 72, 22),
        }, { width = CW - 32, justify = "space-between", gap = 10 }),
    }, { padding = 16, gap = 8 })
end

local openSource -- 前置声明，TAB_DEFS 里会用到
local homeHeader -- 前置声明，散件柜台页也会用到

-- ===== 体力与真强制引导 =====
-- 每个进货地点当天首次进入扣 1 点；切底栏【进货】页签本身不扣体力
function chargeVisit(key)
    local flag = "visited" .. key .. "Today"
    if G[flag] then return false end
    G[flag] = true
    G.ap = math.max(0, (G.ap or 0) - 1)
    return true
end

openSource = function()
    G.screen = "source"
end

function tutLocked()
    return G.day == 1 and not G.tutorialDone and (G.tutStep or 0) >= 1
end

function skipTutorial()
    G.tutorialDone = true
    G.tutStep = 0
    G.msg = "已跳过引导，自由营业。"
    render()
end

function tutMark(w)
    if w then w._tutAllow = true end
    return w
end

function tutTabAllowed(key)
    if not tutLocked() then return true end
    local s = G.tutStep or 0
    if s == 2 or s == 3 then s = 4 end
    if s == 4 then return key == "workbench" end
    if s >= 5 then return key == "shop" end
    return false
end

local function tutBlockTree(w, allowed)
    if not w then return end
    if w._tutAllow then allowed = true end
    if w.props and w.props.onClick and not allowed then
        w.props.onClick = function()
            G.msg = "先跟完这一步；不想跟了，点右上角【跳过】自由营业。"
            render()
        end
    end
    local kids = w.children
    if kids then for i = 1, #kids do tutBlockTree(kids[i], allowed) end end
end

function applyTutLock(r)
    if tutLocked() then tutBlockTree(r, false) end
end

icon = function(path, s, fit)
    return UI.Panel { width = s, height = s, backgroundImage = path, backgroundFit = fit or "contain" }
end

-- 轻量一次性反馈：序列帧 / 微光脉冲，只做视觉，不拦点击、不阻塞交互
local FX = { dust = false, coin = false, power = false, coinText = "" }

local function fxFrames(prefix, n, size, dur)
    local frames = {}
    for i = 1, n do
        local p = (i - 1) / n
        local eps = 1 / (n * 4)
        local f = UI.Panel { position = "absolute", left = 0, top = 0, width = size, height = size,
            backgroundImage = string.format("assets/image/" .. prefix .. "_%02d.png", i),
            backgroundFit = "contain", opacity = 0 }
        f:Animate { keyframes = {
            [0] = { opacity = 0 }, [p] = { opacity = 0 },
            [p + eps] = { opacity = 1 }, [p + eps * 2] = { opacity = 1 },
            [p + eps * 3] = { opacity = 0 }, [1] = { opacity = 0 } },
            duration = dur or 0.8, easing = "linear", fillMode = "both" }
        frames[#frames + 1] = f
    end
    return frames
end

local function fxBurst(prefix, n, size, left, top, dur, drift)
    local box = UI.Panel { position = "absolute", left = left, top = top, width = size, height = size,
        pointerEvents = "none", children = fxFrames(prefix, n, size, dur) }
    box:Animate { keyframes = {
        [0] = { opacity = 1, translateY = 0, scale = 1 },
        [1] = { opacity = 0, translateY = drift or -60, scale = 1.12 } },
        duration = dur or 0.8, easing = "easeOut", fillMode = "both" }
    return box
end

local function fxLayer(children)
    return UI.Panel { position = "absolute", left = 0, top = 0, width = W, height = H,
        pointerEvents = "none", children = children }
end

local function fxDustLayer()
    return fxLayer({ fxBurst("anim_dust", 8, 190, 445, 600, 0.9, -46) })
end

local function fxCoinLayer(text)
    -- 成交爽感：4 枚金币按不同大小/落点/速度并发飘散，中间压金框胶囊
    local bursts = {
        { 170, 400, 800, 0.90, -120 },
        { 230, 455, 760, 1.05, -165 },
        { 145, 555, 850, 0.80, -80 },
        { 195, 505, 720, 1.15, -190 },
    }
    local fxKids = {}
    for _, b in ipairs(bursts) do
        fxKids[#fxKids + 1] = fxBurst("anim_coin", 10, b[1], b[2], b[3], b[4], b[5])
    end
    local labelBox = UI.Panel { position = "absolute", left = math.floor((W - 300) / 2), top = 1000,
        width = 300, padding = { 8, 18 }, borderRadius = 0,
        backgroundColor = { 0, 0, 0, 150 },
        borderWidth = 2, borderColor = { 245, 183, 59, 255 },
        alignItems = "center", justifyContent = "center",
        children = { lbl(text or "", 36, C.gold) } }
    labelBox:Animate { keyframes = {
        [0] = { opacity = 0, translateY = 24 }, [0.18] = { opacity = 1, translateY = 0 },
        [1] = { opacity = 0, translateY = -58 } }, duration = 1.0, easing = "easeOut", fillMode = "both" }
    fxKids[#fxKids + 1] = labelBox
    return fxLayer(fxKids)
end

local function fxPowerLayer()
    local ring = UI.Panel { position = "absolute", left = math.floor((W - 360) / 2), top = 470,
        width = 360, height = 360, borderRadius = 180, borderWidth = 5,
        borderColor = { 120, 255, 190, 220 }, backgroundColor = { 70, 200, 150, 24 },
        pointerEvents = "none" }
    ring:Animate { keyframes = {
        [0] = { scale = 0.6, opacity = 0 }, [0.3] = { scale = 1.0, opacity = 1 },
        [1] = { scale = 1.35, opacity = 0 } }, duration = 1.0, easing = "easeOut", fillMode = "both" }
    return fxLayer({ ring })
end

-- 前台“营业中”二次确认：只看不存，绝不写进存档结构
local shopNightConfirm = false

local TAB_DEFS = {
    { key = "shop", label = "前台", ico = "assets/image/ico_home.png",
      go = function() G.screen = "shop" end },
    { key = "source", label = "进货", ico = "assets/image/ico_shoppingCart.png",
      go = function() openSource() end },
    { key = "workbench", label = "工作台", ico = "assets/image/ico_wrench.png",
      go = function() G.screen = "workbench" end },
    { key = "stock", label = "仓库", ico = "assets/image/ico_menuGrid.png",
      go = function() G.stockTab = "machines"; G.screen = "stock" end },
}
local function tabBar(active, glowKey)
    local activeKey = active
    if activeKey == "map" then activeKey = "source" end
    if activeKey == "display" then activeKey = "shop" end
    -- 第 1 天引导跨页兜底：人在别的页时，也把该去的页签点亮
    if not glowKey and G.day == 1 and not G.tutorialDone then
        local s = G.tutStep or 0
        if s == 4 and activeKey ~= "workbench" then glowKey = "workbench" end
        if s == 5 and (activeKey == "workbench" or activeKey == "stock") then glowKey = "shop" end
    end
    local tabs = {}
    for _, t in ipairs(TAB_DEFS) do
        local on = (activeKey == t.key)
        local glow = (glowKey == t.key)
        local tab = UI.Panel {
            width = 236, height = 104, flexDirection = "column", alignItems = "center",
            justifyContent = "center", gap = 2, borderRadius = 0,
            -- 选中态：微抬凸出 + 琥珀描边 + 淡淡琥珀底
            marginTop = on and -8 or 0,
            backgroundColor = on and { 70, 52, 22, 255 } or { 0, 0, 0, 0 },
            borderWidth = (on or glow) and 2 or 0, borderColor = { 245, 183, 59, 255 },
            onClick = function()
                -- 任何页签跳转都撤掉“再点一次”的破坏性确认，并清掉上一页的临时报错提示
                G.confirmClear = false
                G.confirmReset = false
                shopNightConfirm = false
                ownConfirmItem, ownConfirmLabel = nil, nil
                G.msg = ""
                t.go()
                render()
            end,
            children = {
                icon(t.ico, on and 48 or 44),
                lbl(t.label, 22, on and C.amber or C.dim),
            },
        }
        if tutLocked() and tutTabAllowed(t.key) then tab._tutAllow = true end
        if glow then tab = wrapGuide(tab, true, true, 236, 104) end
        tabs[#tabs + 1] = tab
    end
    return UI.Panel { width = CW, height = 124, padding = 10, flexDirection = "row", gap = 8,
        justifyContent = "space-between", backgroundColor = C.cardD,
        borderRadius = 0, borderWidth = 1, borderColor = C.edge, children = tabs }
end

local function canCloseDay()
    return true
end

local function closeDayBtn(w)
    if not canCloseDay() then return nil end
    return btn("收摊过夜", function() G.screen = "night"; render() end, "secondary", w or 230, 90)
end
local function header()
    local dots = {}
    for i = 1, math.max(G.apMax, G.ap or 0) do dots[#dots + 1] = (i <= G.ap) and "●" or "○" end
    local left = UI.Panel { flexDirection = "column", alignItems = "flex-start", gap = 1, children = {
        lbl("第 " .. G.day .. " 天", 26, C.amber),
        lbl("跑腿 " .. table.concat(dots, " "), 20, C.coral) } }
    local right = UI.Panel { flexDirection = "column", alignItems = "flex-end", gap = 1, children = {
        lbl(G.money .. " 币", 32, C.amber),
        lbl("库存 " .. #G.own .. " · 配件 " .. #G.partsInv, 20, C.dim) } }
    local kids = { left, right }
    local noClose = G.screen == "night"
    if canCloseDay() and not noClose then
        kids[#kids + 1] = btn("收摊", function() G.screen = "night"; render() end, "secondary", 120, 62, 22)
    end
    return UI.Panel { width = CW, padding = { 12, 16, 12, 16 },
        backgroundColor = C.card, boxShadow = SHADOW_CARD, borderRadius = 0,
        borderWidth = 1, borderColor = C.edge,
        flexDirection = "row", alignItems = "center", justifyContent = "space-between",
        gap = 12, children = kids }
end

local SHOP_BG = "assets/image/bg_shop.jpg"
local BENCH_BG = "assets/image/bg_workbench.jpg"
local MARKET_BG = "assets/image/bg_market.jpg"
local WAREHOUSE_BG = "assets/image/bg_warehouse.jpg"
local YARD_BG = "assets/image/bg_yard.jpg"

local function root(children, bg, gap, dimAlpha)
    local kids = { UI.Panel { position = "absolute", left = 0, top = 0,
        width = W, height = H, backgroundColor = { 12, 10, 9, dimAlpha or 153 } } }
    for _, c in ipairs(children) do kids[#kids + 1] = c end
    return UI.Panel { width = W, height = H,
        backgroundImage = bg or "assets/image/bg_yard.jpg",
        -- 真机顶部状态栏 + TapTap 测试黑条 + 右侧胶囊都比预期靠下，统一留 180px
        padding = { 180, PAD, PAD, PAD }, gap = gap or 18,
        flexDirection = "column", alignItems = "flex-start", children = kids }
end

function screenMarketParts()
    local kind = "pc"
    local slot = G.marketSlot or "cpu"
    local valid = false
    for _, s in ipairs(ASSEMBLY_SLOTS.pc) do if s == slot then valid = true end end
    if not valid then slot = "cpu" end
    local counter = (G.marketCounter == "mid") and "mid" or "hi"
    local era = eraOfLevel(shopLevel())
    local list = {}
    for _, h in ipairs(catalogFor(kind, slot)) do
        if h.channel == counter and h.era == era then list[#list + 1] = h end
    end
    table.sort(list, function(a, b)
        if (a.tier or 1) ~= (b.tier or 1) then return (a.tier or 1) < (b.tier or 1) end
        return (a.year or 0) < (b.year or 0)
    end)

    local kids = { homeHeader() }
    local tutBarMarket = tutorialBar()
    if tutBarMarket then kids[#kids + 1] = tutBarMarket end
    kids[#kids + 1] = pageHead((counter == "hi") and "高档旗舰专柜" or "中档装机柜台")
    kids[#kids + 1] = row({
        btn("高档新", function() G.marketCounter = "hi"; render() end,
            counter == "hi" and "primary" or "secondary", 240, 70, 22),
        btn("中档新", function() G.marketCounter = "mid"; render() end,
            counter == "mid" and "primary" or "secondary", 240, 70, 22),
        lbl("当前年代 " .. era, 20, C.gold, 160),
    }, { width = CW, gap = 10 })
    if G.day == 1 and not G.tutorialDone and (G.tutStep or 0) == 2 then
        G.tutSawMarket = true
        kids[#kids + 1] = UI.Panel { width = CW, padding = { 8, 12, 8, 12 },
            backgroundColor = C.card2, borderRadius = 0, borderWidth = 1, borderColor = C.edge,
            children = { lbl("“新件攒齐太贵，先去废品站淘旧整机！点【回进货】”", 20, C.text, CW - 24) } }
    end
    kids[#kids + 1] = UI.Panel { width = CW, padding = { 8, 12, 8, 12 },
        backgroundColor = C.cardD, borderRadius = 0, children = {
            lbl("分档：入门 < 主流 < 进阶 < 旗舰", 20, C.gold, CW - 24),
        } }

    -- 散件分类：2 行 3 列的大按钮，真机手指点得中、不挤在一起
    local slotRows2, curRow = {}, {}
    local sw = math.floor((CW - 16) / 3)
    for _, s in ipairs(ASSEMBLY_SLOTS.pc) do
        curRow[#curRow + 1] = btn(partSlotName("pc", s), function()
            G.marketSlot = s
            render()
        end, s == slot and "primary" or "secondary", sw, 84, 24)
        if #curRow == 3 then
            slotRows2[#slotRows2 + 1] = row(curRow, { width = CW, gap = 8 })
            curRow = {}
        end
    end
    if #curRow > 0 then slotRows2[#slotRows2 + 1] = row(curRow, { width = CW, gap = 8 }) end
    for _, r in ipairs(slotRows2) do kids[#kids + 1] = r end

    local rows = {}
    for _, h in ipairs(list) do
        local hh = h
        local price = math.floor(hh.price
            * ((G.tools and G.tools.marketbook) and 0.96 or 1)
            * ((shopLevel() >= 4) and 0.97 or 1)
            * (G.eventMarketFactor or 1.0))
        local tag = (hh.platform or "") .. (hh.mem and (" · " .. hh.mem) or "")
        local lg = hh.legend
        local gd = partGrade(hh)
        rows[#rows + 1] = row({
            icon(partIcon("pc", slot), 60),
            UI.Panel { flexDirection = "column", alignItems = "flex-start", gap = 3, width = CW - 420,
                children = { wrap(hh.name .. (lg and "  ★传奇" or ""), 24, lg and C.gold or C.text, CW - 420, 2),
                    lbl((hh.year or "") .. " · " .. gd.name .. (tag ~= "" and (" · " .. tag) or ""), 20, C.dim),
                    (lg and hh.lore and hh.lore ~= "") and wrap("「" .. hh.lore .. "」", 20, C.gold, CW - 420, 2) or nil } },
            lbl(price .. " 币", 28, C.gold, 150),
            btn("买", function()
                if G.money < price then G.msg = "钱不够，这件要 " .. price .. " 币" .. "。"; render(); return end
                G.money = G.money - price
                G.led.parts = (G.led.parts or 0) + price
                addPart({ kind = "pc", slot = slot, name = hh.name, model = hh.name,
                    platform = hh.platform, mem = hh.mem, year = hh.year, tier = hh.tier,
                    price = hh.price, used = hh.used, quality = 100, source = "market",
                    condition = "new", isNew = true,
                    era = hh.era, channel = hh.channel, tdp = hh.tdp, watt = hh.watt,
                    noIgpu = hh.noIgpu and true or false,
                    noDisplayOut = hh.noDisplayOut and true or false,
                    legend = hh.legend and true or false, lore = hh.lore })
                G.msg = "买了件" .. hh.name .. "，" .. price .. " 币" .. "。"
                render()
            end, "primary", 110, 72, 22),
        }, { width = CW - 24, padding = 10, backgroundColor = C.card, boxShadow = SHADOW_CARD, borderRadius = 0, gap = 8 })
    end
    if #rows == 0 then
        kids[#kids + 1] = UI.Panel { width = 1, height = 1, flexGrow = 1 }
        kids[#kids + 1] = cardPanel({
            wrap("这个槽位暂无新件。", 22, C.text, CW - 32, 2),
        }, { bg = { 26, 24, 21, 255 }, padding = 18 })
    else
        local listView = UI.ScrollView { width = CW, flexGrow = 1, flexBasis = 0, scrollY = true, showScrollbar = true }
        listView:AddChild(UI.Panel { width = CW - 8, flexDirection = "column", alignItems = "flex-start",
            gap = 8, paddingRight = 8, children = rows })
        kids[#kids + 1] = listView
    end
    local backBtn = btn("回进货", function() G.screen = "source"; render() end, "secondary", CW, 80, 24)
    if G.day == 1 and not G.tutorialDone and (G.tutStep or 0) == 2 then
        G.tutSawMarket = true
        backBtn = tutMark(wrapGuide(backBtn, true, true, CW, 80))
    end
    kids[#kids + 1] = row({ backBtn }, { width = CW })
    kids[#kids + 1] = wrap(G.msg, 22, C.dim, CW, 2)
    kids[#kids + 1] = tabBar("source")
    return root(kids, MARKET_BG, nil, 155)
end

-- 电脑城 · 洋垃圾区：E3/E5/ECC/矿卡单独成区，永远不进全新柜台
function screenYangParts()
    local slot = G.yangSlot or "cpu"
    local valid = false
    for _, s in ipairs(ASSEMBLY_SLOTS.pc) do if s == slot then valid = true end end
    if not valid then slot = "cpu" end
    local list = {}
    for _, h in ipairs(catalogFor("pc", slot)) do
        if h.channel == "yang" then list[#list + 1] = h end
    end
    table.sort(list, function(a, b)
        if (a.tier or 1) ~= (b.tier or 1) then return (a.tier or 1) < (b.tier or 1) end
        return (a.used or 0) < (b.used or 0)
    end)

    local kids = { homeHeader() }
    kids[#kids + 1] = pageHead("地下洋垃圾区")
    local slotRows, curRow = {}, {}
    local sw = math.floor((CW - 16) / 3)
    for _, s in ipairs(ASSEMBLY_SLOTS.pc) do
        curRow[#curRow + 1] = btn(partSlotName("pc", s), function()
            G.yangSlot = s
            render()
        end, s == slot and "primary" or "secondary", sw, 84, 24)
        if #curRow == 3 then
            slotRows[#slotRows + 1] = row(curRow, { width = CW, gap = 8 })
            curRow = {}
        end
    end
    if #curRow > 0 then slotRows[#slotRows + 1] = row(curRow, { width = CW, gap = 8 }) end
    for _, r in ipairs(slotRows) do kids[#kids + 1] = r end

    local rows = {}
    for _, h in ipairs(list) do
        local hh = h
        local price = math.floor((hh.used or 0) * (G.eventMarketFactor or 1.0))
        local lg = hh.legend
        local extra = ""
        if hh.noIgpu then extra = extra .. " · 无核显需独显" end
        if hh.noDisplayOut then extra = extra .. " · 无视频输出" end
        rows[#rows + 1] = row({
            icon(partIcon("pc", slot), 60),
            UI.Panel { flexDirection = "column", alignItems = "flex-start", gap = 3, width = CW - 420,
                children = { wrap(hh.name .. (lg and "  ★传奇" or ""), 24, lg and C.gold or C.text, CW - 420, 2),
                    lbl((hh.year or "") .. " · " .. (hh.platform or "") .. extra, 20, C.dim),
                    (lg and hh.lore and hh.lore ~= "") and wrap("「" .. hh.lore .. "」", 20, C.gold, CW - 420, 2) or nil } },
            lbl(price .. " 币", 28, C.gold, 150),
            btn("买", function()
                if G.money < price then G.msg = "钱不够，这件要 " .. price .. " 币" .. "。"; render(); return end
                G.money = G.money - price
                G.led.parts = (G.led.parts or 0) + price
                addPart({ kind = "pc", slot = slot, name = hh.name, model = hh.name,
                    platform = hh.platform, mem = hh.mem, year = hh.year, tier = hh.tier,
                    price = hh.price, used = hh.used, quality = 100, source = "yang",
                    condition = "used", channel = "yang", era = hh.era, tdp = hh.tdp, watt = hh.watt,
                    noIgpu = hh.noIgpu and true or false,
                    noDisplayOut = hh.noDisplayOut and true or false,
                    legend = hh.legend and true or false, lore = hh.lore })
                G.msg = "从洋垃圾堆里扒出" .. hh.name .. "，" .. price .. " 币" .. "。"
                render()
            end, "primary", 110, 72, 22),
        }, { width = CW - 24, padding = 10, backgroundColor = C.card, boxShadow = SHADOW_CARD, borderRadius = 0, gap = 8 })
    end
    if #rows == 0 then
        kids[#kids + 1] = UI.Panel { width = 1, height = 1, flexGrow = 1 }
        kids[#kids + 1] = cardPanel({
            wrap("这个槽位今天没捡到洋垃圾。", 22, C.text, CW - 32, 2),
        }, { bg = { 26, 24, 21, 255 }, padding = 18 })
    else
        local listView = UI.ScrollView { width = CW, flexGrow = 1, flexBasis = 0, scrollY = true, showScrollbar = true }
        listView:AddChild(UI.Panel { width = CW - 8, flexDirection = "column", alignItems = "flex-start",
            gap = 8, paddingRight = 8, children = rows })
        kids[#kids + 1] = listView
    end
    kids[#kids + 1] = row({ btn("回进货", function() G.screen = "source"; render() end,
        "secondary", CW, 80, 24) }, { width = CW })
    kids[#kids + 1] = wrap(G.msg, 22, C.dim, CW, 2)
    kids[#kids + 1] = tabBar("source")
    return root(kids, MARKET_BG, nil, 155)
end

-- ===== 店里 =====
local function shopCounts()
    local n = { new = 0, need = 0, fix = 0, open = 0, dead = 0 }
    for _, it in ipairs(G.own) do
        if it.state == "new" then n.new = n.new + 1
        elseif it.state == "needfix" then n.need = n.need + 1
        elseif it.state == "fixed" then n.fix = n.fix + 1
        elseif it.state == "open" then n.open = n.open + 1
        else n.dead = n.dead + 1 end
    end
    return n
end

function makeCustomOrder()
    local lv = shopLevel()
    local poolByLv = {
        [1] = {
            { name = "宿舍开黑单", lo = 950, hi = 1400, need = { gpuTier = 1 }, rep = 1,
              desc = "学生宿舍开黑用，能顺畅跑主流网游就行。" },
            { name = "打印店办公单", lo = 950, hi = 1400, need = { cpuTier = 1, ramTier = 1 }, rep = 1,
              desc = "店里收银、排版、打印表格，稳定不蓝屏。" },
        },
        [2] = {
            { name = "网咖吃鸡单", lo = 2200, hi = 3100, need = { gpuTier = 2 }, rep = 1,
              desc = "大厅连坐吃鸡，显卡和散热要扛得住通宵。" },
            { name = "商单剪辑单", lo = 2200, hi = 3100, need = { cpuTier = 2, ramTier = 2 }, rep = 2,
              desc = "剪 1080P 多轨商单，多开素材别卡成幻灯片。" },
        },
        [3] = {
            { name = "高帧打瓦单", lo = 4600, hi = 6200, need = { gpuTier = 3 }, rep = 1,
              desc = "电竞区要高刷高帧，进烟也不能掉链子。" },
            { name = "4K剪辑单", lo = 4600, hi = 6200, need = { cpuTier = 3, ramTier = 3 }, rep = 2,
              desc = "4K 素材多轨精剪，渲染导出要跟得上交片。" },
        },
        [4] = {
            { name = "AI工作站单", lo = 10500, hi = 14800,
              need = { cpuTier = 4, ramTier = 4, gpuTier = 3 }, rep = 2,
              desc = "本地算图和小模型环境，大内存高速固态一步到位。" },
            { name = "旗舰顶配单", lo = 10500, hi = 14800,
              need = { cpuTier = 4, gpuTier = 4 }, rep = 3,
              desc = "旗舰展示机，能拉满的配置全拉满，别丢门面。" },
        },
    }
    local pool = poolByLv[lv] or poolByLv[1]
    local o = pool[rnd(#pool)]
    if not o then return nil end
    G.orderSeq = (G.orderSeq or 0) + 1
    G.lastOrderDay = G.day
    local budget = o.lo + rnd(o.hi - o.lo + 1) - 1
    return { name = o.name, budget = budget, use = o.desc, need = o.need,
        day = G.day, custom = true, rep = o.rep or 1 }
end

function deliverBuildOrder()
    local o = G.buildOrder
    if not o then return end
    local entry, it
    for _, e in ipairs(G.display) do
        if e.it.assembled and e.price <= (o.budget or 4500)
            and needMatches(e, o.need) then
            entry, it = e, e.it
            break
        end
    end
    if not it then
        for _, x in ipairs(G.own) do
            if x.assembled and x.state == "fixed" and x.sell <= (o.budget or 4500)
                and needMatches({ it = x, price = x.sell }, o.need) then
                it = x
                break
            end
        end
    end
    if not it then
        G.msg = "还没有符合装机单的组装机。先攒一台，预算 " .. (o.budget or 4500) .. " 币" .. "。"
        render()
        return
    end
    local price = entry and entry.price or it.sell
    if entry then
        removeDisplay(entry)
    else
        dropOwn(it)
    end
    it.state = "sold"
    G.money = G.money + price
    G.led.income = G.led.income + price
    G.soldToday = (G.soldToday or 0) + 1
    G.rep = G.rep + (o.rep or 2)
    G.firstBuildDone = true
    G.warranty[#G.warranty + 1] = { name = (it.model and it.model.name) or "组装机",
        sell = price, risk = 0.02, day = G.day }
    G.buildOrder = nil
    G.msg = "装机单交付，" .. ((it.model and it.model.name) or "组装机") .. " 卖了 " .. price .. " 币" .. "。"
    if shopLevel() >= 3 then
        G.buildOrder = makeCustomOrder()
        if G.buildOrder then G.msg = G.msg .. " 新单子：" .. G.buildOrder.name .. "。" end
    end
    render()
end

-- 顶部体力电池格：空格也要有轮廓和 X/Y 数字，不能只靠颜色区分
local function batteryCells()
    local maxAp = math.max(G.apMax or 5, G.ap or 0)
    local cells = {}
    for i = 1, maxAp do
        local on = i <= (G.ap or 0)
        cells[#cells + 1] = UI.Panel { width = 16, height = 30, borderRadius = 4,
            backgroundColor = on and C.amber or { 0, 0, 0, 0 },
            borderWidth = 1, borderColor = on and C.gold or C.edge }
    end
    cells[#cells + 1] = lbl((G.ap or 0) .. "/" .. maxAp, 20, C.text)
    return row(cells, { gap = 3, width = maxAp * 18 + 58 })
end

function homeHeader()
    local lv = shopLevel()
    -- 年代年份按策划总纲映射：Lv1=2016 / Lv2=2019 / Lv3=2022 / Lv4=2025
    local YEAR_BY_LV = { [1] = 2016, [2] = 2019, [3] = 2022, [4] = 2025 }
    local era = "T" .. lv .. "·" .. (YEAR_BY_LV[lv] or 2016)
    local used = G.coffeeToday or 0
    local coffeePrice = (used >= 2) and "完" or tostring((used == 0) and 60 or 150)

    -- 左挂牌：年代 / 天数 / 口碑
    local leftPlate = UI.Panel {
        width = 400, height = 100, padding = { 8, 14 }, gap = 10,
        backgroundColor = C.card, boxShadow = SHADOW_CARD, backgroundImage = "assets/image/ui_card_charcoal.png",
        backgroundFit = "fill", borderRadius = 0, borderWidth = 1, borderColor = C.edge,
        flexDirection = "row", alignItems = "center", children = {
            icon("assets/image/ico_medal1.png", 46),
            UI.Panel { flexDirection = "column", alignItems = "flex-start", gap = 3,
                children = {
                    lbl(era .. " 第" .. G.day .. "天", 22, C.amber),
                    row({ icon("assets/image/ui_star.png", 20),
                        lbl("口碑 " .. (G.rep or 0), 20, C.dim) }, { gap = 4, width = 316 }),
                } },
        } }

    -- 体力电池：点击展开/收起冰镇柠檬水确认条；体力不满时旁边露一个“+”
    local battery = UI.Panel {
        flexDirection = "row", alignItems = "center", gap = 4, padding = { 4, 6 },
        borderRadius = 0, borderWidth = 1,
        borderColor = G.coffeeOpen and C.gold or C.edge,
        backgroundColor = G.coffeeOpen and { 70, 52, 22, 255 } or { 0, 0, 0, 0 },
        onClick = function() G.coffeeOpen = not G.coffeeOpen; render() end,
        children = {
            batteryCells(),
            ((G.ap or 0) < (G.apMax or 0)) and lbl("+", 24, C.gold) or nil,
        } }

    -- 顶栏不再常驻柠檬水：仅电池被点开时，在顶栏下方浮出一条紧凑确认条
    local coffeeBar
    if G.coffeeOpen then
        local barW = CW - 520
        coffeeBar = UI.Panel {
            width = CW, height = 72,
            padding = { 8, 14 }, gap = 10, borderRadius = 0,
            backgroundColor = { 30, 27, 24, 252 }, borderWidth = 1, borderColor = C.gold,
            flexDirection = "row", alignItems = "center", children = {
                icon("assets/image/icon_lemonade.png", 38),
                UI.Panel { width = barW, flexDirection = "column", alignItems = "flex-start",
                    gap = 1, children = {
                        lbl((used >= 2) and "冰镇柠檬水 · 今日已售罄"
                            or ("冰镇柠檬水 · 花 " .. coffeePrice .. " 币回 +2 体力"),
                            22, C.text, barW),
                        lbl("每日限购 2 瓶 · 今天已喝 " .. used .. "/2", 20, C.dim, barW),
                    } },
                btn(used >= 2 and "明天再来" or ("买一瓶 " .. coffeePrice .. " 币"), function()
                    if used >= 2 then
                        G.msg = "今天的冰镇柠檬水卖完了，明天再来。"
                        G.coffeeOpen = false
                        render()
                        return
                    end
                    G.coffeeOpen = false
                    drinkCoffee()
                end, used >= 2 and "secondary" or "primary", 240, 66, 22),
                btn("收起", function() G.coffeeOpen = false; render() end, "secondary", 120, 66, 20),
            } }
    end

    local gear = UI.Panel {
        width = 56, height = 64, borderRadius = 0, backgroundColor = { 0, 0, 0, 0 },
        borderWidth = 1, borderColor = C.edge, alignItems = "center", justifyContent = "center",
        onClick = function() G.msg = ""; G.screen = "menu"; render() end,
        children = { icon("assets/image/ico_gear.png", 38) },
    }
    if tutLocked() then gear._tutAllow = true end
    local rightKids = {
        row({ icon("assets/image/ico_coin.png", 32),
            lbl(tostring(G.money or 0), 32, C.gold),
            lbl("币", 20, C.dim) }, { gap = 3, width = 190 }),
        battery,
        gear,
    }
    local rightPlate = UI.Panel {
        flexGrow = 1, height = 100, padding = { 8, 10 }, gap = 6,
        backgroundColor = C.card, boxShadow = SHADOW_CARD, backgroundImage = "assets/image/ui_card_charcoal.png",
        backgroundFit = "fill", borderRadius = 0, borderWidth = 1, borderColor = C.edge,
        flexDirection = "row", alignItems = "center", justifyContent = "flex-end",
        children = rightKids }

    return UI.Panel { width = CW, height = G.coffeeOpen and 180 or 100,
        flexDirection = "column", gap = 8, children = {
            UI.Panel { width = CW, height = 100, flexDirection = "row", alignItems = "center",
                justifyContent = "space-between", gap = 10, children = { leftPlate, rightPlate } },
            coffeeBar,
        } }
end

-- 冰镇柠檬水：每天限购 2 瓶，第 1 瓶 60 币，第 2 瓶 150 币
function drinkCoffee()
    local used = G.coffeeToday or 0
    if used >= 2 then G.msg = "今天的冰镇柠檬水卖完了，明天再来。"; render(); return end
    local price = (used == 0) and 60 or 150
    if (G.money or 0) < price then G.msg = "钱不够，冰镇柠檬水要 " .. price .. " 币。"; render(); return end
    G.money = G.money - price
    G.led.shop = (G.led.shop or 0) + price
    G.coffeeToday = used + 1
    G.ap = (G.ap or 0) + 2
    playSfx("deal", 1.1, 0.5)
    G.msg = "灌了一杯冰镇柠檬水，体力 +2。"
    render()
end

-- 第 1 天强制引导：按 tutStep 走一条固定的新手线
function tutorialGuideText()
    if G.day > 1 or G.tutorialDone then return nil end
    local s = G.tutStep or 0
    if s < 1 then return nil end
    if s == 2 or s == 3 then
        ensureDay1TutorialMachine()
        G.tutStep = 4
        s = 4
    end
    if s == 1 then
        return "① 开张第一单！点【卖他 120 币】把内存卖给小李。"
    elseif s == 4 then
        local it
        for _, x in ipairs(G.own or {}) do
            if x.tutorialMachine then it = x; break end
        end
        if it and it.svcOpened then
            return "④ 点清理擦灰、修好红标件，再点【通电点亮】！"
        end
        return "④ 去工作台拆侧板，擦灰、修红标、通电。"
    elseif s == 5 then
        return "⑤ 回【前台】把点亮的主机卖给小李，780 币到账！"
    end
    return "⑥ 启动资金 950 币攒齐！点【营业中 >】→【确认打烊】明天正式开干！"
end

-- 顶部引导条：文案 + 右侧【跳过】，避免和顶栏右牌抢位置
function tutorialBar()
    local t = tutorialGuideText()
    if not t then return nil end
    local skipBtn = btn("跳过", function() skipTutorial() end, "secondary", 100, 56, 20)
    skipBtn._tutAllow = true
    return UI.Panel { width = CW, padding = { 8, 12 }, gap = 10,
        backgroundColor = C.card2, borderRadius = 0, borderWidth = 1, borderColor = C.edge,
        flexDirection = "row", alignItems = "center", justifyContent = "space-between",
        children = { wrap(t, 21, C.text, CW - 144, 2), skipBtn } }
end

-- 呼吸指引圈 + 小手：只做视觉提示，不拦截点击；x,y 为圈心（一般放在按钮右下角）
function guideOverlay(x, y)
    local ring = UI.Panel { position = "absolute", left = x - 46, top = y - 46,
        width = 92, height = 92, borderRadius = 46, borderWidth = 5,
        borderColor = { 245, 183, 59, 255 }, backgroundColor = { 70, 52, 22, 255 },
        pointerEvents = "none" }
    local hand = UI.Panel { position = "absolute", left = x - 30, top = y - 88,
        width = 60, height = 60, backgroundImage = "assets/image/guide_hand.png",
        backgroundFit = "contain", imageTint = { 255, 205, 80, 255 },
        pointerEvents = "none" }
    local layer = UI.Panel { position = "absolute", left = 0, top = 0, width = W, height = H,
        pointerEvents = "none", children = { ring, hand } }
    ring:Animate { keyframes = { [0] = { scale = 1, opacity = 0.95 },
        [0.5] = { scale = 1.24, opacity = 0.35 }, [1] = { scale = 1, opacity = 0.95 } },
        duration = 1.5, loop = true, easing = "easeInOut" }
    hand:Animate { keyframes = { [0] = { translateY = 0 }, [0.5] = { translateY = -12 },
        [1] = { translateY = 0 } }, duration = 0.9, loop = true, easing = "easeInOut" }
    return layer
end

-- 相对按钮的引导：按钮自身呼吸描边 + 40px 小手，包在 overflow=visible 容器里
function wrapGuide(w, active, insideRight, bw, bh)
    if not w or not active then return w end
    bw = bw or w.width or 200
    bh = bh or w.height or 56
    -- 内层保持原始尺寸：呼吸框叠在边上，不再把按钮/卡片缩掉 8px
    w.width = bw
    w.height = bh
    -- 小按钮一律挂右下外侧，绝不压字；只有整行大按钮才偏内。
    -- 外侧手只探出 8px（正好落在按钮间距里），避免被右侧同排按钮盖住
    -- 小按钮的小手挂到右下角框边，只留一角重叠，绝不压住右侧状态文字
    local inside = insideRight and bw >= 480
    local hx = inside and (bw - 44) or (bw - 20)
    local hy = inside and (bh - 44) or (bh - 30)
    local hand = UI.Panel { position = "absolute", left = hx, top = hy,
        width = 40, height = 40, backgroundImage = "assets/image/guide_hand.png",
        backgroundFit = "contain", imageTint = { 255, 205, 80, 255 },
        pointerEvents = "none" }
    hand:Animate { keyframes = { [0] = { translateY = 0 }, [0.5] = { translateY = -9 },
        [1] = { translateY = 0 } }, duration = 0.9, loop = true, easing = "easeInOut" }
    local ring = UI.Panel { width = bw, height = bh, padding = 0,
        backgroundColor = { 0, 0, 0, 0 }, borderRadius = 0,
        borderWidth = 4, borderColor = { 255, 205, 50, 255 },
        overflow = "visible", flexDirection = "row",
        alignItems = "center", justifyContent = "center", children = { w, hand } }
    ring:Animate { keyframes = {
        [0] = { borderColor = { 255, 205, 50, 255 }, scale = 1 },
        [0.5] = { borderColor = { 255, 255, 255, 255 }, scale = 1.03 },
        [1] = { borderColor = { 255, 205, 50, 255 }, scale = 1 } },
        duration = 1.1, loop = true, easing = "easeInOut" }
    return ring
end

function screenMenu()
    local kids = { homeHeader(), pageHead("设置", "字号、音效和存档。") }
    kids[#kids + 1] = row({
        lbl("界面字号", 22, C.dim, 150),
        btn("标准", function() G.uiScale = 1.0; render() end, G.uiScale < 1.08 and "primary" or "secondary", 130, 70),
        btn("大", function() G.uiScale = 1.15; render() end, G.uiScale >= 1.08 and G.uiScale < 1.22 and "primary" or "secondary", 110, 70),
        btn("特大", function() G.uiScale = 1.28; render() end, G.uiScale >= 1.22 and "primary" or "secondary", 130, 70),
    }, { width = CW, padding = 10, backgroundColor = C.card, boxShadow = SHADOW_CARD, borderRadius = 0, gap = 10 })
    kids[#kids + 1] = cardPanel({
        lbl("店铺档案", 24, C.text),
        wrap("今日目标、修机手艺、硬件图鉴和店铺等级。", 20, C.dim, CW - 32, 2),
        btn("查看店铺档案", function() G.msg = ""; G.screen = "profile"; render() end, "primary", 300, 72, 22),
    }, { padding = 14, gap = 8 })
    local soundBtnW = math.floor((CW - 44) / 2)
    kids[#kids + 1] = cardPanel({
        lbl("声音", 24, C.text),
        wrap("可单独关闭背景音乐或操作音效，设置自动保存。", 20, C.dim, CW - 32, 2),
        row({
            btn(G.sfxMuted and "音效：关" or "音效：开", function()
                G.sfxMuted = not G.sfxMuted
                G.msg = G.sfxMuted and "操作音效已关闭。" or "操作音效已开启。"
                render()
            end, G.sfxMuted and "secondary" or "primary", soundBtnW, 74, 22),
            btn(G.bgmMuted and "音乐：关" or "音乐：开", function()
                G.bgmMuted = not G.bgmMuted
                if G.bgmMuted then
                    if _bgmSource then pcall(function() _bgmSource:Stop() end) end
                    _bgmName = nil
                    G.msg = "背景音乐已关闭。"
                else
                    G.msg = "背景音乐已开启。"
                end
                render()
            end, G.bgmMuted and "secondary" or "primary", soundBtnW, 74, 22),
        }, { width = CW - 32, gap = 10 }),
    }, { padding = 14, gap = 8 })
    kids[#kids + 1] = cardPanel({
        lbl("存档", 24, C.text),
        wrap("重开会清空当前进度，从第 1 天重新开始。", 20, C.dim, CW - 32, 2),
        btn(G.confirmReset and "再点一次 · 确认重开" or "重开一局", function()
            if not G.confirmReset then
                G.confirmReset = true
                G.msg = "重开会清空当前存档，从第 1 天重新开始。再点一次确认。"
                render(); return
            end
            resetRun()
        end, "secondary", 300, 72, 22),
    }, { padding = 14, gap = 8 })
    local backShop = btn("回前台", function() G.msg = ""; G.screen = "shop"; render() end, "secondary", CW, 80, 24)
    if tutLocked() then backShop._tutAllow = true end
    kids[#kids + 1] = backShop
    kids[#kids + 1] = wrap(G.msg, 20, C.dim, CW, 2)
    kids[#kids + 1] = UI.Panel { width = 1, height = 1, flexGrow = 1 }
    kids[#kids + 1] = tabBar("shop")
    return root(kids, SHOP_BG)
end

-- 店铺档案：把一直存着但没有页面展示的数据（今日目标/手艺/图鉴/店铺等级）汇总成一页
function screenProfile()
    local kids = { homeHeader(), pageHead("店铺档案", "第 " .. (G.day or 1) .. " 天 · 门面 Lv" .. (G.facade or 1)) }
    local inner = CW - 32

    -- 今日目标
    local goal = G.goal
    if goal then
        local prog = math.min(goal.progress or 0, goal.target or 1)
        kids[#kids + 1] = cardPanel({
            row({
                lbl("今日目标", 24, C.text),
                lbl(goal.done and "已完成" or (prog .. " / " .. goal.target), 22, goal.done and C.green or C.gold),
            }, { width = inner, justifyContent = "space-between", alignItems = "center" }),
            wrap(goal.done and ("奖励 " .. goal.reward .. " 币已到手。")
                or ("今天卖出 " .. goal.target .. " 台，奖励 " .. goal.reward .. " 币。"), 20, C.dim, inner, 2),
        }, { padding = 14, gap = 8 })
    end

    -- 修机手艺
    local s = G.skill or 0
    kids[#kids + 1] = cardPanel({
        row({
            lbl("修机手艺", 24, C.text),
            lbl(skillLabel(), 22, C.gold),
        }, { width = inner, justifyContent = "space-between", alignItems = "center" }),
        wrap(s >= 20 and "已满级，修理成功率拉满。"
            or ("再练 " .. (5 - (G.skillXp or 0)) .. " 点升到 Lv" .. (s + 1) .. "，每级修理成功率 +3%。"),
            20, C.dim, inner, 2),
    }, { padding = 14, gap = 8 })

    -- 硬件图鉴
    local have = G.dexCount or 0
    kids[#kids + 1] = cardPanel({
        row({
            lbl("硬件图鉴", 24, C.text),
            lbl(have .. " / " .. TOTAL_MODELS, 22, C.gold),
        }, { width = inner, justifyContent = "space-between", alignItems = "center" }),
        wrap(have >= TOTAL_MODELS and "全型号都经手过了，强迫症狂喜。"
            or "经手过的型号会记进图鉴，凑齐有成就感。", 20, C.dim, inner, 2),
    }, { padding = 14, gap = 8 })

    -- 店铺等级
    local lv, name = shopLevel()
    kids[#kids + 1] = cardPanel({
        row({
            lbl("店铺等级", 24, C.text),
            lbl("Lv" .. lv .. " " .. (name or ""), 22, C.gold),
        }, { width = inner, justifyContent = "space-between", alignItems = "center" }),
        wrap("展架 " .. (G.slots or 3) .. " 格 · 体力上限 " .. (G.apMax or 0) .. "。", 20, C.dim, inner, 2),
    }, { padding = 14, gap = 8 })

    kids[#kids + 1] = wrap(G.msg, 20, C.dim, CW, 2)
    kids[#kids + 1] = UI.Panel { width = 1, height = 1, flexGrow = 1 }
    kids[#kids + 1] = btn("回前台", function() G.msg = ""; G.screen = "shop"; render() end, "secondary", CW, 80, 24)
    kids[#kids + 1] = tabBar("shop")
    return root(kids, SHOP_BG)
end

-- 12 位客人：minLv 决定出场时代，builds[n] 对应该时代（2016/2019/2022/2025）的整机需求
local CUSTOMERS = {
    { name = "学生小李", portrait = "cust_student", minLv = 1, budgetMult = 0.88, sharpEye = 0.05, builds = {
        [1] = {
            { need = "开黑打团战", priority = "gpu", line = "哥！生活费就剩这点，能带得动寝室五黑打团战就行，可别让我卡成PPT！" },
            { need = "宿舍查资料写论文", priority = "office", line = "我昨晚刚恶补了两小时贴吧装机贴，别拿杂牌大雷电源糊弄学弟啊！" },
        },
        [2] = {
            { need = "吃鸡四排不卡顿", priority = "gpu", line = "跟室友四排吃鸡，落地刚枪一掉帧准成盒！你这机器自己上机测稳没？" },
            { need = "兼顾游戏和网课", priority = "gpu", line = "听说二手矿卡水挺深，虽然我看不大懂，但哥你可不能坑我生活费啊！" },
        },
        [3] = {
            { need = "高帧打瓦", priority = "gpu", line = "全宿舍都在打瓦上分，进烟掉帧太丢人了！帮我整台对得起预算的！" },
            { need = "打瓦上分主机", priority = "gpu", line = "哥你实话实说，这成色能稳稳扛过这学期不？我买回去还要晒室友呢！" },
        },
        [4] = {
            { need = "满帧打瓦与3A大作", priority = "gpu", line = "大三实习前最后攒一台，打瓦顺滑、新单机也能摸一摸，性价比帮我拿捏死！" },
        },
    } },
    { name = "退休老张头", portrait = "cust_oldman", minLv = 1, budgetMult = 0.85, sharpEye = -0.06, builds = {
        [1] = {
            { need = "看剧算账斗地主", priority = "office", line = "啥参数我老头子也不懂，能顺顺当当看戏曲、老伴斗地主不转圈就行！" },
            { need = "家用省心主机", priority = "office", line = "孩子说网上水深容易买假，我就信街口你这小店，皮实耐摔就行！" },
        },
        [2] = {
            { need = "看剧看股市行情", priority = "office", line = "老伴天天追抗战剧，我早起看看大盘，别刚点开就转半天圈圈就行。" },
        },
        [3] = {
            { need = "高清追剧视频通话", priority = "office", line = "小孙子放假要开视频聊天，电脑里还得存几千张全家福，你看着配！" },
        },
        [4] = {
            { need = "顺滑看4K剧炒股", priority = "office", line = "岁数大了怕折腾，只要看着新净、开机利索、半夜不嗡嗡响就成！" },
        },
    } },
    { name = "打印店王姐", portrait = "cust_wangjie", minLv = 1, budgetMult = 0.95, sharpEye = 0.02, female = true, builds = {
        [1] = {
            { need = "店里排版修图打表", priority = "work", line = "传单排版加打印表格，千万别客人站在柜台等出图时给我突然蓝屏啊！" },
            { need = "收银出单办公机", priority = "office", line = "一条街上抬头不见低头见的，小哥你帮姐算实在点，用住了一定给你介绍客！" },
        },
        [2] = {
            { need = "批量修图打印出单", priority = "work", line = "最近街上促销传单扎堆，同时开几张大图可千万别转得死机了！" },
        },
        [3] = {
            { need = "多开做图加前台收银", priority = "work", line = "还兼着帮网店抠图呢，多开几个窗口别卡住，姐这人只认实在耐用！" },
        },
        [4] = {
            { need = "高速排版修图出单", priority = "work", line = "学生娃排队印论文催得紧，导出干脆利索点，用着顺心姐少不了回头！" },
        },
    } },
    { name = "网管小陈", portrait = "cust_netbar", minLv = 1, budgetMult = 1.00, sharpEye = 0.14, builds = {
        [1] = {
            { need = "网吧包间替补机", priority = "gpu", line = "包间昨晚烧了一台。电容鼓没鼓、风扇换过没，我一眼能看出来，给实在货。" },
            { need = "连坐开黑机", priority = "gpu", line = "干网吧天天拆机器，有暗病瞒不住我。明码实价没毛病的话，现在就抱走。" },
        },
        [2] = {
            { need = "网咖吃鸡大厅机", priority = "gpu", line = "大厅通宵满载最吃供电和散热，别拿虚标电源和锻过炼的矿卡凑数啊。" },
        },
        [3] = {
            { need = "电竞区高刷打瓦机", priority = "gpu", line = "包间刚换的高刷屏，帧数掉下来我得扣工资。上机先跑两轮烤机我看着。" },
        },
        [4] = {
            { need = "电竞馆顶配展示机", priority = "gpu", line = "贵宾区摆门面的硬货，别给我整翻新打磨件，开机闻味儿我都知道成色。" },
        },
    } },
    { name = "包工头大壮哥", portrait = "cust_foreman", minLv = 1, budgetMult = 1.15, sharpEye = -0.05, builds = {
        [1] = {
            { need = "工地看图纸算工程量", priority = "office", line = "少念叨那些英文字母！工地灰大，能扛造、打开图纸不卡就行，差不了你钱！" },
        },
        [2] = {
            { need = "项目部算量办公机", priority = "work", line = "这破图纸越做越大，点一下卡半天真上火！今天能抱走，价钱好商量！" },
        },
        [3] = {
            { need = "三维建模查图纸", priority = "gpu", line = "甲方催着看三维图呢，我不懂显卡叫啥名，只要转视角不掉帧就中！" },
        },
        [4] = {
            { need = "工地高精度渲染机", priority = "work", line = "大项目审图等着急用，直接给整台硬实的！省得我工地上来回折腾！" },
        },
    } },
    { name = "宅男小陆", portrait = "cust_otaku", minLv = 1, budgetMult = 1.05, sharpEye = 0.05, builds = {
        [1] = {
            { need = "畅玩大型单机", priority = "gpu", line = "攒了好几个月兼职费，别的都能将就，显卡千万别给我塞亮机卡！" },
        },
        [2] = {
            { need = "高画质跑3A大作", priority = "gpu", line = "馋新单机大作好久了！平时虽然不太拆机，但帧数低了我玩着难受！" },
        },
        [3] = {
            { need = "高帧畅玩3A大作", priority = "gpu", line = "存够钱就为痛快通几个大作，帮我配得踏实点，别玩一半黑屏关机就行。" },
        },
        [4] = {
            { need = "2K/4K拉满新大作", priority = "gpu", line = "今年这几部大作画质炸裂，预算全给你，帮我挑套稳稳能爽玩的！" },
        },
    } },
    { name = "猫耳阿橙", portrait = "cust_girl", minLv = 2, budgetMult = 1.02, sharpEye = 0.00, female = true, builds = {
        [2] = {
            { need = "翻跳剪辑加开麦", priority = "work", line = "想录翻跳顺便开麦聊聊天，机箱干干净净好看点，可别录一半卡住呀~" },
        },
        [3] = {
            { need = "直播打瓦不掉帧", priority = "work", line = "我要一边打瓦一边开麦跟粉丝互动！播着播着突然花屏掉线可太社死了~" },
        },
        [4] = {
            { need = "高画质直播加剪片", priority = "work", line = "听说你手艺最稳啦！帮人家整一台又好看、推流剪片又不卡顿的嘛~" },
        },
    } },
    { name = "程序员阿凯", portrait = "cust_coder", minLv = 2, budgetMult = 1.10, sharpEye = 0.16, builds = {
        [2] = {
            { need = "写代码多开虚拟机", priority = "work", line = "编译加开好几个容器很吃核数内存，别报假参数，我回去要开检测软件逐项核。" },
        },
        [3] = {
            { need = "后端编译与多开测试", priority = "work", line = "魔改板和洋垃圾我一眼能认，待会儿用工具看一眼步进和通电时间就全露馅了。" },
        },
        [4] = {
            { need = "本地代码与小模型环境", priority = "work", line = "本地拉代码助手显存和固态必须真材实料，颗粒缩没缩水我跑一遍测速便知。" },
        },
    } },
    { name = "剪辑师小周", portrait = "cust_editor", minLv = 2, budgetMult = 1.15, sharpEye = 0.10, builds = {
        [2] = {
            { need = "商单剪辑调色导出", priority = "work", line = "甲方催着出片呢！别拿清零二手盘充新糊弄我，素材掉盘我找你拼命啊。" },
        },
        [3] = {
            { need = "剪4K带货视频", priority = "work", line = "4K多轨时间线最考验内存和盘速，黑心缩水件一拉进度条就会卡得原形毕露。" },
        },
        [4] = {
            { need = "4K多轨精剪渲染", priority = "work", line = "上百G工程等着凌晨交片，显卡编码和固态缓存真不真，导两分钟片就能试出来。" },
        },
    } },
    { name = "女主播薇薇", portrait = "cust_streamer", minLv = 3, budgetMult = 1.20, sharpEye = -0.06, female = true, builds = {
        [3] = {
            { need = "带货直播顺滑不卡", priority = "work", line = "晚上八点两千号人蹲直播间呢！机箱一定要干干净净亮堂的，旧破烂可不行呀~" },
        },
        [4] = {
            { need = "高帧游戏互动直播", priority = "work", line = "参数我真看不明白，反正上镜要好看、播一整晚别黑屏卡麦，预算好说！" },
        },
    } },
    { name = "工作室林总", portrait = "cust_boss", minLv = 3, budgetMult = 1.28, sharpEye = 0.12, builds = {
        [3] = {
            { need = "工作室后期剪辑站", priority = "work", line = "公司新招两个后期急用机子。你要是货真价实不玩猫腻，后面几十台全找你拿。" },
        },
        [4] = {
            { need = "AI算图与视频工作站", priority = "work", line = "新接的算图单子不能出岔子，我们行政验收都会查码验货，别用翻新件砸招牌。" },
        },
    } },
    { name = "阔少阿豪", portrait = "cust_richboy", minLv = 4, budgetMult = 1.45, sharpEye = -0.12, builds = {
        [4] = {
            { need = "旗舰顶配全家桶", priority = "gpu", line = "少废话！挑店里最贵、灯最炸裂的那套给本少装上，拿回寝室必须有牌面！" },
            { need = "4K全特效新游神机", priority = "gpu", line = "哥不缺那几个钱，就认“全新顶配”四个字！拿次品糊弄面子可不行啊！" },
        },
    } },
}

-- 单买散件台词：只按槽位说，不混用整机需求
local PART_LINES = {
    cpu = {
        naive = { "电脑开个网页都喘大气，啥代啥针脚我也不懂，师傅看着给换个利索的！" },
        mid   = { "家里老机器干活越来越慢，想单收颗能直接插上的顺手处理器升级。" },
        sharp = { "原配主板还能用，单拿颗针脚对得上、别是压过盖打磨的二手U。" },
    },
    mb = {
        naive = { "机箱里那块大板子老自己重启，我认不全接口，你帮挑块稳当能用的！" },
        mid   = { "老主板电容鼓包了老蓝屏，来换块接口能接回原机箱和旧U的板子。" },
        sharp = { "别拿修过南桥的拆机烂板充新，供电稳、针脚没歪再报价。" },
    },
    ram = {
        naive = { "开两个窗口就卡死，别人说加根条子就好，我不懂代次你帮配一条！" },
        mid   = { "平时多开点软件内存老爆红，来补一条能稳稳兼容点亮的。" },
        sharp = { "同平台兼容条就行，颗粒别混搭杂牌黑片，能稳跑默认频率我就收。" },
    },
    gpu = {
        naive = { "想玩游戏老提示显存不够，啥核心参数我不懂，看着别太差能亮就行！" },
        mid   = { "旧显卡风扇吱呀响快撑不住了，挑张成色实在、别花屏的独显换上。" },
        sharp = { "就差一张显卡收尾，别拿水洗翻新矿卡糊弄，待会儿我看金手指和背板。" },
    },
    hdd = {
        naive = { "照片越存越多电脑动不动卡住，想加块大一点的硬盘，你拿主意吧！" },
        mid   = { "老硬盘开机慢得急死人，单换块读写快点、能多装点东西的盘。" },
        sharp = { "要健康度实在的硬盘扩容，别拿改过通电时间的清零盘坑人。" },
    },
    psu = {
        naive = { "昨天一打游戏主机啪就黑了，听说是电源不行？给我换个皮实不炸的！" },
        mid   = { "刚换了块显卡怕老电源扛不住，来单挑一颗瓦数足点的稳当电源。" },
        sharp = { "拒绝杂牌虚标红星炸弹！额定瓦数实打实够用、线材没焦味才拿走。" },
    },
}

function makeFrontGuest()
    if G.day == 1 and not G.tutorialDone then
        return { name = "学生小李", portrait = "cust_student", mode = "build",
            budget = 600, need = "开黑打团战", priority = "gpu",
            line = "哥！生活费就剩这点，能带得动寝室五黑打团战就行，可别让我卡成PPT！",
            partSlot = "gpu", partName = "显卡", wantsNew = false,
            sharpEye = 0.05, tutorial = true }
    end
    local lv = shopLevel()
    local pool = {}
    for _, c in ipairs(CUSTOMERS) do
        if (c.minLv or 1) <= lv then pool[#pool + 1] = c end
    end
    local c = pool[rnd(#pool)] or CUSTOMERS[1]
    local facadeBonus = 0
    if (G.facade or 1) >= 3 then facadeBonus = 0.22
    elseif (G.facade or 1) == 2 then facadeBonus = 0.10 end
    local showcaseBonus = math.min(showcaseCap(), #(G.showcase or {})) * 0.02
    local bonus = 1 + (G.eventCustomerBonus or 0) + facadeBonus + showcaseBonus
    -- 口碑决定客群比例：低口碑散件客 50%~60%，高口碑整机客 80%~85%
    local rep = G.rep or 0
    local buildChance = 0.42
    if rep >= 40 then buildChance = 0.83
    elseif rep >= 20 then buildChance = 0.70
    elseif rep >= 8 then buildChance = 0.58 end
    if rnd() < buildChance then
        local defs = c.builds[lv] or c.builds[c.minLv] or c.builds[1]
        local def = defs[rnd(#defs)]
        local budget = math.max(100, math.floor(
            eraBudget(lv, G.day) * (c.budgetMult or 1) * bonus / 10) * 10)
        return { name = c.name, portrait = c.portrait, mode = "build",
            budget = budget, need = def.need, priority = def.priority, line = def.line,
            partSlot = "gpu", partName = "显卡", wantsNew = (rnd() < 0.5),
            sharpEye = c.sharpEye or 0, female = c.female }
    end
    -- 散件客优先问玩家仓库里真有的槽位，避免“有客无货”白跑
    local allSlots = ASSEMBLY_SLOTS.pc
    local have, seen = {}, {}
    for _, p in ipairs(G.partsInv or {}) do
        if p.kind == "pc" and p.slot and not p.fault and not p.undetected and not seen[p.slot] then
            seen[p.slot] = true
            have[#have + 1] = p.slot
        end
    end
    local slot
    if #have > 0 and rnd() < 0.75 then
        slot = have[rnd(#have)]
    else
        slot = allSlots[rnd(#allSlots)]
    end
    local list = (HARDWARE.pc and HARDWARE.pc[slot]) or {}
    local sum, n = 0, 0
    for _, hw in ipairs(list) do
        if hw.channel ~= "yang" and eraIndex(hw.era) <= lv then
            sum = sum + (hw.used or math.floor((hw.price or 0) * 0.5)); n = n + 1
        end
    end
    local avgRef = (n > 0) and (sum / n) or 150
    local budget = math.max(80, math.floor(
        (avgRef * (1.30 + rnd() * 0.40) + 45) * (c.budgetMult or 1) * bonus / 10) * 10)
    -- 既然优先问仓库里有的槽位，预算至少覆盖该槽位最便宜一件的“诚实价 + 手工费”
    local cheapest
    for _, p in ipairs(G.partsInv or {}) do
        if p.kind == "pc" and p.slot == slot and not p.fault and not p.undetected then
            local deal = partHonestPrice(p) + partInstallFee(p)
            if not cheapest or deal < cheapest then cheapest = deal end
        end
    end
    if cheapest then
        budget = math.max(budget, math.floor(cheapest * (1.03 + rnd() * 0.12) / 10) * 10)
    end
    local eye = c.sharpEye or 0
    local pt = PART_LINES[slot] or PART_LINES.gpu
    local lines = (eye <= -0.05 and pt.naive) or (eye >= 0.10 and pt.sharp) or pt.mid
    return { name = c.name, portrait = c.portrait, mode = "part",
        budget = budget, line = lines[rnd(#lines)],
        partSlot = slot, partName = partSlotName("pc", slot),
        wantsNew = (rnd() < 0.5), sharpEye = c.sharpEye or 0, female = c.female }
end

local function machineTiers(it)
    local cpu, ram, gpu = 0, 0, 0
    for _, p in ipairs((it.build and it.build.parts) or {}) do
        local slot = p.slot or p.key
        local tier = p.tier or 0
        if slot == "cpu" then cpu = tier
        elseif slot == "ram" then ram = tier
        elseif slot == "gpu" then gpu = tier end
    end
    if gpu == 0 then
        if it.gpu == "high" then gpu = 4
        elseif it.gpu == "low" then gpu = 2 end
    end
    return cpu, ram, gpu
end

function buildPriorityOf(need, priority)
    if priority == "gpu" or priority == "work" or priority == "office" then return priority end
    need = need or ""
    if need:find("打瓦", 1, true) or need:find("网游", 1, true) or need:find("吃鸡", 1, true)
        or need:find("3A", 1, true) or need:find("单机", 1, true) or need:find("开黑", 1, true) then
        return "gpu"
    end
    if need:find("剪辑", 1, true) or need:find("直播", 1, true) or need:find("代码", 1, true)
        or need:find("AI", 1, true) or need:find("排版", 1, true) or need:find("建模", 1, true) then
        return "work"
    end
    return "office"
end

function shelfRejectChance(price, baseSell)
    local markup = (price or 0) / math.max(1, baseSell or price or 1)
    if markup <= 1.15 then return 0, markup end
    return math.min(0.75, (markup - 1.15) / 0.25 * 0.70), markup
end

function findBuildCandidate(budget, need, priority, fg)
    -- 只认已经摆到前台展架的整机；按客人用途挑，预算内优先对口，其次跑分高
    local best, bestPrice, bestWeak, rejectedAny = nil, nil, false, false
    local bestKey, bestScore = -1, -1
    local pri = buildPriorityOf(need, priority)
    local rolls, rejectedMap
    if fg then
        fg.shelfRolls = fg.shelfRolls or {}
        fg.shelfRejected = fg.shelfRejected or {}
        rolls = fg.shelfRolls
        rejectedMap = fg.shelfRejected
    end
    for _, e in ipairs(G.display or {}) do
        local it = e.it
        if it and (it.assembled or it.state == "listed") and e.price <= (budget or 4500) then
            local baseSell = it.sell or e.price or 1
            local rejChance = shelfRejectChance(e.price, baseSell)
            local refused = false
            if rejChance > 0 then
                if rolls then
                    if rolls[it] == nil then rolls[it] = rnd() end
                    if rejectedMap[it] or rolls[it] < rejChance then
                        refused = true
                        if not rejectedMap[it] then
                            rejectedMap[it] = true
                            fg.shelfRejectNotified = false
                        end
                    end
                elseif rnd() < rejChance then
                    refused = true
                end
            end
            if refused then
                rejectedAny = true
            else
                recomputeMachineStats(it)
                local score = it.score or 0
                local cpu, ram, gpu = machineTiers(it)
                local key, weak = score, false
                if pri == "gpu" then
                    if gpu > 0 then
                        key = 100000 + gpu * 10000 + score
                    else
                        weak = true
                    end
                elseif pri == "work" then
                    key = math.min(cpu, ram) * 100000 + (cpu + ram) * 10000 + score
                end
                if key > bestKey or (key == bestKey and (score > bestScore
                    or (score == bestScore and e.price > (bestPrice or 0)))) then
                    best, bestPrice, bestWeak = it, e.price, weak
                    bestKey, bestScore = key, score
                end
            end
        end
    end
    return best, bestPrice, bestWeak, rejectedAny
end

-- ===== 前台三态共用舞台：同一木柜台 / 同一小票位置 =====
-- 展架招牌图示：前台统一用彩灯新主机图标（原 icon_pc.png 仍保留给仓库旧机）
local function shopHeroIcon()
    return "assets/image/icon_pc_rgb.png"
end

local function shopTopBar(opts)
    opts = opts or {}
    local shown, slots = #(G.display or {}), (G.slots or 3)
    local shelf = UI.Panel { width = 292, height = 72, padding = { 0, 10 }, gap = 8,
        backgroundColor = C.card, boxShadow = SHADOW_CARD, borderRadius = 0, borderWidth = 1, borderColor = C.edge,
        flexDirection = "row", alignItems = "center",
        onClick = function() G.msg = ""; G.screen = "display"; render() end,
        children = {
            icon(shopHeroIcon(), 48),
            UI.Panel { flexDirection = "column", alignItems = "flex-start", gap = 1, children = {
                lbl("展架 " .. shown .. "/" .. slots .. " 台", 20, C.text),
                lbl(shown == 0 and "空架，点开上货" or "点开整理展架", 20, C.dim),
            } },
        } }
    local open = UI.Panel { width = 216, height = 72, padding = { 6, 10 }, gap = 10,
        backgroundColor = C.card, boxShadow = SHADOW_CARD, borderRadius = 0, borderWidth = 1, borderColor = C.edge,
        flexDirection = "row", alignItems = "center", justifyContent = "center",
        onClick = function() shopNightConfirm = not shopNightConfirm; G.msg = ""; render() end,
        children = {
            UI.Panel { width = 10, height = 10, borderRadius = 5, backgroundColor = C.green },
            lbl("营业中", 22, C.amber),
            lbl(">", 20, C.dim),
        } }
    -- 扩店·工具入口：钱够升店亮绿点，买得起未购工具亮金点
    local lvNow = shopLevel()
    local nextLv = SHOP_LEVELS[lvNow + 1]
    local canUp = nextLv and (G.money or 0) >= (nextLv.cost or 0)
    local canTool = false
    for _, t in ipairs(TOOLS) do
        local locked = t.unlockRep and (G.rep or 0) < t.unlockRep
        if not G.tools[t.key] and not locked and (G.money or 0) >= t.price then
            canTool = true; break
        end
    end
    local dotCol = canUp and C.green or (canTool and C.gold or nil)
    local toolsKids = {
        icon("assets/image/ico_wrench.png", 32),
        lbl("扩店·工具", 20, C.text),
    }
    if dotCol then
        toolsKids[#toolsKids + 1] = UI.Panel { position = "absolute", left = 188, top = 12,
            width = 10, height = 10, borderRadius = 5, backgroundColor = dotCol }
    end
    local toolsBtn = UI.Panel { width = 208, height = 72, padding = { 6, 10 }, gap = 8,
        backgroundColor = C.card, boxShadow = SHADOW_CARD, borderRadius = 0, borderWidth = 1, borderColor = C.edge,
        flexDirection = "row", alignItems = "center",
        onClick = function() G.msg = ""; G.screen = "tools"; render() end,
        children = toolsKids }
    if opts.guideNight then
        open._tutAllow = true
        open = wrapGuide(open, true, false, 216, 72)
    end
    local kids = { row({ shelf, toolsBtn, UI.Panel { width = 1, height = 1, flexGrow = 1 }, open },
        { width = CW, justify = "space-between" }) }
    if shopNightConfirm then
        local yes = btn("确认打烊", function()
            shopNightConfirm = false
            G.screen = "night"
            render()
        end, "primary", 224, 72, 22)
        if opts.guideNight then yes = tutMark(wrapGuide(yes, true, false, 224, 72)) end
        kids[#kids + 1] = UI.Panel { width = CW, padding = { 10, 14 }, gap = 10,
            backgroundColor = C.card, boxShadow = SHADOW_CARD, borderRadius = 0, borderWidth = 1, borderColor = C.edge,
            flexDirection = "row", alignItems = "center", children = {
                wrap("现在打烊？今天没做完的事会直接过夜。", 20, C.text, 520, 2),
                UI.Panel { width = 1, height = 1, flexGrow = 1 },
                yes,
                btn("再等等", function() shopNightConfirm = false; render() end, "secondary", 150, 72, 20),
            } }
    end
    return UI.Panel { width = CW, flexDirection = "column", gap = 8, children = kids }
end

-- 客人居中站在柜台后，预算吊牌挂在身旁；无客时原位留白，保证小票不跳位
local function shopGuest(opts)
    opts = opts or {}
    local kids = {}
    if opts.portrait then
        local pw, ph = opts.width or 520, opts.height or 720
        -- 立绘底图自带一道浅色平切边：下移 16px 并用 overflow 裁掉，落到木柜台后沿
        local portrait = UI.Panel { position = "absolute", left = 0, top = 16,
            width = pw, height = ph,
            backgroundImage = "assets/image/" .. opts.portrait .. ".png", backgroundFit = "contain" }
        portrait:Animate { keyframes = {
            [0] = { opacity = 0, translateY = 34 },
            [0.7] = { opacity = 1, translateY = 0 },
            [1] = { opacity = 1, translateY = 0 },
        }, duration = 0.5, easing = "easeOut" }
        kids[#kids + 1] = UI.Panel { width = pw, height = ph, overflow = "hidden",
            marginBottom = -16, children = { portrait } }
    else
        kids[#kids + 1] = lbl("暂时没有新客", 22, C.dim)
    end
    if opts.tag or opts.tagText then
        local tagKids = {}
        if opts.tag then
            tagKids[#tagKids + 1] = lbl("客人预算", 20, C.paperInk)
            tagKids[#tagKids + 1] = lbl(opts.tag .. " 币", 28, C.paperInk)
        else
            tagKids[#tagKids + 1] = lbl("售后回访单", 20, C.paperInk)
            tagKids[#tagKids + 1] = lbl(opts.tagSub or "柜台前就近处理", 20, C.warnInk)
        end
        local tagPanel = UI.Panel { width = 210, padding = { 10, 12 }, gap = 2, borderRadius = 0,
            backgroundColor = C.paper, backgroundImage = "assets/image/ui_ticket_paper.png",
            backgroundFit = "fill", borderWidth = 1, borderColor = C.edge,
            flexDirection = "column", alignItems = "flex-start", children = tagKids }
        kids[#kids + 1] = UI.Panel { flexDirection = "column", alignItems = "center", gap = 0,
            marginBottom = 8, children = { UI.Panel { width = 2, height = 28, backgroundColor = C.edge }, tagPanel } }
    end
    return UI.Panel { width = CW, flexGrow = 1, flexBasis = 0, minHeight = 0,
        flexDirection = "row", alignItems = "flex-end", justifyContent = "center",
        gap = 20, children = kids }
end

local function shopTicket(ticketKids, opts)
    opts = opts or {}
    return UI.Panel { width = CW, minHeight = opts.minHeight or 220,
        padding = { 16, 22, 24, 22 }, gap = 10, backgroundColor = C.paper,
        backgroundImage = "assets/image/ui_ticket_paper.png", backgroundFit = "fill",
        borderRadius = 0, borderWidth = 1, borderColor = C.edge,
        flexDirection = "column", alignItems = "flex-start", children = ticketKids }
end

local function shopStage(ticketKids, opts)
    opts = opts or {}
    local kids = { homeHeader() }
    if opts.tutorialBar then
        local tb = tutorialBar()
        if tb then kids[#kids + 1] = tb end
    end
    if not opts.hideTop then kids[#kids + 1] = shopTopBar(opts) end
    kids[#kids + 1] = shopGuest(opts)
    kids[#kids + 1] = UI.Panel { width = CW, height = 8,
        backgroundImage = "assets/image/ui_divider_edges.png", backgroundFit = "fill", opacity = 0.6 }
    kids[#kids + 1] = shopTicket(ticketKids, opts)
    if G.msg and G.msg ~= "" then kids[#kids + 1] = wrap(G.msg, 20, C.dim, CW, 2) end
    kids[#kids + 1] = tabBar("shop", opts.glow)
    if FX.coin then
        FX.coin = false
        kids[#kids + 1] = fxCoinLayer(FX.coinText)
        FX.coinText = ""
    end
    return root(kids, SHOP_BG)
end

-- 第 1 天新手剧本：柜台固定走 5 步，不走随机客人
function screenShopTutorial()
    local s = G.tutStep or 1
    if s == 2 or s == 3 then
        ensureDay1TutorialMachine()
        G.tutStep = 4
        s = 4
    end
    local TW = CW - 56
    local ticketKids = {}

    local function ticketHead(title, right)
        local rk = { lbl(title, 24, C.paperInk) }
        if right then rk[#rk + 1] = lbl(right, 20, C.paperInk) end
        return row(rk, { width = TW, justify = "space-between" })
    end

    local portrait, tag = "cust_student", 120
    if s <= 1 then
        local sellBtn = tutMark(wrapGuide(btn("卖他 120 币", function()
            local idx
            for i, p in ipairs(G.partsInv or {}) do
                if p.kind == "pc" and p.slot == "ram" then idx = i; break end
            end
            if not idx then G.msg = "内存不在柜里了。"; render(); return end
            local p = table.remove(G.partsInv, idx)
            G.money = (G.money or 0) + 120
            G.led.income = (G.led.income or 0) + 120
            G.ap = math.max(0, (G.ap or 4) - 1)
            G.rep = (G.rep or 0) + 1
            G.tutStep = 4
            ensureDay1TutorialMachine()
            FX.coin = true
            FX.coinText = "+120 币"
            playSfx("deal", 1.05, 0.6)
            G.msg = "卖出 " .. (p.model or "内存") .. "，120 币到手！店里那台待修旧主机，去工作台收拾一下。"
            render()
        end, "primary", 260, 80, 25), true, false, 260, 80))
        ticketKids = {
            ticketHead("学生小李", "首单 · 内存"),
            wrap("哥！急缺一条内存条，120 币我直接抱走成不？", 22, C.paperInk, TW, 2),
            wrap("求购配件：内存 · 预算 120 币", 20, C.paperInk, TW, 1),
            row({ sellBtn,
                btn("换一位", function()
                    G.msg = "今天先做这单，别挑客人。"; render()
                end, "secondary", 160, 72, 22) }, { width = TW, gap = 10 }),
        }
    elseif s == 4 then
        portrait, tag = nil, nil
        ticketKids = {
            ticketHead("暂时没有新客", "第 1 天 · 修整机"),
            wrap("店里那台待修旧主机，去工作台拆侧板、擦灰、修红标、通电。", 22, C.paperInk, TW, 2),
            row({ tutMark(btn("去工作台", function() G.screen = "workbench"; render() end,
                "primary", 260, 80, 25)) }, { width = TW }),
        }
    elseif s == 5 then
        local it
        for _, x in ipairs(G.own or {}) do
            if x.tutorialMachine and x.state == "fixed" then it = x; break end
        end
        if it then
            local sellBtn2 = tutMark(wrapGuide(btn("卖给他 780 币", function()
                for i, x in ipairs(G.own or {}) do
                    if x == it then table.remove(G.own, i); break end
                end
                for i, e in ipairs(G.display or {}) do
                    if e.it == it then table.remove(G.display, i); break end
                end
                G.money = (G.money or 0) + 780
                G.led.income = (G.led.income or 0) + 780
                -- 前台成交扣 1 点体力，但引导步 5 绝不因体力卡死
                G.ap = math.max(0, (G.ap or 1) - 1)
                G.rep = (G.rep or 0) + 1
                G.tutStep = 6
                FX.coin = true
                FX.coinText = "+780 币"
                playSfx("deal", 1.05, 0.65)
                G.msg = "成交！780 币到账，启动资金 950 币。"
                render()
            end, "primary", 260, 80, 25), true, false, 260, 80))
            tag = 780
            ticketKids = {
                ticketHead("学生小李", "回头客 · 整机"),
                wrap("“哎哟真亮了！这配置回宿舍开黑正正好，780 币我直接抱走！”",
                    22, C.paperInk, TW, 2),
                wrap((it.model and it.model.name) or "翻新整机", 20, C.paperInk, TW, 1),
                row({ sellBtn2 }, { width = TW, gap = 10 }),
            }
        else
            tag = 780
            ticketKids = {
                ticketHead("学生小李", "回头客 · 整机"),
                wrap("那台翻新机呢？点亮了我就收。", 22, C.paperInk, TW, 2),
                row({ tutMark(btn("去工作台", function() G.screen = "workbench"; render() end,
                    "primary", 260, 80, 25)) }, { width = TW }),
            }
        end
    else
        portrait, tag = nil, nil
        ticketKids = {
            ticketHead("启动资金到账", "第 1 天收尾"),
            wrap("⑥ 启动资金 950 币到手！", 22, C.paperInk, TW, 1),
            wrap("点右上角【营业中 >】→【确认打烊】收工，明天正式开干！", 22, C.paperInk, TW, 2),
        }
    end

    local glow = (s == 4) and "workbench" or nil
    return shopStage(ticketKids, { portrait = portrait, tag = tag,
        width = 520, height = 700, glow = glow, guideNight = (s >= 6), tutorialBar = true })
end

function screenShop()
    if G.day == 1 and not G.tutorialDone and (G.tutStep or 0) >= 1 then
        return screenShopTutorial()
    end
    if not G.frontGuest then G.frontGuest = makeFrontGuest() end
    local fg = G.frontGuest
    local TW = CW - 56

    if G.afterSaleOffer then
        local o = G.afterSaleOffer
        local extra = math.max(30, math.floor((o.sell or 0) * 0.15))
        local ticketKids = {
            row({ lbl("售后回访单 · " .. (o.custName and (o.custName .. " · ") or "") .. o.name,
                    24, C.paperInk),
                lbl("柜台前 · 0 体力", 20, C.paperInk) },
                { width = TW, justify = "space-between" }),
            wrap("客人说" .. ((o.mode == "part") and "装上去没反应" or "开机没反应")
                .. "。懂行的都知道，十有八九是线插错、开关没开或内存松了。",
                22, C.paperInk, TW, 2),
            UI.Panel { width = TW, height = 6,
                backgroundImage = "assets/image/ui_divider_edges.png",
                backgroundFit = "fill", opacity = 0.6 },
            row({
                btn("老实弄好 · 0 体力", function()
                    G.rep = (G.rep or 0) + 2
                    G.afterSaleOffer = nil
                    G.msg = "上门把线重新插好，机器正常点亮，口碑 +2。"
                    playSfx("repair_ok", 1.0, 0.55)
                    render()
                end, "primary", 380, 72, 22),
                btn("黑心忽悠 · +" .. extra .. " 币", function()
                    G.afterSaleOffer = nil
                    if rnd() < 0.45 then
                        local refund = math.min(G.money, o.refund or 0)
                        if G.money - refund < 50 then refund = math.max(0, G.money - 50) end
                        G.money = G.money - refund
                        G.led.afterSale = (G.led.afterSale or 0) + refund
                        G.rep = math.max(0, (G.rep or 0) - 4)
                        G.msg = "忽悠被当场拆穿，赔了 " .. refund .. " 币" .. "，口碑 -4。"
                    else
                        G.money = G.money + extra
                        G.led.income = (G.led.income or 0) + extra
                        G.rep = math.max(0, (G.rep or 0) - 1)
                        G.msg = "收了个上门费 " .. extra .. " 币" .. "，客人还蒙在鼓里，口碑 -1。"
                    end
                    render()
                end, "danger", 380, 72, 22),
            }, { width = TW, gap = 10 }),
        }
        return shopStage(ticketKids, { portrait = o.portrait or "cust_oldman",
            tagText = "售后回访单", tagSub = "柜台前就近处理" })
    end

    local cand, cprice, weakMatch, rejectedByMarkup = findBuildCandidate(fg.budget, fg.need, fg.priority, fg)
    if fg.mode == "build" and rejectedByMarkup and not fg.shelfRejectNotified then
        fg.shelfRejectNotified = true
        playSfx("refuse", 1.0, 0.65)
        if not cand then
            G.msg = "客人看了一眼标价直摇头：这机子溢价太狠，不值这个数。"
        end
    end
    local overEntry, overLo
    if fg.mode == "build" and not cand then
        for _, e in ipairs(G.display or {}) do
            if e.it and (e.it.assembled or e.it.state == "listed")
                and not (fg.shelfRejected and fg.shelfRejected[e.it])
                and e.price > (fg.budget or 0) then
                local lo = math.floor((e.it.sell or e.price or 0) * 0.7)
                if not overEntry or lo < overLo then
                    overEntry, overLo = e, lo
                end
            end
        end
    end
    local tutorial = (G.day == 1 and not G.tutorialDone)
    -- 散件客：先数清同槽位现货与待清修件，再决定主按钮往哪带
    local partReady, partWaiting = 0, 0
    if fg.mode == "part" then
        for _, p in ipairs(G.partsInv or {}) do
            if p.kind == "pc" and p.slot == fg.partSlot then
                if p.undetected or p.fault then
                    partWaiting = partWaiting + 1
                else
                    partReady = partReady + 1
                end
            end
        end
    end
    local primaryLabel, primaryFn
    if fg.mode == "build" then
        if cand then
            primaryLabel = "交付装机"
            primaryFn = function()
                G.buildOrder = { name = fg.name, budget = fg.budget, use = fg.need,
                    priority = fg.priority, day = G.day, rep = 1 }
                G.deliver = { mode = "build", item = cand, price = cprice or cand.sell, weakMatch = weakMatch }
                G.screen = "deliver"
                render()
            end
        elseif tutorial then
            primaryLabel = "接单去装机"
            primaryFn = function()
                G.buildOrder = { name = fg.name, budget = fg.budget, use = fg.need,
                    priority = fg.priority, day = G.day, rep = 1 }
                if not G.svcItem then
                    for _, it in ipairs(G.own or {}) do
                        if it.state == "junk" or it.state == "needfix" or it.state == "open" then
                            G.svcItem = it; break
                        end
                    end
                end
                G.screen = "workbench"
                G.msg = "去工作台把这台旧机拆开、清理修好。"
                render()
            end
        else
            primaryLabel = "接单去装机"
            primaryFn = function()
                G.buildOrder = { name = fg.name, budget = fg.budget, use = fg.need,
                    priority = fg.priority, day = G.day, rep = 1 }
                G.assembly = { kind = "pc", selected = {}, result = nil }
                G.screen = "assemble"
                render()
            end
        end
    else
        if partReady > 0 then
            primaryLabel = fg.female and "挑块卖她" or "挑块卖他"
            primaryFn = function()
                G.stockTab = "parts"
                G.partsFilter = fg.partSlot
                G.screen = "stock"
                G.msg = "已筛出" .. fg.partName .. "，挑一件卖给客人。"
                render()
            end
        elseif partWaiting > 0 then
            primaryLabel = "先去散件清修"
            primaryFn = function()
                G.msg = "店里的" .. fg.partName .. "还没清理/修好，先去散件清修。"
                G.screen = "part_bench"
                render()
            end
        else
            primaryLabel = "去进货淘件"
            primaryFn = function()
                G.msg = "店里没有可卖的" .. fg.partName .. "，去进货淘一件。"
                G.screen = "source"
                render()
            end
        end
    end
    local needText = (fg.mode == "build") and fg.need
        or ("求购配件：" .. fg.partName .. " · 预算 " .. fg.budget .. " 币")

    local ticketKids = {}
    local head = { lbl(fg.name, 24, C.paperInk) }
    -- 右侧吊牌已显示预算时，小票右上角不再重复写预算
    ticketKids[#ticketKids + 1] = row(head, { width = TW, justify = "space-between" })
    ticketKids[#ticketKids + 1] = wrap(fg.line or needText, 22, C.paperInk, TW, 2)
    ticketKids[#ticketKids + 1] = wrap(needText, 20, C.paperInk, TW, 1)
    if fg.mode == "part" then
        ticketKids[#ticketKids + 1] = wrap(
            (partReady > 0 and ("散件柜现货 " .. partReady .. " 件可卖")
                or "散件柜暂时没有可卖好件")
            .. ((partWaiting > 0) and (" · 待清修 " .. partWaiting .. " 件") or ""),
            20, (partReady > 0) and C.greenInk or C.warnInk, TW, 2)
    end

    local fixedInStock = false
    for _, it in ipairs(G.own or {}) do
        if it.state == "fixed" then fixedInStock = true; break end
    end
    if fg.mode == "build" and #(G.display or {}) == 0 and fixedInStock then
        ticketKids[#ticketKids + 1] = wrap("仓库有修好的整机，摆上展架客人才会买：",
            20, C.paperInk, TW, 1)
        ticketKids[#ticketKids + 1] = btn("去整机槽上展架", function()
            G.msg = ""
            G.stockTab = "machines"
            G.screen = "stock"
            render()
        end, "secondary", 360, 72, 22)
    end

    ticketKids[#ticketKids + 1] = row({
        btn(primaryLabel, primaryFn, "primary", 420, 80, 25),
        btn("换一位", function()
            G.buildOrder = nil
            G.frontGuest = makeFrontGuest()
            render()
        end, "secondary", 160, 72, 22),
    }, { gap = 10, width = TW })

    if rejectedByMarkup and not cand and not tutorial then
        ticketKids[#ticketKids + 1] = wrap("客人看了一眼标价直摇头：这机子溢价太狠，不值这个数。",
            20, C.warnInk, TW, 2)
    end
    if overEntry and not tutorial then
        if fg.budget >= (overLo or 0) then
            local ee = overEntry
            ticketKids[#ticketKids + 1] = wrap("展架整机标价 " .. ee.price .. " 币超预算，可直接让利卖：",
                20, C.warnInk, TW, 2)
            ticketKids[#ticketKids + 1] = btn("按预算 " .. fg.budget .. " 币卖展架整机", function()
                G.buildOrder = { name = fg.name, budget = fg.budget, use = fg.need,
                    priority = fg.priority, day = G.day, rep = 1 }
                G.deliver = { mode = "build", item = ee.it, price = fg.budget }
                G.screen = "deliver"
                render()
            end, "secondary", 460, 72, 22)
        else
            ticketKids[#ticketKids + 1] = wrap("展架整机最低 " .. overLo
                .. " 币，超客人预算，可【换一位】或去仓库换低价配件。", 20, C.warnInk, TW, 2)
        end
    end

    return shopStage(ticketKids, { portrait = fg.portrait, tag = fg.budget,
        width = 520, height = 700, minHeight = 260 })
end

function screenSource()
    local kids = { homeHeader() }
    local tutBarSource = tutorialBar()
    if tutBarSource then kids[#kids + 1] = tutBarSource end

    local newGuide = false
    local yardGuide = false
    local visited = G.visitedMarketToday
    local cardW = math.floor((CW - 14) / 2)

    local function zoneHead(title, tag, tagCol)
        return UI.Panel { width = CW, padding = { 10, 14 }, gap = 8,
            backgroundColor = C.cardD, borderRadius = 0, borderWidth = 1, borderColor = C.edge,
            flexDirection = "row", alignItems = "center", children = {
                icon("assets/image/ico_shoppingCart.png", 32),
                lbl(title, 26, C.text),
                UI.Panel { width = 1, height = 1, flexGrow = 1 },
                lbl(tag, 20, tagCol or C.gold),
            } }
    end

    -- 橱窗卡：整卡可点，右上角轻量 ">"，只留店名 + 1 句卖点
    local function shopCard(o)
        local cardH = 156
        local infoW = cardW - 156
        local card = UI.Panel { width = cardW, height = cardH, padding = 14, gap = 6,
            backgroundColor = C.card, boxShadow = SHADOW_CARD, borderRadius = 0, borderWidth = 3, borderColor = o.edge,
            flexDirection = "column", alignItems = "flex-start", justifyContent = "center",
            onClick = o.fn,
            children = {
                UI.Panel { position = "absolute", left = cardW - 42, top = 8,
                    width = 30, height = 30, alignItems = "center", justifyContent = "center",
                    pointerEvents = "none", children = { lbl(">", 28, C.dim) } },
                row({ icon(o.icon, 78),
                    UI.Panel { width = infoW, flexDirection = "column",
                        alignItems = "flex-start", gap = 4, children = {
                            lbl(o.name, 26, C.text, infoW),
                            wrap(o.desc, 20, C.dim, infoW, 1),
                        } } }, { width = cardW - 28, gap = 12 }),
            } }
        if o.guide then
            card._tutAllow = true
            card = wrapGuide(card, true, true, cardW, cardH)
            if card then card._tutAllow = true end
        end
        return card
    end

    -- 上半区：华南电脑城 2×2 灯箱，四区共享当日首进 1 点体力
    kids[#kids + 1] = zoneHead("华南电脑城",
        visited and "今日已进店 · 免费逛" or "今日首进 -1 体力 · 四区畅逛",
        visited and C.green or C.gold)
    kids[#kids + 1] = row({
        shopCard { name = "高档旗舰专柜", desc = "当代新皇 · 土豪急单",
            icon = "assets/image/icon_pc_rgb.png", edge = { 245, 183, 59, 210 },
            guide = newGuide, fn = function()
                chargeVisit("Market")
                G.marketPartsKind = "pc"; G.marketCounter = "hi"; G.marketSlot = "cpu"
                G.screen = "market_parts"; render()
            end },
        shopCard { name = "中档装机柜台", desc = "走量主流 · 稳赚不赔",
            icon = "assets/image/icon_pc.png", edge = { 88, 164, 232, 200 },
            fn = function()
                chargeVisit("Market")
                G.marketPartsKind = "pc"; G.marketCounter = "mid"; G.marketSlot = "cpu"
                G.screen = "market_parts"; render()
            end },
    }, { width = CW, gap = 14 })
    kids[#kids + 1] = row({
        shopCard { name = "老陈二手档口", desc = "通电保亮 · 好件折价",
            icon = "assets/image/npc_market_boss.png", edge = { 178, 122, 72, 210 },
            fn = function()
                chargeVisit("Market")
                G.screen = "used_parts"; render()
            end },
        shopCard { name = "地下洋垃圾区", desc = "E3/E5 · ECC · 矿卡宝库",
            icon = "assets/image/pile_wangba.png", edge = { 176, 108, 228, 210 },
            fn = function()
                chargeVisit("Market")
                G.yangSlot = G.yangSlot or "cpu"
                G.screen = "yang_parts"; render()
            end },
    }, { width = CW, gap = 14 })

    -- 下半区：城东废品站跨栏实景横幅，独立扣体力、可砍价
    local yardDesc = (G.day == 1) and "第一堆刚拉回台旧主机，过去翻一翻。"
        or "三处都能翻，挑中好件还能跟老板砍价。"
    local yardBtn = btn("钻废品堆 >", function()
        chargeVisit("Yard")
        G.yardSel = 1
        G.screen = "scrap_parts"; render()
    end, "primary", 260, 78, 24)
    if yardGuide then yardBtn = tutMark(wrapGuide(yardBtn, true, false, 260, 78)) end
    -- 直接用 bg_yard 实景，左侧压半透深色底卡衬托文字，不再叠 pile_wangba 贴图
    kids[#kids + 1] = UI.Panel { width = CW, flexGrow = 1, minHeight = 380, borderRadius = 0,
        backgroundImage = YARD_BG, backgroundFit = "cover",
        borderWidth = 3, borderColor = { 210, 168, 72, 190 },
        flexDirection = "row", alignItems = "center", padding = 22, gap = 16,
        children = {
            UI.Panel { width = 620, padding = { 18, 20 }, gap = 10, borderRadius = 0,
                backgroundColor = { 12, 10, 8, 185 },
                borderWidth = 1, borderColor = { 210, 168, 72, 110 },
                flexDirection = "column", alignItems = "flex-start", children = {
                    lbl("城东废品站", 32, C.text),
                    UI.Panel { padding = { 4, 10 }, borderRadius = 0,
                        backgroundColor = { 70, 52, 22, 255 }, borderWidth = 1,
                        borderColor = { 150, 104, 22, 255 },
                        children = { lbl(G.visitedYardToday and "今日已去过 · 免费逛"
                            or "独立 -1 体力 · 可砍价", 20, C.gold) } },
                    wrap(yardDesc, 21, C.dim, 580, 2),
                } },
            UI.Panel { width = 1, height = 1, flexGrow = 1 },
            yardBtn,
        } }

    kids[#kids + 1] = wrap(G.msg, 20, C.dim, CW, 2)
    kids[#kids + 1] = tabBar("source")
    return root(kids, MARKET_BG, nil, 155)
end

function screenUsedParts()
    if not G.usedOffers or G.usedOfferDay ~= G.day then
        G.usedOffers = rollUsedOffers(); G.usedOfferDay = G.day
    end
    local kids = { homeHeader(), pageHead("老陈二手档口", "通电保亮 · 熟客有折扣") }
    kids[#kids + 1] = row({
        UI.Panel { width = 170, height = 260,
            backgroundImage = "assets/image/npc_market_boss.png", backgroundFit = "contain" },
        UI.Panel { flexDirection = "column", alignItems = "flex-start", gap = 6, width = CW - 220, children = {
            lbl("老板老陈", 26, C.text),
            wrap("“全都是实打实通电验过的二手好件，熟客给折绝不含糊！”", 22, C.dim, CW - 230, 2),
            lbl("老板好感 " .. (G.marketFavor or 0) .. "/100 · 当前折扣 "
                .. math.floor((1 - marketDiscount()) * 100 + 0.5) .. "%", 20, C.gold),
            lbl("好感 30 / 60 / 90 各升一档折扣。", 20, C.dim),
            (G.marketFavor or 0) >= 50 and lbl("老板开始给你留好货了。", 20, C.mint) or nil,
        } },
    }, { width = CW, padding = 14, backgroundColor = C.card, boxShadow = SHADOW_CARD, borderRadius = 0,
        borderWidth = 1, borderColor = C.edge, gap = 16 })
    kids[#kids + 1] = btn("和老陈唠唠行情 +1 好感", function()
        if G.marketChatDay == G.day then
            G.msg = "今天已经聊过了，老板去招呼别的客人了。"; render(); return
        end
        G.marketChatDay = G.day
        G.marketFavor = math.min(100, (G.marketFavor or 0) + 1)
        playSfx("deal", 1.1, 0.5)
        G.msg = "跟老板聊了两句，好感 +1。"
        render()
    end, "secondary", 320, 72, 22)
    local rows = {}
    for i, p in ipairs(G.usedOffers or {}) do
        local pp = p
        local price = math.max(1, math.floor((p.used or 0) * marketDiscount()
            * (G.eventMarketFactor or 1.0)))
        local lg = pp.legend
        rows[#rows + 1] = row({
            icon(partIcon("pc", p.slot), 64),
            UI.Panel { flexDirection = "column", alignItems = "flex-start", gap = 3, width = CW - 500,
                children = { wrap((p.model or p.name) .. (lg and "  ★传奇" or ""), 24, lg and C.gold or C.text, CW - 500, 2),
                    lbl(partSlotName("pc", p.slot) .. " · 成色 " .. partQuality(p) .. " · 当面验过亮机",
                        20, C.dim),
                    (lg and pp.lore and pp.lore ~= "") and wrap("「" .. pp.lore .. "」", 20, C.gold, CW - 500, 2) or nil } },
            lbl(price .. " 币", 28, C.gold, 160),
            btn("买", function()
                if G.money < price then G.msg = "钱不够，这件要 " .. price .. " 币" .. "。"; render(); return end
                G.money = G.money - price
                G.led.parts = (G.led.parts or 0) + price
                pp.source = "used"
                pp.condition = "used"
                addPart(pp)
                table.remove(G.usedOffers, i)
                G.marketFavor = math.min(100, (G.marketFavor or 0) + 2)
                G.msg = "拿下" .. (pp.model or pp.name) .. "，老板好感 +2。"
                render()
            end, "primary", 110, 72, 22),
        }, { width = CW - 24, padding = 10, backgroundColor = C.card, boxShadow = SHADOW_CARD, borderRadius = 0, gap = 8 })
    end
    if #rows == 0 then
        kids[#kids + 1] = UI.Panel { width = 1, height = 1, flexGrow = 1 }
        kids[#kids + 1] = cardPanel({
            wrap("老板摊手：今天就这么多了，明天再来。", 22, C.text, CW - 32, 2),
        }, { bg = { 26, 24, 21, 255 }, padding = 18 })
    else
        local list = UI.ScrollView { width = CW, flexGrow = 1, flexBasis = 0, scrollY = true, showScrollbar = true }
        list:AddChild(UI.Panel { width = CW - 8, flexDirection = "column", alignItems = "flex-start",
            gap = 8, paddingRight = 8, children = rows })
        kids[#kids + 1] = list
    end
    kids[#kids + 1] = row({
        btn("回进货", function() G.screen = "source"; render() end, "secondary", CW, 80, 24),
    }, { width = CW })
    kids[#kids + 1] = wrap(G.msg, 22, C.dim, CW, 2)
    kids[#kids + 1] = tabBar("source")
    return root(kids, MARKET_BG, nil, 155)
end

YARD_SPOTS = {
    { key = "bag", name = "鼓囊囊的蛇皮袋", hint = "里头硬邦邦的，踢一脚试试？", btn = "翻一翻" },
    { key = "basket", name = "蓝色大塑料筐", hint = "压着一堆旧线头和板子，没准有漏。", btn = "翻翻筐底" },
    { key = "trike", name = "三轮车铁斗", hint = "刚拉回来的一车货，老板还没分拣。", btn = "扒拉看看" },
}

function yardInitSpots()
    if G.yardSpots and #G.yardSpots == 3 then return end
    G.yardVisitMachine = false
    G.yardSpots = {}
    for _, s in ipairs(YARD_SPOTS) do
        G.yardSpots[#G.yardSpots + 1] = { key = s.key, name = s.name,
            hint = s.hint, btn = s.btn,
            searched = false, found = nil, bought = false, haggled = false, price = 0 }
    end
end

local YARD_RARE_PART_PRICE = { { 60, 130 }, { 120, 240 }, { 240, 420 }, { 400, 700 } }
local YARD_RARE_MACHINE_PRICE = { { 120, 220 }, { 220, 380 }, { 450, 720 }, { 750, 1200 } }
local YARD_MACHINE_SCALE = { 1, 1.5, 2.2, 3.2 }
local YARD_SELL_ANCHOR = { 480, 1350, 3200, 6200 }

local function yardRange(r)
    return r[1] + rnd(r[2] - r[1] + 1) - 1
end

local function yardHw(slot, tier, maxEra)
    local list = (HARDWARE.pc and HARDWARE.pc[slot]) or {}
    local exact, fallback = {}, {}
    for _, hw in ipairs(list) do
        if hw.channel ~= "yang" and eraIndex(hw.era) <= (maxEra or 4) then
            if (hw.tier or 1) == tier then exact[#exact + 1] = hw end
            if (hw.tier or 1) <= tier then fallback[#fallback + 1] = hw end
        end
    end
    if #exact > 0 then return exact[rnd(#exact)] end
    if #fallback > 0 then return fallback[rnd(#fallback)] end
    return list[1]
end

local function yardYangHw(slot, maxTier)
    local pool = {}
    for _, hw in ipairs((HARDWARE.pc and HARDWARE.pc[slot]) or {}) do
        if hw.channel == "yang" and (hw.tier or 1) <= (maxTier or 4) then pool[#pool + 1] = hw end
    end
    if #pool == 0 then return nil end
    return pool[rnd(#pool)]
end

-- 普通积灰散件：只翻淘汰年代（Lv1 只有 T0），按二手价 32%~48% 喊价
function yardMakePart(spot, first)
    local lv = shopLevel()
    local slot = ASSEMBLY_SLOTS.pc[rnd(#ASSEMBLY_SLOTS.pc)]
    local p = randomHwPart("pc", slot, { source = "scrap", undetected = true,
        faultChance = 0.35, eraMax = math.max(0, lv - 1), noYang = true })
    if not p then return nil end
    local u = p.used or math.floor((p.price or 50) * 0.52)
    spot.price = math.max(22, math.floor(u * (0.32 + rnd() * 0.16)))
    return p
end

-- 跨代稀有散件 + 洋垃圾惊喜：优先显卡/CPU/固态/主板
local function yardMakeRarePart(spot)
    local lv = shopLevel()
    local slots = { "gpu", "gpu", "cpu", "cpu", "hdd", "mb", "ram" }
    local slot = slots[rnd(#slots)]
    local maxTier = math.min(4, eraTierMax(lv) + ((rnd() < 0.28) and 2 or 1))
    local hw
    if rnd() < 0.28 then
        hw = yardYangHw(slot, maxTier)
    end
    if not hw then
        hw = yardHw(slot, maxTier, math.min(4, lv + 1))
    end
    if not hw then return nil end
    local p = { kind = "pc", slot = slot, name = hw.name, model = hw.name,
        platform = hw.platform, mem = hw.mem, year = hw.year, tier = hw.tier,
        price = hw.price, used = hw.used or math.floor((hw.price or 0) * 0.55),
        quality = 78 + rnd(18), source = (hw.channel == "yang") and "yang" or "scrap",
        era = hw.era, channel = hw.channel, tdp = hw.tdp, watt = hw.watt,
        noIgpu = hw.noIgpu and true or false,
        noDisplayOut = hw.noDisplayOut and true or false,
        legend = hw.legend and true or false, lore = hw.lore,
        undetected = true, dirty = true, rarePart = true }
    if rnd() < 0.15 then
        local def = pcPartDef("pc", slot)
        local faults = (def and def.faults) or {}
        if #faults > 0 then p.fault = faults[rnd(#faults)]; p.hidden = true end
    end
    spot.price = yardRange(YARD_RARE_PART_PRICE[lv] or YARD_RARE_PART_PRICE[1])
    return p
end

-- 抵债退役高配整机：内部件比当前店铺高一档，整体高成色
local function yardMakeRareMachine(spot)
    local lv = shopLevel()
    local it = newItem(KIND_BY_KEY.pc, PLACE_BY_KEY.yard)
    it.state = "junk"; it.dirty = true; it.tested = false
    it.opened = false; it.cleaned = false; it.bench = nil; it.svcOpened = false
    it.rareTreasure = true
    local tier = math.min(4, eraTierMax(lv) + 1)
    it.sell = (YARD_SELL_ANCHOR[tier] or 9000) + rnd(300)
    spot.price = yardRange(YARD_RARE_MACHINE_PRICE[lv] or YARD_RARE_MACHINE_PRICE[1])
    it.price = spot.price; it.ask = spot.price; it.floor = spot.price
    it.junk = math.floor(spot.price * 0.7)
    it.bench = newBench(it, "dead")
    if it.bench then
        for _, p in ipairs(it.bench.parts) do p.quality = 82 + rnd(10) end
    end
    G.msg = "三轮车斗里压着一台抵债退役的高配整机，老板只当废铁喊价 "
        .. spot.price .. " 币！"
    return it
end

-- 普通废铁整机：喊价随店铺档位缩放，内部件跟随店铺档位
local function yardMakeMachine(spot)
    local lv = shopLevel()
    local scale = YARD_MACHINE_SCALE[lv] or 1
    local it = newItem(KIND_BY_KEY.pc, PLACE_BY_KEY.yard)
    it.state = "junk"; it.dirty = true; it.tested = false
    it.opened = false; it.cleaned = false; it.bench = nil; it.svcOpened = false
    it.sell = (YARD_SELL_ANCHOR[lv] or 800) + rnd(200)
    spot.price = math.floor((85 + rnd(85)) * scale)
    it.price = spot.price; it.ask = spot.price; it.floor = spot.price
    it.junk = math.floor(spot.price * 0.7)
    return it
end

-- 全存档首次进废品站的引导惊喜：80 币一口价，修好固定估 480
local function yardMakeSurpriseMachine(spot)
    local it = newItem(KIND_BY_KEY.pc, PLACE_BY_KEY.yard)
    it.state = "junk"; it.dirty = true; it.tested = false
    it.opened = false; it.cleaned = false; it.bench = nil; it.svcOpened = false
    it.yardSurprise = true; it.noHaggle = true
    it.sell = 480
    spot.price = 80
    it.price = 80; it.ask = 80; it.floor = 80; it.junk = 40
    return it
end

-- 真踩坑：明确坏死/不可修的冷门废铁件，当废铁回血约 20~45 币
local function yardMakeDeadPart(spot)
    local slot = ASSEMBLY_SLOTS.pc[rnd(#ASSEMBLY_SLOTS.pc)]
    local hw = yardHw(slot, 1, math.max(0, shopLevel() - 1))
    spot.price = 30 + rnd(36)
    return { kind = "pc", slot = slot, name = hw.name, model = hw.name,
        platform = hw.platform, mem = hw.mem, year = hw.year, tier = hw.tier,
        price = 120 + rnd(61), used = 30 + rnd(36),
        era = hw.era, channel = hw.channel, tdp = hw.tdp, watt = hw.watt,
        noIgpu = hw.noIgpu and true or false,
        noDisplayOut = hw.noDisplayOut and true or false,
        legend = hw.legend and true or false, lore = hw.lore,
        quality = 10 + rnd(21), source = "scrap", undetected = true, dirty = true,
        fault = "bulge", hidden = true }
end

function screenScrapParts()
    yardInitSpots()
    local kids = { homeHeader() }
    local tutBarYard = tutorialBar()
    if tutBarYard then kids[#kids + 1] = tutBarYard end
    local remaining = 0
    for _, spot in ipairs(G.yardSpots) do
        if not spot.searched then remaining = remaining + 1 end
    end
    -- 极简标题栏：一行搞定，把上半截铁皮棚和天空让出来
    kids[#kids + 1] = UI.Panel { width = CW, padding = { 8, 14, 8, 14 },
        backgroundColor = C.card, boxShadow = SHADOW_CARD, borderRadius = 0, borderWidth = 1,
        borderColor = C.edge, children = {
            row({
                lbl("城东废品站", 26, C.gold),
                lbl("还能翻 " .. remaining .. " 处", 20, C.dim),
            }, { width = CW - 28, justify = "space-between" }),
        } }
    -- 上半截铁皮棚和天空留空，卡片整体压到画面中下部
    kids[#kids + 1] = UI.Panel { width = 1, height = 110 }

    -- 3 张并排图文卡：未翻绿框，点卡选中并在下方紧贴显示结果
    local sel = G.yardSel or 1
    if sel < 1 or sel > #G.yardSpots then sel = 1; G.yardSel = 1 end
    local cardW = math.floor((CW - 16) / 3)
    local cardImgs = {
        "assets/image/pile_bag.png",
        "assets/image/pile_basket.png",
        "assets/image/pile_trike.png",
    }
    local spotCards = {}
    for i, sp in ipairs(G.yardSpots) do
        local selected = (i == sel)
        local st, stCol
        if not sp.searched then
            st, stCol = "未翻", C.green
        elseif sp.found then
            st, stCol = "有货", C.gold
        elseif sp.bought then
            st, stCol = "已拿走", C.dim
        else
            st, stCol = "空手", C.dim
        end
        spotCards[#spotCards + 1] = UI.Panel {
            width = cardW, height = 176, padding = 8, gap = 6,
            backgroundColor = selected and C.card2 or C.card,
            borderRadius = 0,
            borderWidth = selected and 3 or (not sp.searched and 2 or 1),
            borderColor = selected and C.gold or (not sp.searched and C.green or C.edge),
            alignItems = "center", justifyContent = "center",
            onClick = function() G.yardSel = i; render() end,
            children = {
                icon(cardImgs[i] or "assets/image/pile_bag.png", 80),
                lbl(sp.name, 21, selected and C.gold or C.text, cardW - 16),
                lbl(st, 20, stCol, cardW - 16),
            } }
    end
    kids[#kids + 1] = row(spotCards, { width = CW, gap = 8 })

    local spot = G.yardSpots[sel]
    local rumorHere = G.rumor and (G.rumorFor or G.day) == G.day
        and G.rumor.pileKey == spot.key
    local findBoost = rumorHere and (G.rumor.find or 0) or 0
    local treasureBoost = rumorHere and (G.rumor.treasure or 0) or 0
    local searchBtn, buyBtn
    local ch = { wrap((spot.hint or "") .. (rumorHere and "  听说今天这堆里有点东西。" or ""),
        20, C.dim, CW - 32, 2) }
    if not spot.searched then
        searchBtn = btn(spot.btn or "翻一翻", function()
            spot.searched = true
            local firstVisit = not G.yardFirstDone
            local unsearched = 0
            for _, sp in ipairs(G.yardSpots) do
                if not sp.searched then unsearched = unsearched + 1 end
            end
            local isLast = (unsearched == 0)
            if firstVisit and isLast then
                -- 首访兜底：3 处翻到最后一处必出 80 币惊喜整机
                local it = yardMakeSurpriseMachine(spot)
                spot.found = { kind = "machine", item = it }
                G.yardFirstDone = true
                G.yardVisitMachine = true
                G.msg = "最后一堆里拖出一台惊喜废铁整机，一口价 80 币，修好约卖 480 币！"
            elseif firstVisit or G.yardVisitMachine then
                -- 首访前两处 / 已出整机后的剩余点位：只出普通散件或空堆
                if rnd() < 0.58 then
                    local part = yardMakePart(spot, false)
                    if part then
                        spot.found = { kind = "part", part = part }
                        G.msg = "翻出一件积灰旧件，老板喊价 " .. spot.price .. " 币。"
                    else
                        spot.found = nil
                        G.msg = "翻了半天，只有剪断的电源线和碎泡沫。"
                    end
                else
                    spot.found = nil
                    G.msg = "翻了半天，只有剪断的电源线和碎泡沫，啥值钱的都没有。"
                end
            else
                local r = rnd()
                local cAir = 0.30
                local cDead = cAir + 0.15
                local cDust = cDead + 0.43
                local cRare = cDust + 0.07 + treasureBoost
                local cMachine = cRare + 0.05 + findBoost
                if r < cAir then
                    spot.found = nil
                    G.msg = "翻了半天，只有剪断的电源线和碎泡沫，啥值钱的都没有。"
                elseif r < cDead then
                    local part = yardMakeDeadPart(spot)
                    spot.found = { kind = "part", part = part }
                    G.msg = "翻出个锈死的废件，老板喊价 " .. spot.price
                        .. " 币，当废铁卖都不一定回本。"
                elseif r < cDust then
                    local part = yardMakePart(spot, false)
                    if part then
                        spot.found = { kind = "part", part = part }
                        G.msg = "翻出一件积灰旧件，老板喊价 " .. spot.price .. " 币。"
                    else
                        spot.found = nil
                        G.msg = "翻了半天，只有剪断的电源线和碎泡沫。"
                    end
                elseif r < cRare then
                    local part = yardMakeRarePart(spot)
                    if part then
                        spot.found = { kind = "part", part = part }
                        G.msg = "袋子底翻出一块带厚散热片的高阶好货，老板不识货才喊价 "
                            .. spot.price .. " 币！"
                    else
                        spot.found = nil
                        G.msg = "翻了半天，只有剪断的电源线和碎泡沫。"
                    end
                elseif r < cMachine then
                    if rnd() < 0.8 then
                        local it = yardMakeMachine(spot)
                        spot.found = { kind = "machine", item = it }
                        G.msg = (rumorHere and "小道消息真准，真翻出一台废铁整机，老板喊价 "
                            or "翻出一台废铁整机，老板喊价 ") .. spot.price .. " 币。"
                    else
                        local it = yardMakeRareMachine(spot)
                        spot.found = { kind = "machine", item = it }
                    end
                else
                    spot.found = nil
                    G.msg = "翻了半天，只有剪断的电源线和碎泡沫，啥值钱的都没有。"
                end
            end
            if spot.found then
                playSfx("dig", 1.0, 0.65)
            else
                playSfx("empty", 1.0, 0.60)
            end
            render()
        end, "primary", 260, 72, 22)
        ch[#ch + 1] = searchBtn
    elseif spot.found then
        local f = spot.found
        local rareMachine = (f.kind == "machine") and f.item and f.item.rareTreasure
        local rarePart = (f.kind == "part") and f.part and f.part.rarePart
        local isSurprise = (f.kind == "machine") and f.item and f.item.yardSurprise
        local title = isSurprise and "惊喜废铁整机（未检测）"
            or (rareMachine and "抵债退役高配整机（未检测）"
                or (rarePart and "高阶好货（未检测）" or (f.kind == "machine"
                    and "废铁整机（未检测）" or "积灰旧件（未检测）")))
        local sub = isSurprise and "老板急着清场：80 币一口价，修好约卖 480 币。"
            or (rareMachine and "老板当废铁论堆卖，拆开可能值大钱。"
                or (rarePart and "带厚散热片，老板不识货。"
                    or (f.kind == "machine" and "能不能点亮不知道，先当废铁买。"
                        or (partSlotName("pc", f.part.slot) .. " · 型号未知 · 积灰"))))
        local isRare = rareMachine or isSurprise or rarePart
        if isRare then
            -- 稀有出货：独立金色横幅，把「捡到宝」这件事顶到眼前
            ch[#ch + 1] = UI.Panel { width = CW - 32, padding = { 8, 12 },
                backgroundColor = { 70, 52, 22, 255 }, borderWidth = 2, borderColor = C.gold,
                borderRadius = 0, alignItems = "center", children = {
                    lbl(rareMachine and "★ 抵债退役的高配整机，老板只当废铁卖"
                        or (isSurprise and "★ 老板急着清场，便宜出"
                            or "★ 高阶好货，老板不识货"), 22, C.gold),
                } }
        end
        ch[#ch + 1] = row({
            icon(f.kind == "machine" and itemIcon(f.item) or partIcon("pc", f.part.slot), 68),
            UI.Panel { flexDirection = "column", alignItems = "flex-start", gap = 3,
                width = CW - 150, children = {
                    lbl((isRare and "★ " or "") .. title, isRare and 28 or 24, isRare and C.gold or C.text),
                    wrap(sub, 20, C.dim, CW - 150, 2),
                } },
        }, { gap = 10, width = CW - 32 })
        local noHaggle = (f.kind == "machine") and f.item
            and (f.item.noHaggle or f.item.tutorialMachine)
        ch[#ch + 1] = UI.Panel { width = CW - 32, padding = { 6, 10, 6, 10 },
            backgroundColor = isRare and { 70, 52, 22, 255 } or C.cardD, borderRadius = 0, children = {
                lbl("老板喊价 " .. spot.price .. " 币"
                    .. (noHaggle and "（一口价）" or (spot.haggled and "（已砍）" or "")),
                    isRare and 24 or 20, C.gold),
            } }
        local btns = {}
        buyBtn = btn("直接买", function()
            if G.money < spot.price then G.msg = "钱不够，先回去卖点货。"; render(); return end
            G.money = G.money - spot.price
            G.led.parts = (G.led.parts or 0) + spot.price
            if f.kind == "part" then addPart(f.part) else G.own[#G.own + 1] = f.item end
            spot.found = nil
            spot.bought = true
            if f.kind == "machine" and f.item and f.item.yardSurprise then
                G.svcItem = f.item
                G.msg = "80 币拿下惊喜整机，去工作台修好，能卖 480 币。"
            elseif f.kind == "machine" and f.item and f.item.tutorialMachine
                and G.day == 1 and not G.tutorialDone and (G.tutStep or 0) <= 4 then
                G.svcItem = f.item
                G.tutStep = 4
                G.msg = "主机拉回店里了，去工作台拆侧板、清灰、修好。"
            else
                G.msg = "拿下" .. (f.kind == "machine" and "一台废铁整机" or "一件积灰旧件")
                    .. "，回工作台【散件清修】或整机检修处理。"
            end
            render()
        end, "primary", 220, 72, 22)
        btns[#btns + 1] = buyBtn
        if not spot.haggled and not noHaggle then
            btns[#btns + 1] = btn("砍一刀", function()
                if rnd() < 0.2 then
                    playSfx("refuse", 1.0, 0.65)
                    G.msg = "老板把筐一捂：“再砍我称斤卖铁都不止这价！”"
                else
                    spot.haggled = true
                    spot.price = math.max(1, math.floor(spot.price * (0.6 + rnd() * 0.2)))
                    playSfx("haggle_cut", 1.0, 0.70)
                    G.msg = "老板肉疼地挥手：“行行行算你眼毒！拿走别站门口挡着！”"
                end
                render()
            end, "primary", 200, 72, 22)
        end
        if not (f.item and (f.item.noHaggle or f.item.tutorialMachine or f.item.yardSurprise)) then
            btns[#btns + 1] = btn("换处翻", function()
                spot.found = nil; spot.skipped = true
                G.msg = "放回去，换一处翻。"; render()
            end, "secondary", 200, 72, 22)
        end
        ch[#ch + 1] = row(btns, { width = CW - 32, gap = 10 })
    else
        ch[#ch + 1] = wrap(spot.bought and "这处的好东西已经拿走了。" or "这处翻过了，空的。",
            22, C.dim, CW - 32, 1)
    end
    kids[#kids + 1] = cardPanel(ch, { padding = 10, gap = 6 })

    -- 当前点翻完且还有没翻的：直接给一个跳转按钮
    local remainOther = 0
    for i, sp in ipairs(G.yardSpots) do
        if i ~= sel and not sp.searched then remainOther = remainOther + 1 end
    end
    if spot.searched and remainOther > 0 then
        kids[#kids + 1] = btn("去翻下一处（还剩 " .. remainOther .. " 处）", function()
            for i = sel + 1, #G.yardSpots do
                if not G.yardSpots[i].searched then
                    G.yardSel = i; render(); return
                end
            end
            for i = 1, sel - 1 do
                if not G.yardSpots[i].searched then
                    G.yardSel = i; render(); return
                end
            end
        end, "secondary", CW, 72, 22)
    end

    kids[#kids + 1] = row({
        btn("回进货", function()
            -- 当天翻找结果必须保留，只有过夜或重开才清空
            G.yardSel = 1; G.screen = "source"; render()
        end, "secondary", CW, 80, 24),
    }, { width = CW })
    kids[#kids + 1] = UI.Panel { width = 1, height = 1, flexGrow = 1 }
    kids[#kids + 1] = wrap(G.msg, 20, C.dim, CW - 120, 2)
    kids[#kids + 1] = tabBar("source")
    return root(kids, YARD_BG, nil, 155)
end

-- ===== 工作台：整机检修 / 散件清修 / 自由装机 =====
function wbAllMachines()
    local out, fixed = {}, {}
    for _, it in ipairs(G.own or {}) do
        if it.kind and it.kind.key == "pc" then
            if it.state == "junk" or it.state == "needfix" or it.state == "open" then
                out[#out + 1] = it
            elseif it.state == "fixed" then
                fixed[#fixed + 1] = it
            end
        end
    end
    for _, it in ipairs(fixed) do out[#out + 1] = it end
    return out
end

function wbPickMachine()
    local list = wbAllMachines()
    if #list == 0 then return nil end
    for _, it in ipairs(list) do if it == G.svcItem then return it end end
    G.svcItem = list[1]
    return list[1]
end

function wbPill(label, active, fn, h, fs)
    return UI.Panel { height = h or 66, padding = { 0, 22, 0, 22 }, borderRadius = 0,
        backgroundColor = active and { 70, 52, 22, 255 } or C.cardD,
        borderWidth = 2, borderColor = active and C.gold or C.edge,
        alignItems = "center", justifyContent = "center",
        onClick = function() fn() end,
        children = { lbl(label, fs or 23, active and C.amber or C.dim) } }
end

-- 工作台三个页签：整机检修 / 散件清修 / 自由装机，统一同一套背景与高亮
function wbTabs(active)
    return row({
        wbPill("整机检修", active == "machine", function()
            G.msg = ""
            G.screen = "workbench"; render()
        end),
        wbPill("散件清修", active == "parts", function()
            G.msg = ""
            G.screen = "part_bench"; render()
        end),
        wbPill("自由装机", active == "assemble", function()
            G.msg = ""
            G.assembly = { kind = "pc", selected = {}, result = nil }
            G.screen = "assemble"; render()
        end),
    }, { width = CW, gap = 10 })
end

-- 工作台空态统一底板：不透明暖炭卡，提示与按钮一起垫高，不裸漂在花背景上
local function benchEmptyCard(title, desc, actions)
    return UI.Panel { width = CW, padding = 20, gap = 12,
        backgroundColor = { 26, 24, 21, 255 },
        backgroundImage = "assets/image/ui_card_charcoal.png", backgroundFit = "fill",
        borderRadius = 0, borderWidth = 1, borderColor = C.edge,
        flexDirection = "column", alignItems = "flex-start", children = {
            lbl(title, 26, C.text),
            wrap(desc, 20, C.dim, CW - 40, 3),
            row(actions, { width = CW - 40, gap = 12 }),
        } }
end

-- 工作台 · 散件清修：只处理积灰件和坏件，不再和仓库库存混在一起
function screenPartBench()
    local kids = { homeHeader() }
    kids[#kids + 1] = wbTabs("parts")
    local list = {}
    for _, p in ipairs(G.partsInv or {}) do
        if p.kind == "pc" and (p.undetected == true or p.fault) then
            list[#list + 1] = p
        end
    end
    table.sort(list, function(a, b)
        local au = a.undetected and 0 or 1
        local bu = b.undetected and 0 or 1
        if au ~= bu then return au < bu end
        if (a.tier or 1) ~= (b.tier or 1) then return (a.tier or 1) > (b.tier or 1) end
        return partQuality(a) > partQuality(b)
    end)

    if #list == 0 then
        -- 空态：下半屏统一暖炭操作卡，提示与按钮不再裸漂在花桌垫上
        kids[#kids + 1] = UI.Panel { width = 1, height = 1, flexGrow = 1 }
        kids[#kids + 1] = benchEmptyCard("没有待清修的散件",
            "积灰件和坏件清完、修好后会自动离开这里；想直接装新机可以走自由装机。", {
                btn("去自由装机", function()
                    G.msg = ""
                    G.assembly = { kind = "pc", selected = {}, result = nil }
                    G.screen = "assemble"; render()
                end, "primary", 260, 72, 22),
                btn("去散件柜看看", function()
                    G.msg = ""
                    G.stockTab = "parts"; G.screen = "stock"; render()
                end, "secondary", 230, 72, 22),
            })
    else
        kids[#kids + 1] = pageHead("散件清修", "沾灰、带故障的散件都在这儿处理，修好再装机或卖。")
        local rows = {}
        for _, p in ipairs(list) do
            local pp = p
            local status, statusCol, note, actionBtn
            if pp.undetected then
                status, statusCol = "待清理 · 未检测", C.gold
                note = "擦开才知道是好是坏。"
                actionBtn = btn("清理检测", function()
                    pp.undetected = false
                    pp.dirty = false
                    pp.hidden = false
                    pp.cleanedFromScrap = true
                    pp.condition = "used"
                    local cleanBonus = (G.tools and G.tools.air and 3 or 0)
                        + (G.tools and G.tools.turbine and 5 or 0)
                        + (G.tools and G.tools.ultrasonic and 10 or 0)
                    pp.quality = math.min(100, (pp.quality or 60) + cleanBonus)
                    addSkillXp(1)
                    playSfx("repair_ok", 1.05, 0.55)
                    if pp.fault then
                        local fname = (FAULTS[pp.fault] and FAULTS[pp.fault].name) or "故障"
                        G.msg = "清干净了：" .. (pp.model or pp.name) .. "，但" .. fname .. "，得接着修。"
                    else
                        G.msg = "清干净了：" .. (pp.model or pp.name) .. "，成色 " .. partQuality(pp) .. "。"
                    end
                    render()
                end, "primary", 240, 72, 22)
            elseif pp.repairFailed or not (FAULTS[pp.fault] and FAULTS[pp.fault].fixable) then
                local fname = (FAULTS[pp.fault] and FAULTS[pp.fault].name) or "故障"
                status = fname .. (pp.repairFailed and " · 修不动" or " · 不可修")
                statusCol = C.red
                note = pp.repairFailed and "已经试修过一次救不回来了，当废铁清掉回回血。"
                    or "这毛病修不了，当废铁清掉回回血。"
                local scrap = math.max(1, math.floor((pp.price or pp.used or 0) * 0.25))
                actionBtn = btn("当废铁处理 " .. scrap .. " 币", function()
                    G.money = G.money + scrap
                    G.led.income = G.led.income + scrap
                    removePartByRef(pp)
                    G.msg = "当废铁处理了" .. (pp.model or pp.name) .. "，" .. scrap .. " 币。"
                    render()
                end, "secondary", 240, 72, 22)
            else
                local fname = (FAULTS[pp.fault] and FAULTS[pp.fault].name) or "故障"
                status, statusCol = fname .. " · 可修", C.gold
                note = (FAULT_NOTE[pp.fault] or "还能救一救") .. "。"
                actionBtn = btn("修理 " .. math.floor(repairChance(pp) * 100 + 0.5) .. "%", function()
                    if rnd() < repairChance(pp) then
                        pp.fault = nil
                        pp.hidden = false
                        pp.quality = math.min(100, (pp.quality or 60) + 10)
                        addSkillXp(2)
                        playSfx("repair_ok", 1.08, 0.55)
                        G.msg = (pp.model or pp.name) .. "修好了。"
                    else
                        pp.repairFailed = true
                        addSkillXp(1)
                        playSfx("repair_fail", 0.9, 0.55)
                        G.msg = (pp.model or pp.name) .. "修不动 · 当废铁，别再白费手劲了。"
                    end
                    render()
                end, "primary", 240, 72, 22)
            end
            local wat = (pp.slot == "psu") and psuWatt(pp) or partPower(pp)
            local lg = pp.legend
            rows[#rows + 1] = UI.Panel { width = CW - 24, padding = 12, gap = 8,
                backgroundColor = C.card, boxShadow = SHADOW_CARD, borderRadius = 0, borderWidth = 1, borderColor = C.edge,
                flexDirection = "column", alignItems = "flex-start", children = {
                    row({
                        UI.Panel { width = 6, height = 60, borderRadius = 3,
                            backgroundColor = statusCol },
                        icon(partIcon("pc", pp.slot), 60),
                        UI.Panel { width = CW - 420, flexDirection = "column",
                            alignItems = "flex-start", gap = 2, children = {
                                lbl(partSlotName("pc", pp.slot), 20, C.amber),
                                wrap((pp.model or pp.name or "型号未知") .. (lg and "  ★传奇" or ""),
                                    24, lg and C.gold or C.text, CW - 420, 1),
                                lbl(status .. " · " .. wat .. "W", 20, statusCol),
                                wrap(note, 20, C.dim, CW - 420, 1),
                                (lg and pp.lore and pp.lore ~= "") and wrap("「" .. pp.lore .. "」", 20, C.gold, CW - 420, 2) or nil,
                            } },
                        actionBtn,
                    }, { width = CW - 48, gap = 10, justify = "space-between" }),
                } }
        end
        local scroll = UI.ScrollView { width = CW, flexGrow = 1, flexBasis = 0, scrollY = true, showScrollbar = true }
        scroll:AddChild(UI.Panel { width = CW - 8, flexDirection = "column", alignItems = "flex-start",
            gap = 8, paddingRight = 8, children = rows })
        kids[#kids + 1] = scroll
    end
    kids[#kids + 1] = wrap(G.msg, 20, C.dim, CW, 2)
    kids[#kids + 1] = tabBar("workbench")
    return root(kids, BENCH_BG, nil, 155)
end

-- 经典两段拆盖动画：先逐颗拧飞十字螺丝（旋转 540°），再撬起上滑掀开盖板露出内部
function wbSideOpen(it, cover, screws, caseEl)
    if BA.busy or it.svcOpened then return end
    BA.busy = true
    if screws then
        for i, s in ipairs(screws) do
            after((i - 1) * 0.10, function()
                playSfx("screw", 0.96 + i * 0.04, 0.50)
                btween(s, {
                    [0] = { rotate = 0, scale = 1, opacity = 1 },
                    [1] = { rotate = 540, scale = 0.08, opacity = 0 },
                }, 0.24, "easeIn", { rotate = 540, scale = 0.08, opacity = 0 })
            end)
        end
    else
        for i = 1, 4 do
            after((i - 1) * 0.10, function() playSfx("screw", 0.96 + i * 0.04, 0.50) end)
        end
    end
    local done = function()
        BA.busy = false
        it.svcOpened = true
        G.msg = "四颗螺丝拧下来，侧板掀开了，6 个槽位一目了然。"
        render()
    end
    if cover then
        after(0.46, function()
            playSfx("pry", 0.98, 0.55)
            if caseEl then
                btween(caseEl, { [0] = { opacity = 0 }, [0.25] = { opacity = 0 }, [1] = { opacity = 1 } },
                    0.46, "easeOut", { opacity = 1 })
            end
            btween(cover, {
                [0] = { translateY = 0, rotate = 0, opacity = 1 },
                [0.22] = { translateY = -28, rotate = -2, opacity = 1 },
                [1] = { translateY = -480, rotate = -8, opacity = 0 },
            }, 0.48, "easeOut", { translateY = -480, rotate = -8, opacity = 0 })
            after(0.50, done)
        end)
    else
        if caseEl then
            btween(caseEl, { [0] = { opacity = 0 }, [1] = { opacity = 1 } }, 0.20, "easeOut")
        end
        after(0.45, done)
    end
end

-- 工作台通电成功率：按钮文案和实际判定共用同一套公式
function wbLightChance(it)
    local tutor = it.tutorialMachine and G.day == 1 and not G.tutorialDone
    if tutor then return 1 end
    local _, q2 = svcValue(it)
    local chance = 0.60 + (G.skill or 0) * 0.02
        + ((G.tools and G.tools.meter) and 0.03 or 0)
        + ((G.tools and G.tools.diagcard) and 0.05 or 0)
        + ((G.tools and G.tools.infrared) and 0.08 or 0)
        + (q2 - 50) * 0.003
    return math.max(0.15, math.min(0.95, chance))
end

-- 工作台统一估值：预览价和点亮后售价共用同一套配件折算
local function benchBuildParts(it)
    local parts = {}
    for _, p in ipairs((it and it.bench and it.bench.parts) or {}) do
        local pq = p.quality or ((p.repaired or p.replaced) and 55 or 78)
        parts[#parts + 1] = {
            slot = p.key, name = p.model or p.name, tier = p.tier, quality = pq,
            price = p.price, used = p.used, platform = p.platform, mem = p.mem,
            year = p.year, condition = p.condition, source = p.source,
            era = p.era, channel = p.channel, tdp = p.tdp, watt = p.watt,
            noIgpu = p.noIgpu and true or false,
            noDisplayOut = p.noDisplayOut and true or false,
            legend = p.legend and true or false, lore = p.lore,
            repaired = p.repaired and true or false,
        }
    end
    return parts
end

function machineBenchEstimate(it)
    if not it then return 200 end
    if it.tutorialMachine then return 780 end
    if it.yardSurprise then return 480 end
    if not it.bench then return 200 end
    local sell = buildValuation(benchBuildParts(it), true).honest
    if G.day == 1 and not G.tutorialDone then sell = math.min(sell, 590) end
    return math.max(120, sell)
end

-- 整机通电点亮
function wbLight(it)
    local b2, d2 = svcCount(it)
    if svcRealBroken(it) > 0 then
        G.msg = (d2 > 0) and "灰里还埋着坏件，先清理再修好。" or ("还有 " .. b2 .. " 处坏件，先修好再通电。")
        render(); return
    end
    if d2 > 0 then G.msg = "还有 " .. d2 .. " 处积灰没擦，先清理干净再通电。"; render(); return end
    local cpuP = svcBenchPart(it, "cpu")
    local mbP = svcBenchPart(it, "mb")
    local ramP = svcBenchPart(it, "ram")
    local gpuP = svcBenchPart(it, "gpu")
    local psuP = svcBenchPart(it, "psu")
    if cpuP and mbP and cpuP.platform and mbP.platform and cpuP.platform ~= mbP.platform then
        G.msg = "CPU（" .. cpuP.platform .. "）和主板（" .. mbP.platform .. "）平台对不上，先换件再通电。"
        render(); return
    end
    if mbP and ramP and mbP.mem and ramP.mem and mbP.mem ~= ramP.mem then
        G.msg = "主板要 " .. mbP.mem .. " 内存，现在插着 " .. ramP.mem .. "，先换件再通电。"
        render(); return
    end
    if cpuP and gpuP and cpuP.noIgpu and gpuP.noDisplayOut then
        G.msg = "这颗 U 没核显，配的又是没视频输出的矿卡，屏幕不会亮；换有核显的 U 或正常显卡。"
        render(); return
    end
    local reqPower = 0
    for _, p in ipairs(it.bench.parts) do
        if p.key ~= "psu" then
            reqPower = reqPower + partPower({ slot = p.key, tier = p.tier or 1,
                quality = p.quality or 75, tdp = p.tdp })
        end
    end
    if psuP and psuWatt(psuP) < math.floor(reqPower * 1.2) then
        G.msg = "电源额定 " .. psuWatt(psuP) .. "W 拖不动（需至少 " .. math.floor(reqPower * 1.2) .. "W），先换大电源。"
        render(); return
    end
    local tutor = it.tutorialMachine and G.day == 1 and not G.tutorialDone
    local chance = wbLightChance(it)
    playSfx("power", 1.0, 0.85)
    if rnd() < chance then
        local buildParts = benchBuildParts(it)
        local power, score, usedN = 0, 0, 0
        for _, p in ipairs(buildParts) do
            local fp = { slot = p.slot, tier = p.tier or 1, quality = p.quality, tdp = p.tdp }
            score = score + partScore(fp)
            if p.slot ~= "psu" then power = power + partPower(fp) end
            if p.source ~= "market" or p.repaired then usedN = usedN + 1 end
        end
        it.state = "fixed"; it.tested = true; it.cleaned = true; it.dirty = false
        it.build = { kind = "pc", parts = buildParts }
        it.power = power; it.score = score; it.usedPartCount = usedN
        local val = buildValuation(buildParts, true)
        it.newRefSell = val.newRef
        it.avgQuality = val.avgQuality
        it.repairedCount = val.repairedCount
        it.sell = machineBenchEstimate(it)
        if tutor then G.tutStep = 5 end
        if it.assembled then
            it.model = { name = "组装机 · " .. ((cpuP and (cpuP.model or cpuP.name)) or "?")
                .. " + " .. ((gpuP and (gpuP.model or gpuP.name)) or "?") }
        else
            it.model = { name = "翻新整机 · " .. ((cpuP and (cpuP.model or cpuP.name)) or "PC") }
        end
        G.svcItem = nil
        G.msg = "滴——！一次点亮！风扇转得比我心跳还稳！"
            .. (tutor and "回前台卖给学生小李，780 币。"
                or (it.model.name .. " 约卖 " .. it.sell .. " 币，回前台交付或摆上展架都行。"))
        FX.power = true
        playSfx("repair_ok", 1.0, 0.7)
    else
        local victim
        for _, p in ipairs(it.bench.parts) do
            if not p.fault and not victim then victim = p end
        end
        if victim then
            local def = pcPartDef("pc", victim.key)
            local fl = (def and def.faults) or { "burnt" }
            victim.fault = fl[rnd(#fl)]
            victim.hidden = false
            victim.dirtySlot = false
            G.msg = "通电跳闸，" .. partSlotName("pc", victim.key) .. " 冒了股烟，得重新修。"
        else
            G.msg = "通电没反应，再查查。"
        end
    end
    render()
end

-- 工作台当前选中的槽位（纯界面态，不进存档）：换一台整机时自动重置
local wbSelSlot, wbSelFor = nil, nil

function screenWorkbench()
    local it = wbPickMachine()
    local kids = { homeHeader() }
    local bar = tutorialBar()
    if bar then kids[#kids + 1] = bar end
    kids[#kids + 1] = wbTabs("machine")
    if G.buildOrder then
        kids[#kids + 1] = UI.Panel { width = CW, padding = { 6, 12 }, backgroundColor = C.cardD,
            borderRadius = 0, borderWidth = 1, borderColor = C.edge, children = {
                lbl("订单 · " .. (G.buildOrder.name or "客人") .. " · " .. (G.buildOrder.use or "自由装机")
                    .. " · 预算 " .. (G.buildOrder.budget or 0) .. " 币", 20, C.gold, CW - 24),
            } }
    end

    if not it then
        -- 无待修整机：先把玩家引到真正有活的地方，不再直接踢去空仓库
        local pending = 0
        for _, p in ipairs(G.partsInv or {}) do
            if p.kind == "pc" and (p.undetected == true or p.fault) then pending = pending + 1 end
        end
        kids[#kids + 1] = UI.Panel { width = 1, height = 1, flexGrow = 1 }
        if pending > 0 then
            kids[#kids + 1] = benchEmptyCard("整机槽没有待修整机",
                "散件柜里还有 " .. pending .. " 件等着清灰或修理，先去散件清修处理。", {
                    btn("去散件清修", function()
                        G.msg = ""
                        G.screen = "part_bench"; render()
                    end, "primary", 300, 76, 24),
                })
        else
            kids[#kids + 1] = benchEmptyCard("没有待修整机",
                "整机槽和待修散件都空着。出门收点旧货，或者直接用现有散件装一台。", {
                    btn("出门进货", function()
                        G.msg = ""
                        G.screen = "source"; render()
                    end, "primary", 280, 76, 24),
                    btn("去自由装机", function()
                        G.msg = ""
                        G.assembly = { kind = "pc", selected = {}, result = nil }
                        G.screen = "assemble"; render()
                    end, "secondary", 280, 76, 24),
                })
        end
        kids[#kids + 1] = wrap(G.msg, 20, C.dim, CW, 2)
        kids[#kids + 1] = tabBar("workbench")
        return root(kids, BENCH_BG, nil, 155)
    end

    ensureAssembledBench(it)
    svcPrepare(it)
    -- 引导机保底：固定 1 处积灰 + 1~2 处“能直接点修理”的故障
    -- 绝不允许鼓包这类只能换件的硬伤，否则第 1 天没件没钱会卡死
    -- 只在首次上台时整理一次；修好/清完灰后绝不自动补灰、补故障
    if it.tutorialMachine and G.day == 1 and not G.tutorialDone and not it.tutPrepared then
        it.tutPrepared = true
        local parts = it.bench.parts
        -- 1) 清掉所有不可修故障
        for _, p in ipairs(parts) do
            if p.fault and not (FAULTS[p.fault] and FAULTS[p.fault].fixable) then
                p.fault = nil
            end
        end
        -- 2) 故障数压到 1~2 处，并全部显形
        local faultN = 0
        for _, p in ipairs(parts) do
            if p.fault then
                faultN = faultN + 1
                p.hidden = false
            end
        end
        for _, p in ipairs(parts) do
            if faultN > 1 and p.fault then
                p.fault = nil
                faultN = faultN - 1
            end
        end
        if faultN == 0 then
            for _, p in ipairs(parts) do
                local def = pcPartDef("pc", p.key)
                local fl = (def and def.faults) or {}
                for _, f in ipairs(fl) do
                    if FAULTS[f] and FAULTS[f].fixable then
                        p.fault = f; p.hidden = false; faultN = 1; break
                    end
                end
                if p.fault then break end
            end
        end
        -- 3) 积灰只在首次初始化时分配 1 处，且不落在坏件上；之后绝不再补
        if not it.tutDirtyInit then
            it.tutDirtyInit = true
            for _, p in ipairs(parts) do
                if p.fault then p.dirtySlot = nil end
            end
            local dirtySpot
            for _, p in ipairs(parts) do
                if p.dirtySlot then
                    if dirtySpot then p.dirtySlot = nil else dirtySpot = p end
                end
            end
            if not dirtySpot then
                for _, p in ipairs(parts) do
                    if not p.fault then p.dirtySlot = true; break end
                end
            end
        end
    end
    local opened = it.svcOpened or (it.state == "fixed")
    -- 机箱紧凑落在绿桌垫上：去掉顶部死留白
    local imgW, imgH = 980, 470
    local caseW, caseH, caseTop = 680, 430, 10
    local coverW, coverH = 680, 430
    local cover
    -- 未拆侧板时机箱藏起来，掀盖瞬间才亮出来
    local caseEl = UI.Panel { position = "absolute", left = (imgW - caseW) / 2, top = caseTop,
        width = caseW, height = caseH, opacity = opened and 1 or 0,
        backgroundImage = "assets/image/bench_pc.png", backgroundFit = "contain" }
    local matKids = { caseEl }
    if not opened then
        local screws = {}
        local ventRows = {}
        for v = 1, 9 do
            ventRows[#ventRows + 1] = UI.Panel { width = 396, height = 11, borderRadius = 4,
                backgroundColor = { 11, 20, 26, 255 },
                borderWidth = 1, borderColor = { 62, 86, 98, 130 } }
        end
        cover = UI.Panel { position = "absolute", left = (imgW - coverW) / 2,
            top = caseTop, width = coverW, height = coverH,
            backgroundColor = { 36, 52, 62, 252 }, borderRadius = 0,
            borderWidth = 4, borderColor = C.edge,
            onClick = function() wbSideOpen(it, cover, screws, caseEl) end,
            children = {
                -- 内框倒角线
                UI.Panel { position = "absolute", left = 10, top = 10,
                    width = coverW - 20, height = coverH - 20, borderRadius = 0,
                    backgroundColor = { 0, 0, 0, 0 },
                    borderWidth = 2, borderColor = { 92, 124, 138, 130 } },
                -- 顶部掀盖扣手凹槽
                UI.Panel { position = "absolute", left = math.floor((coverW - 150) / 2), top = 16,
                    width = 150, height = 18, borderRadius = 0,
                    backgroundColor = { 16, 27, 34, 255 },
                    borderWidth = 2, borderColor = { 76, 106, 120, 170 } },
                -- 左侧小铭牌条
                UI.Panel { position = "absolute", left = 24, top = 88,
                    width = 16, height = 66, borderRadius = 4,
                    backgroundColor = { 184, 138, 66, 210 },
                    borderWidth = 1, borderColor = C.edge },
                -- 中央冲孔百叶散热窗
                UI.Panel { position = "absolute", left = math.floor((coverW - 440) / 2), top = 96,
                    width = 440, height = 264, borderRadius = 0, padding = 16, gap = 11,
                    flexDirection = "column", alignItems = "center", justifyContent = "center",
                    backgroundColor = { 23, 36, 44, 255 },
                    borderWidth = 2, borderColor = { 76, 104, 118, 180 },
                    children = ventRows },
                -- 底部机箱标识字条
                UI.Panel { position = "absolute", left = math.floor((coverW - 260) / 2), top = 378,
                    width = 260, height = 42, alignItems = "center", justifyContent = "center",
                    children = { lbl("点任意处拧螺丝掀盖", 20, C.dim) } },
            } }
        if G.day == 1 and not G.tutorialDone and (G.tutStep or 0) == 4 then
            cover._tutAllow = true
        end
        -- 面板四角各一颗带十字槽的螺丝，点击后旋转 540° 逐颗飞出
        for _, sp in ipairs({ { 0.08, 0.11 }, { 0.92, 0.11 }, { 0.08, 0.89 }, { 0.92, 0.89 } }) do
            local sc = UI.Panel { position = "absolute",
                left = math.floor(coverW * sp[1] - 15), top = math.floor(coverH * sp[2] - 15),
                width = 30, height = 30, borderRadius = 0,
                backgroundColor = { 196, 206, 216, 255 },
                borderWidth = 1, borderColor = C.edge,
                onClick = function() wbSideOpen(it, cover, screws, caseEl) end,
                children = {
                    UI.Panel { position = "absolute", left = 7, top = 13, width = 16, height = 4,
                        borderRadius = 2, backgroundColor = { 46, 56, 66, 255 } },
                    UI.Panel { position = "absolute", left = 13, top = 7, width = 4, height = 16,
                        borderRadius = 2, backgroundColor = { 46, 56, 66, 255 } },
                } }
            if G.day == 1 and not G.tutorialDone and (G.tutStep or 0) == 4 then
                sc._tutAllow = true
            end
            screws[#screws + 1] = sc
            cover:AddChild(sc)
        end
        matKids[#matKids + 1] = cover
    end
    local caseRow = row({
        UI.Panel { width = imgW, height = imgH, children = matKids },
    }, { width = CW, justify = "center" })

    local function slotKind(p)
        if not p then return "empty" end
        if p.dirtySlot then return "dirty" end
        if p.fault then
            local fd = FAULTS[p.fault]
            if (not fd or fd.fixable) and not p.repairFailed then return "fixable" end
            return "broken"
        end
        return "ok"
    end

    if opened then
        kids[#kids + 1] = caseRow
        local tutFix = it.tutorialMachine and G.day == 1 and not G.tutorialDone
        -- 目标槽位：坏件 → 积灰；修完/擦完自动跳到下一个
        local function findTargetSlot()
            for _, slot in ipairs(ASSEMBLY_SLOTS.pc) do
                local k = slotKind(svcBenchPart(it, slot))
                if k == "fixable" or k == "broken" then return slot end
            end
            for _, slot in ipairs(ASSEMBLY_SLOTS.pc) do
                if slotKind(svcBenchPart(it, slot)) == "dirty" then return slot end
            end
            return nil
        end
        local targetSlot = findTargetSlot()
        if wbSelFor ~= it then wbSelFor = it; wbSelSlot = targetSlot end
        if not wbSelSlot then wbSelSlot = targetSlot or "cpu" end
        local selValid = false
        for _, slot in ipairs(ASSEMBLY_SLOTS.pc) do
            if slot == wbSelSlot then selValid = true end
        end
        if not selValid then wbSelSlot = targetSlot or "cpu" end

        -- 机箱正下方 2 列 × 3 行宽卡：图标 + 双行文字 + 右侧固定 110px 状态
        local cellW = math.floor((CW - 14) / 2)
        local cellH = 100
        local gridRows, curRow = {}, {}
        for _, slot in ipairs(ASSEMBLY_SLOTS.pc) do
            local p = svcBenchPart(it, slot)
            local k = slotKind(p)
            local stTxt, stCol
            if k == "empty" then
                stTxt, stCol = "空槽", C.dim
            elseif k == "dirty" then
                stTxt, stCol = "待清理", C.gold
            elseif k == "fixable" then
                stTxt, stCol = "可修", { 255, 135, 125, 255 }
            elseif k == "broken" then
                stTxt, stCol = p.repairFailed and "修不动" or "不可修", { 255, 135, 125, 255 }
            elseif p and p.legend then
                stTxt, stCol = "★传奇", C.gold
            else
                stTxt, stCol = "正常", C.green
            end
            local model = p and (p.model or p.name or "未知型号") or "没有配件"
            local selected = (wbSelSlot == slot)
            local guided = tutFix and (G.tutStep or 0) == 4 and slot == targetSlot
            local cardW = guided and (cellW - 8) or cellW
            local cardH = guided and (cellH - 8) or cellH
            local infoW = cardW - 24 - 46 - 110 - 20
            local card = UI.Panel { width = cardW, height = cardH, padding = { 8, 12 }, gap = 10,
                borderRadius = 0, backgroundColor = selected and C.card2 or C.card,
                borderWidth = selected and 2 or 1,
                borderColor = selected and C.gold or C.edge,
                flexDirection = "row", alignItems = "center",
                onClick = function() wbSelSlot = slot; render() end,
                children = {
                    icon(partIcon("pc", slot), 46),
                    UI.Panel { width = infoW, flexDirection = "column",
                        alignItems = "flex-start", gap = 2, children = {
                            lbl(partSlotName("pc", slot), 20, C.amber, infoW),
                            wrap(model, 21, p and ((p.legend and C.gold) or C.text) or C.dim, infoW, 2),
                        } },
                    UI.Panel { width = 110, alignItems = "flex-end",
                        children = { lbl(stTxt, 20, stCol, 110) } },
                } }
            if guided then
                card = wrapGuide(card, true, false, cellW, cellH)
                if card then card._tutAllow = true end
            end
            curRow[#curRow + 1] = card
            if #curRow == 2 then
                gridRows[#gridRows + 1] = row(curRow, { width = CW, gap = 14 })
                curRow = {}
            end
        end
        if #curRow > 0 then gridRows[#gridRows + 1] = row(curRow, { width = CW, gap = 14 }) end
        kids[#kids + 1] = UI.Panel { width = CW, flexDirection = "column", gap = 10, children = gridRows }

        local broken, dirty = svcCount(it)
        local missing = 0
        for _, slot in ipairs(ASSEMBLY_SLOTS.pc) do
            if not svcBenchPart(it, slot) then missing = missing + 1 end
        end
        local est = machineBenchEstimate(it)
        local ready = (broken == 0 and dirty == 0 and missing == 0)
        local statTxt = ready and (((it.state == "fixed") and "已点亮 · 约卖 " or "可通电 · 约卖 ")
            .. est .. " 币")
            or ("可修" .. broken .. " · 待清" .. dirty .. (missing > 0 and (" · 缺" .. missing) or "")
                .. " · 约卖 " .. est .. " 币")
        local statCol = ready and C.green
            or (broken > 0 and { 255, 135, 125, 255 } or C.gold)
        local statPill = UI.Panel { width = 320, padding = { 4, 8 }, borderRadius = 0,
            backgroundColor = C.line, borderWidth = 1, borderColor = C.edge,
            alignItems = "center", justifyContent = "center",
            children = { lbl(statTxt, 20, statCol, 304) } }

        -- 绿桌垫操作条：当前槽详情 + 只亮 1 个当前该做的主按钮
        local selP = svcBenchPart(it, wbSelSlot)
        local selK = slotKind(selP)
        local slotName = partSlotName("pc", wbSelSlot)
        local cleanCost = tutFix and 0 or 10
        local barTitle, barNote
        local primary, secondary
        local function doPick()
            G.svcSlot = wbSelSlot; G.screen = "svc_pick"; render()
        end
        local function doClean()
            if cleanCost > 0 and G.money < cleanCost then
                G.msg = "清洗剂都不够钱。"; render(); return
            end
            if cleanCost > 0 then
                G.money = G.money - cleanCost
                G.led.parts = (G.led.parts or 0) + cleanCost
            end
            selP.dirtySlot = false
            selP.hidden = false
            FX.dust = true
            if selP.fault then
                local note = FAULT_NOTE[selP.fault] or "这处有毛病"
                G.msg = "灰擦干净：" .. slotName .. "是坏的——" .. note .. "。"
            else
                G.msg = slotName .. "清干净了，是好的。"
            end
            playSfx("repair_ok", 1.02, 0.5)
            local nxt = findTargetSlot()
            if nxt then wbSelSlot = nxt end
            render()
        end
        local function doRepair()
            if tutFix or rnd() < math.min(0.9, repairChance(selP)) then
                selP.fault = nil; selP.hidden = false; selP.repaired = true; selP.dirtySlot = false
                playSfx("repair_ok", 1.0, 0.6)
                addSkillXp(1)
                G.msg = slotName .. "修好了。"
                local nxt = findTargetSlot()
                if nxt then wbSelSlot = nxt end
            else
                selP.repairFailed = true
                playSfx("repair_fail", 0.9, 0.6)
                local note = FAULT_NOTE[selP.fault] or "修不动了"
                G.msg = slotName .. "修不动 · 请换件（" .. note .. "）。"
            end
            render()
        end
        local function doShelf()
            if shelfFull() then
                G.msg = "展架满了，先去仓库腾个位置。"
                render(); return
            end
            if listItem(it) then
                G.svcItem = nil
                G.msg = "已摆上展架，标价 " .. (it.sell or 0) .. " 币，等客人来看。"
                playSfx("door_bell", 1.0, 0.5)
            else
                G.msg = "这台已经摆上展架了。"
            end
            render()
        end
        local function doSellGuest()
            if shelfFull() then
                G.msg = "展架满了，先腾个位置再拿去卖。"
                render(); return
            end
            if listItem(it) then G.svcItem = nil end
            G.screen = "shop"
            render()
        end
        if selK == "empty" then
            barTitle = slotName .. " · 空槽"
            barNote = "空槽 · 请换仓库件"
            primary = btn("换仓库件", doPick, "primary", 260, 72, 24)
        elseif selK == "dirty" then
            barTitle = slotName .. " · " .. (selP.model or selP.name or "未知")
            barNote = (cleanCost > 0 and ("擦灰看里头（" .. cleanCost .. " 币）")
                or "擦灰看里头（引导免费）")
            primary = btn(cleanCost > 0 and ("清理灰尘 " .. cleanCost .. " 币") or "清理灰尘",
                doClean, "primary", 260, 72, 24)
        elseif selK == "fixable" then
            local fname = (FAULTS[selP.fault] and FAULTS[selP.fault].name) or "故障"
            local pct = math.floor(math.min(0.9, repairChance(selP)) * 100 + 0.5)
            barTitle = slotName .. " · " .. (selP.model or selP.name or "未知") .. " · " .. fname
            barNote = tutFix and "教学必成 · 点修理" or ("能修 · 修复率 " .. pct .. "%")
            primary = btn("修理", doRepair, "primary", 260, 72, 24)
            secondary = btn("换仓库件", doPick, "secondary", 190, 72, 22)
        elseif selK == "broken" then
            barTitle = slotName .. " · " .. (selP.model or selP.name or "未知")
            barNote = (selP.repairFailed and "修不动" or "不可修") .. " · 请换仓库件"
            primary = btn("换仓库件", doPick, "primary", 260, 72, 24)
        else
            barTitle = slotName .. " · " .. (selP.model or selP.name or "正常")
            barNote = selP.legend and "★传奇 · 状态正常" or "状态正常，无需处理"
            primary = btn("换仓库件", doPick, "primary", 260, 72, 24)
        end
        if ready then
            if it.state == "fixed" then
                primary = btn("摆上展架", doShelf, "primary", 250, 72, 24)
                if G.frontGuest and G.frontGuest.mode == "build" then
                    secondary = btn("去前台卖客", doSellGuest, "primary", 230, 72, 22)
                end
                barTitle = "整机就绪 · " .. ((it.model and it.model.name) or "待修整机")
                barNote = "已点亮 · 约卖 " .. (it.sell or est) .. " 币，可摆架或卖给前台整机客"
            else
                primary = btn("通电点亮", function() wbLight(it) end, "primary", 300, 74, 24)
                secondary = ((selP and selK == "ok") or selK == "empty")
                    and btn("换仓库件", doPick, "secondary", 190, 72, 22) or nil
                barTitle = "整机就绪 · " .. ((it.model and it.model.name) or "待修整机")
                barNote = "已修齐，可以通电"
            end
        end
        if tutFix and (G.tutStep or 0) == 4 then
            if ready then
                primary = wrapGuide(primary, true, true, 300, 74)
                if primary then primary._tutAllow = true end
            elseif wbSelSlot == targetSlot then
                primary._tutAllow = true
            end
        end
        local actionIco = "assets/image/ico_wrench.png"
        if ready then
            actionIco = (it.state == "fixed") and "assets/image/ico_shoppingCart.png"
                or "assets/image/ico_power.png"
        elseif selK == "dirty" then actionIco = "assets/image/ico_toolBrush.png" end
        local actKids = { UI.Panel { width = 1, height = 1, flexGrow = 1 }, icon(actionIco, 32) }
        if secondary then actKids[#actKids + 1] = secondary end
        if not ready then
            actKids[#actKids + 1] = btn("提前试机", function() wbLight(it) end, "secondary", 190, 72, 22)
        end
        actKids[#actKids + 1] = primary
        local titleW = CW - 28 - 48 - 10 - 320 - 14
        kids[#kids + 1] = UI.Panel { width = CW, padding = { 12, 16 }, gap = 10,
            backgroundColor = { 28, 42, 34, 240 }, borderRadius = 0,
            borderWidth = 1, borderColor = { 100, 126, 104, 150 },
            flexDirection = "column", alignItems = "flex-start", children = {
                row({ icon(partIcon("pc", wbSelSlot), 48),
                    UI.Panel { flexGrow = 1, flexBasis = 0, minWidth = 0, flexDirection = "column",
                        alignItems = "flex-start", gap = 2, children = {
                            wrap(barTitle, 24, C.text, titleW, 2),
                            wrap(barNote, 20, C.dim, titleW, 1),                        } },
                    statPill,
                }, { width = CW - 32, gap = 10 }),
                row(actKids, { width = CW - 32, gap = 10 }),
            } }
    else
        kids[#kids + 1] = caseRow
        kids[#kids + 1] = UI.Panel { width = CW, padding = { 8, 12 },
            backgroundColor = C.cardD, borderRadius = 0, children = {
                lbl("拧掉 4 颗螺丝，看看里头藏了啥宝贝！", 20, C.text, CW - 24),
            } }
    end
    kids[#kids + 1] = UI.Panel { width = 1, height = 1, flexGrow = 1 }
    local half = math.floor((CW - 10) / 2)
    local bottomKids = {}
    if opened then
        -- 破坏性操作：拆盖后才出现，且需二次确认
        local pending = (ownConfirmItem == it and ownConfirmLabel == "全拆成散件")
        bottomKids[#bottomKids + 1] = btn(pending and "再点一次 · 全拆成散件" or "全拆成散件", function()
            if not pending then
                ownConfirmItem, ownConfirmLabel = it, "全拆成散件"
                G.msg = "「全拆成散件」不可撤销，拆完这台机器就没了。再点一次确认。"
                render(); return
            end
            ownConfirmItem, ownConfirmLabel = nil, nil
            local n = harvestParts(it)
            G.msg = (n > 0) and ("拆出 " .. n .. " 个件，收进散件柜了。") or "拆成废铁。"
            dropOwn(it)
            G.svcItem = nil
            G.screen = "stock"
            render()
        end, "danger", half, 64, 22)
    end
    bottomKids[#bottomKids + 1] = btn("换一台", function()
        local list = wbAllMachines()
        if #list <= 1 then
            G.msg = "手里就这一台待修机。"
            render(); return
        end
        for i, m in ipairs(list) do
            if m == it then
                G.svcItem = list[i % #list + 1]
                break
            end
        end
        render()
    end, "secondary", half, 64, 22)
    kids[#kids + 1] = row(bottomKids, { width = CW, gap = 10 })
    if opened and G.msg and G.msg ~= "" then
        kids[#kids + 1] = wrap(G.msg, 20, C.amber, CW, 2)
    elseif (not opened) and G.msg and G.msg ~= "" then
        kids[#kids + 1] = wrap(G.msg, 20, C.dim, CW, 2)
    end
    kids[#kids + 1] = tabBar("workbench")
    if G.day == 1 and not G.tutorialDone and (G.tutStep or 0) == 4 and not opened then
        -- 大侧板保留大呼吸圈；拆开后的小手由 wrapGuide 精准挂在槽位短签上
        kids[#kids + 1] = guideOverlay(835, 880)
    end
    if opened and FX.dust then
        FX.dust = false
        kids[#kids + 1] = fxDustLayer()
    end
    if opened and FX.power then
        FX.power = false
        kids[#kids + 1] = fxPowerLayer()
    end
    return root(kids, BENCH_BG, 8, 155)
end

local function cleanItem(it)
    local cost = math.max(10, math.floor(it.sell * 0.02))
    if G.money < cost then G.msg = "清洗剂都不够钱。"; render(); return end
    G.money = G.money - cost
    G.led.parts = (G.led.parts or 0) + cost
    it.cleaned = true
    it.dirty = false
    it.sell = math.floor(it.sell * 1.05)
    G.msg = "洗干净了，卖相好多了，能多卖一点。"
    render()
end

-- 贩子/同行回收价：未修旧机锚定废铁价；修好/已组装整机按真实售价合理 4.5 折托底
local function dealerPrice(it, stage)
    if it.isNew then
        local m = (stage == "new") and 0.45 or ((stage == "needfix") and 0.5 or 0.6)
        return math.floor((it.sell or 0) * m)
    end
    local j = it.junk or math.floor((it.sell or 0) * 0.1)
    if stage == "fixed" or it.state == "fixed" or it.state == "listed" or it.assembled then
        return math.max(math.floor(j * 1.2), math.floor((it.sell or 0) * 0.45))
    end
    if stage == "new" then return math.floor(j * 0.9) end
    if stage == "needfix" then return math.floor(j * 1.1) end
    return math.floor(j * 1.2)
end

local function bulkSalePrice(it, listed)
    local v
    if it.isNew then
        v = math.floor((listed or it.sell or 0) * 0.6)
    else
        v = math.max(math.floor((it.junk or 0) * 1.2), math.floor((listed or it.sell or 0) * 0.45))
    end
    if G.tools and G.tools.ledger then v = math.floor(v * 1.03) end
    return v
end

-- 仓库顶部双 Tab：拉宽并排，统计单独一行，真机放大字号也不打架
function stockTabs(active)
    local w = math.floor((CW - 12) / 2)
    local kids = {
        row({
            btn("整机槽 " .. #G.own, function()
                G.stockTab = "machines"; G.screen = "stock"; render()
            end, active == "machines" and "primary" or "secondary", w, 78, 22),
            btn("散件柜 " .. #G.partsInv, function()
                G.stockTab = "parts"; G.screen = "stock"; render()
            end, active == "parts" and "primary" or "secondary", w, 78, 22),
        }, { width = CW, gap = 12 }),
    }
    if active == "parts" then
        kids[#kids + 1] = UI.Panel { width = CW, padding = { 6, 10, 6, 10 }, backgroundColor = C.cardD,
            borderRadius = 0, children = {
                lbl("当前年代 " .. eraOfLevel(shopLevel()) .. " · 散件按品类分格摆着", 20, C.gold, CW - 20),
            } }
    end
    return UI.Panel { width = CW, flexDirection = "column", alignItems = "flex-start", gap = 8, children = kids }
end

-- 品质文字只要档位，颜色由外框和字色区分
function gradeTag(p)
    local t = p.tier or 1
    if t <= 1 then return "入门" end
    if t <= 2 then return "主流" end
    if t <= 3 then return "进阶" end
    return "旗舰"
end

-- 品阶竖色条：灰 / 蓝 / 紫 / 橙 / ★传奇金
local function partStripColor(p)
    if p and p.legend then return C.gold end
    local t = p and p.tier or 1
    if t <= 1 then return { 132, 128, 120, 255 } end
    if t <= 2 then return { 88, 148, 228, 255 } end
    if t <= 3 then return { 176, 132, 228, 255 } end
    return { 236, 140, 68, 255 }
end

-- 散件详情浮层当前指向的库存件（纯界面态，不进存档）
local partsDetail = nil

-- 仓库 · 配件网格（槽位筛选 + 紧凑散件卡 + 详情浮层）
function screenPartsGrid()
    local kids = { homeHeader() }
    local order = { "cpu", "mb", "ram", "gpu", "hdd", "psu" }
    local ord = {}
    for i, s in ipairs(order) do ord[s] = i end
    local items = {}
    for _, p in ipairs(G.partsInv or {}) do
        if p.kind == "pc" then items[#items + 1] = p end
    end
    table.sort(items, function(a, b)
        local oa, ob = ord[a.slot] or 9, ord[b.slot] or 9
        if oa ~= ob then return oa < ob end
        if (a.undetected and not b.undetected) then return false end
        if (b.undetected and not a.undetected) then return true end
        return partQuality(a) > partQuality(b)
    end)

    local filter = G.partsFilter or "all"
    -- 单列宽卡：手机竖屏下不再把字号挤成蚂蚁字
    local cardW = CW - 8
    local rows = {}
    local shown = 0
    for _, p in ipairs(items) do
        if filter == "all" or p.slot == filter then
            shown = shown + 1
            local pp = p
            local unknown = p.undetected == true
            local grade = partGrade(p)
            local bad = (p.fault and not p.hidden) or false
            local q = partQuality(p)
            local sell = partHonestPrice(p)
            if bad then sell = math.max(1, math.floor(sell * 0.4)) end
            local fee = partInstallFee(pp)
            local deal = sell + fee
            local guestWants = G.frontGuest and G.frontGuest.mode == "part"
                and G.frontGuest.partSlot == pp.slot and not unknown and not pp.fault
                and deal <= (G.frontGuest.budget or 0)
            local scrap = math.max(1, math.floor((pp.price or sell) * 0.25))
            local dealer = math.max(scrap, math.floor(sell * 0.68))
            local line2 = unknown and "型号未知" or (pp.model or pp.name)
            local wat = (pp.slot == "psu") and psuWatt(pp) or partPower(pp)
            local lg = pp.legend and true or false
            local line3, line3Col
            if unknown then
                line3, line3Col = "待清理", C.gold
            elseif pp.fault then
                local fname = (FAULTS[pp.fault] and FAULTS[pp.fault].name) or "故障"
                if pp.repairFailed then
                    line3 = fname .. " · 修不动"
                elseif FAULTS[pp.fault] and not FAULTS[pp.fault].fixable then
                    line3 = fname .. " · 不可修"
                else
                    line3 = fname .. " · 可修"
                end
                line3Col = C.red
            else
                line3, line3Col = wat .. "W · " .. gradeTag(pp), lg and C.gold or grade.col
            end
            local btnEl
            local needCareItem = unknown or (pp.fault and true or false)
            if guestWants then
                btnEl = btn("卖给客人 " .. deal .. " 币", function()
                    G.deliver = { mode = "part", part = pp, price = deal, fee = fee }
                    G.screen = "deliver"
                    render()
                end, "primary", 260, 68, 22)
            elseif needCareItem then
                btnEl = btn("去清修", function()
                    partsDetail = nil
                    G.msg = ""
                    G.screen = "part_bench"
                    render()
                end, "primary", 260, 68, 22)
            else
                btnEl = btn("查看详情", function()
                    partsDetail = pp
                    render()
                end, "secondary", 260, 68, 22)
            end
            local infoW = cardW - 24 - 8 - 68 - 260 - 30
            rows[#rows + 1] = UI.Panel { width = cardW, padding = 12,
                backgroundColor = C.card, boxShadow = SHADOW_CARD, borderRadius = 0,
                borderWidth = 1, borderColor = C.edge,
                flexDirection = "column", alignItems = "flex-start", children = {
                    row({
                        UI.Panel { width = 8, height = 92, borderRadius = 4,
                            backgroundColor = partStripColor(pp) },
                        icon(partIcon("pc", pp.slot), 68),
                        UI.Panel { width = infoW, flexDirection = "column",
                            alignItems = "flex-start", gap = 3, children = {
                                lbl(partSlotName("pc", pp.slot) .. (lg and " · ★" or ""), 20, C.amber, infoW),
                                wrap(line2, 24, lg and C.gold or C.text, infoW, 2),
                                wrap(line3, 20, line3Col, infoW, 2),
                            } },
                        UI.Panel { width = 260, flexDirection = "column", alignItems = "flex-end",
                            gap = 8, children = {
                                lbl(unknown and "待检测" or (sell .. " 币"), 28, unknown and C.dim or C.gold, 260),
                                btnEl,
                            } },
                    }, { width = cardW - 24, gap = 10, justify = "space-between" }),
                } }
        end
    end

    local needCare = 0
    for _, p in ipairs(items) do
        if p.undetected or p.fault then needCare = needCare + 1 end
    end
    kids[#kids + 1] = stockTabs("parts")
    local filterDefs = {
        { key = "all", name = "全部" }, { key = "cpu", name = "CPU" },
        { key = "mb", name = "主板" }, { key = "ram", name = "内存" },
        { key = "gpu", name = "显卡" }, { key = "hdd", name = "硬盘" },
        { key = "psu", name = "电源" },
    }
    local pills = {}
    for _, f in ipairs(filterDefs) do
        local on = (filter == f.key)
        pills[#pills + 1] = wbPill(f.name, on, function()
            G.partsFilter = f.key
            render()
        end, 60, 21)
    end
    kids[#kids + 1] = row(pills, { width = CW, gap = 8 })
    if needCare > 0 then
        kids[#kids + 1] = UI.Panel { width = CW - 8, padding = 10, gap = 8,
            backgroundColor = C.cardD, borderRadius = 0, borderWidth = 1, borderColor = C.edge,
            flexDirection = "row", alignItems = "center", justifyContent = "space-between",
            children = {
                wrap("有 " .. needCare .. " 件要清灰或修理，去工作台【散件清修】。",
                    20, C.text, CW - 360, 2),
                btn("去散件清修", function()
                    G.msg = ""
                    G.screen = "part_bench"; render()
                end, "primary", 200, 68, 22),
            } }
    end
    if shown == 0 then
        -- 无货态不再用 ScrollView 撑空：提示卡和底部操作一起靠下
        kids[#kids + 1] = UI.Panel { width = 1, height = 1, flexGrow = 1 }
        kids[#kids + 1] = cardPanel({
            wrap((#items == 0) and "散件柜空着。去废品站淘点旧件，或者把废整机拆了。"
                or "这个槽位暂时没有散件，切回【全部】看看。", 22, C.text, CW - 32, 2),
        }, { bg = { 26, 24, 21, 255 }, padding = 18 })
    else
        local listKids = rows
        listKids[#listKids + 1] = UI.Panel { width = 1, height = 12 }
        local list = UI.ScrollView { width = CW, flexGrow = 1, flexBasis = 0, scrollY = true, showScrollbar = true }
        list:AddChild(UI.Panel { width = CW - 8, flexDirection = "column", alignItems = "flex-start",
            gap = 10, paddingRight = 8, children = listKids })
        kids[#kids + 1] = list
    end
    kids[#kids + 1] = UI.Panel { width = CW - 8, padding = { 6, 10, 6, 10 },
        backgroundColor = C.cardD, borderRadius = 0, children = {
            wrap("仓库只管库存和出货；清灰、修理统一去工作台【散件清修】。",
                20, C.dim, CW - 28, 2),
        } }
    kids[#kids + 1] = row({
        btn("去自由装机", function()
            G.msg = ""
            G.assembly = { kind = "pc", selected = {}, result = nil }
            G.screen = "assemble"; render()
        end, "primary", 280, 72, 22),
    }, { width = CW })
    kids[#kids + 1] = wrap(G.msg, 20, C.dim, CW, 2)
    kids[#kids + 1] = tabBar("stock")

    -- 详情浮层：完整参数 / ★传奇 Lore / 同行收货 / 当废铁
    if partsDetail then
        local exists = false
        for _, p in ipairs(G.partsInv or {}) do
            if p == partsDetail then exists = true; break end
        end
        if not exists then partsDetail = nil end
    end
    if partsDetail then
        local pp = partsDetail
        local grade = partGrade(pp)
        local unknown = pp.undetected == true
        local lg = pp.legend and true or false
        local q = partQuality(pp)
        local sell = partHonestPrice(pp)
        local bad = (pp.fault and not pp.hidden) or false
        if bad then sell = math.max(1, math.floor(sell * 0.4)) end
        local fee = partInstallFee(pp)
        local deal = sell + fee
        local scrap = math.max(1, math.floor((pp.price or sell) * 0.25))
        local dealer = math.max(scrap, math.floor(sell * 0.68))
        local guestWants = G.frontGuest and G.frontGuest.mode == "part"
            and G.frontGuest.partSlot == pp.slot and not unknown and not pp.fault
            and deal <= (G.frontGuest.budget or 0)
        local wat = (pp.slot == "psu") and psuWatt(pp) or partPower(pp)
        local status, statusCol = "正常", C.green
        if unknown then
            status, statusCol = "待清理 · 未检测", C.gold
        elseif pp.fault then
            local fname = (FAULTS[pp.fault] and FAULTS[pp.fault].name) or "故障"
            if pp.repairFailed then status = fname .. " · 修不动"
            elseif FAULTS[pp.fault] and not FAULTS[pp.fault].fixable then status = fname .. " · 不可修"
            else status = fname .. " · 可修" end
            statusCol = C.red
        elseif lg then
            status, statusCol = "★传奇", C.gold
        end
        local closeDetail = function()
            partsDetail = nil
            render()
        end
        local detailKids = {
            row({ icon(partIcon("pc", pp.slot), 64),
                UI.Panel { width = 600, flexDirection = "column", alignItems = "flex-start", gap = 3,
                    children = {
                        lbl(partSlotName("pc", pp.slot) .. " · " .. (lg and "★传奇" or grade.name),
                            20, lg and C.gold or C.amber, 600),
                        lbl(pp.model or pp.name or "型号未知", 26, lg and C.gold or C.text, 600),
                        lbl(status .. " · 成色 " .. q .. " · " .. wat .. "W", 20, statusCol, 600),
                    } },
                btn("关闭", closeDetail, "secondary", 130, 72, 22),
            }, { width = 840, gap = 12 }),
        }
        if lg and pp.lore and pp.lore ~= "" then
            detailKids[#detailKids + 1] = wrap("「" .. pp.lore .. "」", 20, C.gold, 840, 2)
        end
        local bits = {}
        if pp.platform then bits[#bits + 1] = "平台 " .. pp.platform end
        if pp.mem then bits[#bits + 1] = "内存 " .. pp.mem end
        if pp.year then bits[#bits + 1] = "年份 " .. pp.year end
        if pp.era then bits[#bits + 1] = pp.era end
        if pp.channel then bits[#bits + 1] = (pp.channel == "yang") and "洋垃圾" or ("渠道 " .. pp.channel) end
        if pp.source then bits[#bits + 1] = "来源 " .. pp.source end
        if #bits > 0 then
            detailKids[#detailKids + 1] = wrap("完整参数：" .. table.concat(bits, " · "), 20, C.dim, 840, 2)
        end
        detailKids[#detailKids + 1] = UI.Panel { width = 840, height = 6,
            backgroundImage = "assets/image/ui_divider_edges.png",
            backgroundFit = "fill", opacity = 0.6 }
        detailKids[#detailKids + 1] = wrap(unknown and "待检测 · 擦灰检测后才知道能卖多少"
            or ("诚实价 " .. sell .. " 币 · 含上门手工 " .. deal
                .. " 币 · 同行回收 " .. dealer .. " 币 · 当废铁 " .. scrap .. " 币"),
            20, unknown and C.dim or C.text, 840, 2)
        local actBtns = {}
        if guestWants then
            actBtns[#actBtns + 1] = btn("卖给客人 " .. deal .. " 币", function()
                G.deliver = { mode = "part", part = pp, price = deal, fee = fee }
                partsDetail = nil
                G.screen = "deliver"
                render()
            end, "primary", 250, 72, 22)
        end
        actBtns[#actBtns + 1] = btn("出给同行收货 " .. dealer .. " 币", function()
            G.money = G.money + dealer
            G.led.income = (G.led.income or 0) + dealer
            removePartByRef(pp)
            partsDetail = nil
            G.msg = "同行收货收走了" .. (pp.model or pp.name) .. "，" .. dealer .. " 币。"
            render()
        end, "secondary", 280, 72, 22)
        actBtns[#actBtns + 1] = btn("当废铁处理 " .. scrap .. " 币", function()
            G.money = G.money + scrap
            G.led.income = (G.led.income or 0) + scrap
            removePartByRef(pp)
            partsDetail = nil
            G.msg = "当废铁处理了" .. (pp.model or pp.name) .. "，" .. scrap
                .. " 币。正价请去前台卖给客人，或装成整机再卖。"
            render()
        end, "danger", 240, 72, 22)
        detailKids[#detailKids + 1] = row(actBtns, { width = 840, gap = 10, justify = "space-between" })
        kids[#kids + 1] = UI.Panel { position = "absolute", left = 0, top = 0, width = W, height = H,
            backgroundColor = { 0, 0, 0, 160 }, children = {
                UI.Panel { position = "absolute", left = math.floor((W - 900) / 2), top = 660,
                    width = 900, padding = 22, gap = 10, backgroundColor = C.card, boxShadow = SHADOW_CARD,
                    borderRadius = 0, borderWidth = 1, borderColor = C.gold,
                    flexDirection = "column", alignItems = "flex-start", children = detailKids },
            } }
    end
    return root(kids, WAREHOUSE_BG, nil, 155)
end

-- 整机槽图标：T2+ 时代或含传奇件用彩灯机箱，其余用普通小主机
local function machineIcon(it)
    if it and (it.state == "junk" or it.dirty) then
        return "assets/image/icon_pc_junk.png"
    end
    local rgb = (shopLevel() >= 2)
    if not rgb and it then
        if it.legend then rgb = true end
        for _, p in ipairs((it.build and it.build.parts) or {}) do
            if p.legend then rgb = true end
        end
        for _, p in ipairs((it.bench and it.bench.parts) or {}) do
            if p.legend then rgb = true end
        end
        if (it.model and it.model.tier or 0) >= 2 then rgb = true end
    end
    return rgb and "assets/image/icon_pc_rgb.png" or "assets/image/icon_pc.png"
end

local function screenStock()
    if G.stockTab == "parts" then return screenPartsGrid() end
    local n = shopCounts()
    local shownN = #(G.display or {})
    local statBits = {}
    if shownN > 0 then statBits[#statBits + 1] = "已摆展架 " .. shownN .. " 台" end
    if n.new > 0 then statBits[#statBits + 1] = "待处理 " .. n.new end
    if n.need > 0 then statBits[#statBits + 1] = "待修 " .. n.need end
    if n.fix > 0 then statBits[#statBits + 1] = "修好 " .. n.fix end
    if n.open > 0 then statBits[#statBits + 1] = "拆到一半 " .. n.open end
    local sub = table.concat(statBits, " · ")
    if sub == "" then sub = (#G.own == 0) and "仓库空着" or "只剩废品" end
    local kids = { homeHeader(), stockTabs("machines") }
    -- 页签固定紧贴顶栏；整机槽的统计压成一条紧凑状态条，切换时页签高度不跳
    kids[#kids + 1] = UI.Panel { width = CW, padding = { 6, 12 },
        backgroundColor = C.cardD, borderRadius = 0, borderWidth = 1, borderColor = C.edge,
        children = { lbl("整机槽 · " .. sub, 20, C.dim, CW - 24) } }
    local listKids = {}

    for _, it in ipairs(G.own) do
        local info, actions = "", {}
        local function act(label, fn, variant)
            if variant == "danger" then
                -- 破坏性操作：第一次点只提示，第二次才真正执行
                local pending = (ownConfirmItem == it and ownConfirmLabel == label)
                actions[#actions + 1] = actionBtn(pending and ("再点一次 · " .. label) or label, function()
                    if not pending then
                        ownConfirmItem, ownConfirmLabel = it, label
                        G.msg = "「" .. label .. "」不可撤销，再点一次确认。"
                        render(); return
                    end
                    ownConfirmItem, ownConfirmLabel = nil, nil
                    fn()
                end, "danger", 22)
                return
            end
            actions[#actions + 1] = actionBtn(label, fn, variant, 22)
        end
        if (it.rare or it.rareTreasure) and it.state == "fixed" then
            actions[#actions + 1] = btn("展示", function()
                showcaseItem(it)
                render()
            end, "secondary", 140, 70, 22)
        end
        local function dismantleParts(txt)
            local n = harvestParts(it)
            G.msg = (n > 0) and ("拆出 " .. n .. " 个件，收进散件柜了。") or (txt or "拆成一堆废铁。")
            dropOwn(it)
            render()
        end
        local function weighScrap(mul, txt)
            local pk = math.max(1, math.floor((it.junk or 40) * mul))
            G.money = G.money + pk
            G.led.income = G.led.income + pk
            G.msg = (txt or "整机过磅卖废铁，进账 ") .. pk .. " 币。"
            dropOwn(it)
            render()
        end
        if it.state == "junk" then
            info = "6 槽待检，修好可整机卖或全拆"
            act("上台检修", function()
                G.svcItem = it; G.screen = "workbench"; render()
            end, "primary")
            act("全拆成散件", function() dismantleParts("拆成一堆废铁。") end, "danger")
            act("称斤 " .. math.max(1, math.floor((it.junk or 40) * 0.8)) .. " 币", function()
                weighScrap(0.8, "整机过磅，收废铁的给了 ")
            end, "danger")
        elseif it.state == "new" then
            info = it.cleaned and "洗过了，插电试试" or (it.dirty and "灰厚，先清洗" or "刚收回来，待插电")
            if it.dirty and not it.cleaned then
                act("清洗 " .. math.max(10, math.floor(it.sell * 0.02)) .. " 币",
                    function() cleanItem(it) end, "secondary")
            end
            act("插电试试", function() resolveTest(it) end, "primary")
            act(dismantleLabel(it), function() dismantleParts() end, "danger")
            act("低价甩贩子 " .. dealerPrice(it, "new") .. " 币", function()
                local pv = dealerPrice(it, "new")
                G.money = G.money + pv
                G.led.income = G.led.income + pv
                G.msg = "贩子没多问，数了钱拉走。"
                dropOwn(it)
                render()
            end, "danger")
        elseif it.state == "needfix" then
            info = "待排查修复或拆散件"
            act("上台修", function()
                G.svcItem = it; G.screen = "workbench"; render()
            end, "primary")
            act(dismantleLabel(it), function() dismantleParts() end, "danger")
            act("低价甩贩子 " .. dealerPrice(it, "needfix") .. " 币", function()
                local pv = dealerPrice(it, "needfix")
                G.money = G.money + pv
                G.led.income = G.led.income + pv
                G.msg = "贩子按不开机的价收走了。"
                dropOwn(it)
                render()
            end, "danger")
            act("称斤 " .. math.max(1, math.floor((it.junk or 40) * 0.25)) .. " 币", function()
                weighScrap(0.25, "当废铁卖了 ")
            end, "danger")
        elseif it.state == "open" then
            local b = it.bench
            local seen, total = 0, 5
            if b then
                total = #b.parts
                for _, p in ipairs(b.parts) do if p.seen then seen = seen + 1 end end
            end
            info = "拆到一半（已看 " .. seen .. "/" .. total .. " 件）"
            act("去工作台继续", function()
                G.svcItem = it; G.screen = "workbench"; render()
            end, "primary")
            act(dismantleLabel(it), function() dismantleParts() end, "danger")
        elseif it.state == "fixed" then
            info = "已点亮 · 约卖 " .. (it.sell or 0) .. " 币"
            act("摆上展架", function()
                if shelfFull() then G.msg = "展架满了，先腾个位置。"; render(); return end
                if listItem(it) then
                    playSfx("list")
                    G.msg = "已摆上展架，标价 " .. it.sell .. " 币" .. "。展架 "
                        .. #G.display .. "/" .. G.slots .. "，客人上门可直接挑走。"
                end
                render()
            end, "primary")
            act("改配/换件", function()
                ensureAssembledBench(it)
                it.svcOpened = true
                G.svcItem = it
                G.screen = "workbench"
                G.msg = "进工作台了：点任意槽位【换件】可改配置。"
                render()
            end, "primary")
            act("全拆成散件", function() dismantleParts() end, "danger")
            act("低价甩贩子 " .. dealerPrice(it, "fixed") .. " 币", function()
                local pv = dealerPrice(it, "fixed")
                G.money = G.money + pv
                G.led.income = G.led.income + pv
                G.msg = "贩子数了 " .. pv .. " 币，货拉走了。"
                dropOwn(it)
                render()
            end, "danger")
        else
            info = "报废，只能称斤"
            act("称斤 " .. math.floor(it.junk * 0.25) .. " 币", function()
                local pk = math.floor(it.junk * 0.25)
                G.money = G.money + pk
                G.led.income = G.led.income + pk
                G.msg = "卖给收废铁的。"
                dropOwn(it)
                render()
            end, "danger")
        end

        local tag, tagCol = "仓库待出", C.gold
        if it.state == "junk" or it.state == "needfix" or it.state == "open" then
            tag, tagCol = "待修", C.red
        elseif it.state == "fixed" then
            tag, tagCol = "已点亮 · 待出", C.green
        elseif it.state == "new" then
            tag, tagCol = "待测试", C.gold
        end
        for _, e in ipairs(G.display or {}) do
            if e.it == it then tag, tagCol = "已摆展架", C.green; break end
        end

        local top = row({ icon(machineIcon(it), 68),
            UI.Panel { flexDirection = "column", alignItems = "flex-start", gap = 4, width = CW - 130,
                children = {
                    row({ lbl((it.model and it.model.name) or it.kind.name, 26, C.text, CW - 340),
                        lbl(tag, 20, tagCol, 160) }, { width = CW - 130, justify = "space-between" }),
                    wrap(info, 20, C.dim, CW - 130, 1),
                } } },
            { width = CW - 24, gap = 10 })
        local acts = actionGrid(actions, CW - 24)
        listKids[#listKids + 1] = UI.Panel { width = CW, flexDirection = "column", alignItems = "flex-start",
            gap = 10, padding = 12, backgroundColor = C.card, boxShadow = SHADOW_CARD, borderRadius = 0,
            borderWidth = 1, borderColor = C.edge, children = { top, acts } }
    end

    if #G.own == 0 then
        -- 空仓库不再用 ScrollView 撑出半屏空档：提示卡与按钮一起靠下
        kids[#kids + 1] = UI.Panel { width = 1, height = 1, flexGrow = 1 }
        kids[#kids + 1] = cardPanel({
            lbl("整机槽空着", 24, C.text),
            wrap("出门收点旧货，或去散件柜把现有散件装成整机。", 20, C.dim, CW - 32, 2),
        }, { bg = { 26, 24, 21, 255 }, padding = 18 })
    else
        listKids[#listKids + 1] = UI.Panel { width = 1, height = 24 }
        local list = UI.ScrollView { width = CW, flexGrow = 1, flexBasis = 0, scrollY = true, showScrollbar = true }
        list:AddChild(UI.Panel { width = CW - 8, flexDirection = "column", alignItems = "flex-start",
            gap = 10, paddingRight = 8, children = listKids })
        kids[#kids + 1] = list
    end
    kids[#kids + 1] = btn("管理展架（已摆 " .. #(G.display or {}) .. "/" .. (G.slots or 3) .. " 台）", function()
        G.msg = ""; G.screen = "display"; render()
    end, "secondary", CW, 80, 24)
    kids[#kids + 1] = wrap(G.msg, 22, C.dim, CW, 2)
    kids[#kids + 1] = tabBar("stock")
    return root(kids, WAREHOUSE_BG, nil, 155)
end

-- ===== 整机检修：废品整机 6 槽位（正常 / 积灰 / 损坏）=====
function svcBenchPart(it, slot)
    for _, p in ipairs((it.bench and it.bench.parts) or {}) do
        if p.key == slot then return p end
    end
end

function svcPrepare(it)
    if not it.bench then it.bench = newBench(it, "dead") end
    if not it.bench then return false end
    if not it.svcInit then
        it.svcInit = true
        local isTut = it.tutorialMachine and G.day == 1 and not G.tutorialDone
        -- 组好的整机/市场新机是干净上台的，只有废品旧机才盖灰
        if not it.assembled and not it.isNew then
            for _, p in ipairs(it.bench.parts) do
                if p.fault then
                    -- 废品机约一半坏件先盖灰：擦开之前绝不剧透
                    if (not isTut) and rnd() < 0.50 then
                        p.dirtySlot = true
                        p.hidden = true
                    else
                        p.hidden = false
                    end
                elseif rnd() < 0.45 then
                    p.dirtySlot = true
                end
            end
        end
    end
    return true
end

-- 对外只报“看得见”的损坏和积灰：盖着灰的坏件算积灰，不提前剧透
function svcCount(it)
    local broken, dirty = 0, 0
    for _, p in ipairs((it.bench and it.bench.parts) or {}) do
        if p.dirtySlot then dirty = dirty + 1
        elseif p.fault then broken = broken + 1 end
    end
    return broken, dirty
end

-- 通电判定用真实坏件数：盖着灰的坏件也算，防止蒙混过关
function svcRealBroken(it)
    local n = 0
    for _, p in ipairs((it.bench and it.bench.parts) or {}) do
        if p.fault then n = n + 1 end
    end
    return n
end

function svcValue(it)
    local v, q, n = 0, 0, 0
    for _, p in ipairs((it.bench and it.bench.parts) or {}) do
        v = v + (p.used or math.floor((p.price or 0) * 0.55))
        q = q + ((p.tier or 1) * 8 + ((p.repaired or p.replaced) and 45 or 70))
        n = n + 1
    end
    return v, q / math.max(1, n), n
end

function svcPartFits(it, slot, part)
    if slot == "cpu" then
        local mb = svcBenchPart(it, "mb")
        if mb and mb.platform and part.platform and mb.platform ~= part.platform then return false end
    elseif slot == "mb" then
        local cpu = svcBenchPart(it, "cpu")
        local ram = svcBenchPart(it, "ram")
        if cpu and cpu.platform and part.platform and cpu.platform ~= part.platform then return false end
        if ram and ram.mem and part.mem and ram.mem ~= part.mem then return false end
    elseif slot == "ram" then
        local mb = svcBenchPart(it, "mb")
        if mb and mb.mem and part.mem and mb.mem ~= part.mem then return false end
    end
    -- 无核显 U 与无输出矿卡互斥
    if slot == "cpu" then
        local gpu = svcBenchPart(it, "gpu")
        if part.noIgpu and gpu and gpu.noDisplayOut then return false end
    elseif slot == "gpu" then
        local cpu = svcBenchPart(it, "cpu")
        if part.noDisplayOut and cpu and cpu.noIgpu then return false end
    end
    return true
end

function screenSvcPick()
    local it = G.svcItem
    if not it or not it.bench then G.screen = "stock"; return screenStock() end
    local slot = G.svcSlot or "cpu"
    local kids = { homeHeader(), pageHead("换件 · " .. partSlotName("pc", slot),
        "只列清理过、平台和代次对得上的散件。") }
    local rows = {}
    for _, p in ipairs(G.partsInv or {}) do
        local usable = (p.kind == "pc" and p.slot == slot and not p.undetected and not p.fault)
            and svcPartFits(it, slot, p)
        if usable then
            local pp = p
            local q = partQuality(pp)
            local grade = partGrade(pp)
            local lg = pp.legend
            rows[#rows + 1] = row({
                icon(partIcon("pc", slot), 56),
                UI.Panel { width = CW - 390, flexDirection = "column", alignItems = "flex-start",
                    gap = 3, children = {
                        wrap((pp.model or pp.name) .. (lg and "  ★传奇" or ""), 24,
                            lg and C.gold or C.text, CW - 400, 1),
                        lbl(grade.name .. " · 成色 " .. q .. " · " .. ((pp.slot == "psu") and psuWatt(pp) or partPower(pp)) .. "W",
                            20, C.dim),
                        (lg and pp.lore and pp.lore ~= "") and wrap("「" .. pp.lore .. "」", 20, C.gold, CW - 400, 2) or nil,
                    } },
                btn("换上", function()
                    local bp = svcBenchPart(it, slot)
                    local returnedOld = false
                    if bp then
                        if not bp.fault and not bp.dirtySlot and (bp.model or bp.name) then
                            addPart(partFromBench(it, bp))
                            returnedOld = true
                        end
                        bp.model = pp.model or pp.name
                        bp.name = pp.name or pp.model
                        bp.price = pp.price
                        bp.used = pp.used
                        bp.tier = pp.tier
                        bp.platform = pp.platform
                        bp.mem = pp.mem
                        bp.year = pp.year
                        bp.era = pp.era
                        bp.channel = pp.channel
                        bp.tdp = pp.tdp
                        bp.watt = pp.watt
                        bp.noIgpu = pp.noIgpu and true or false
                        bp.noDisplayOut = pp.noDisplayOut and true or false
                        bp.legend = pp.legend and true or false
                        bp.lore = pp.lore
                        bp.quality = partQuality(pp)
                        bp.condition = pp.condition
                        bp.source = pp.source or "scrap"
                        bp.fault = nil
                        bp.repairFailed = false
                        bp.hidden = false
                        bp.repaired = false
                        bp.replaced = true
                        bp.dirtySlot = false
                    end
                    removePartByRef(pp)
                    local needRetest = false
                    if it.state == "fixed" then
                        it.state = "needfix"
                        it.svcOpened = true
                        needRetest = true
                    end
                    playSfx("screw", 1.0, 0.6)
                    G.msg = partSlotName("pc", slot) .. "换成 " .. (pp.model or pp.name)
                        .. (returnedOld and "，拆下的旧件已放回散件柜" or "")
                        .. (needRetest and "；点下方通电测试重新核价点亮。" or "。")
                    G.svcSlot = nil
                    G.screen = "workbench"
                    render()
                end, "primary", 150, 72, 22),
            }, { width = CW - 24, padding = 10, backgroundColor = C.card, boxShadow = SHADOW_CARD, borderRadius = 0, gap = 8 })
        end
    end
    if #rows == 0 then
        kids[#kids + 1] = wrap("散件柜里没有能对上的 " .. partSlotName("pc", slot)
            .. "：要么没货，要么积灰没清理，要么平台/代次不匹配。", 22, C.dim, CW, 2)
        kids[#kids + 1] = UI.Panel { width = 1, height = 1, flexGrow = 1 }
    else
        local list = UI.ScrollView { width = CW, flexGrow = 1, flexBasis = 0, scrollY = true, showScrollbar = true }
        list:AddChild(UI.Panel { width = CW - 8, flexDirection = "column", alignItems = "flex-start",
            gap = 8, paddingRight = 8, children = rows })
        kids[#kids + 1] = list
    end
    kids[#kids + 1] = btn("回检修台", function()
        G.svcSlot = nil; G.msg = ""; G.screen = "workbench"; render()
    end, "secondary", CW, 80, 24)
    kids[#kids + 1] = wrap(G.msg, 22, C.dim, CW, 2)
    kids[#kids + 1] = tabBar("workbench")
    return root(kids, BENCH_BG, nil, 155)
end

-- ===== 自由装机 =====
function assemblyEval(kind, selected)
    local missing, sumQ, count, partsValue, faults = 0, 0, 0, 0, 0
    local power, score, usedCount = 0, 0, 0
    local selList = {}
    for _, slot in ipairs(ASSEMBLY_SLOTS[kind] or {}) do
        local p = selected[slot]
        if not p then
            missing = missing + 1
        else
            count = count + 1
            selList[#selList + 1] = p
            sumQ = sumQ + partQuality(p)
            partsValue = partsValue + (p.used or math.floor((p.price or 0) * 0.55))
            score = score + partScore(p)
            if slot ~= "psu" then power = power + partPower(p) end
            if p.fault then faults = faults + 1 end
            if p.source ~= "market" or p.condition == "used" or p.polished then
                usedCount = usedCount + 1
            end
        end
    end
    local platformOk, memOk, displayOk = true, true, true
    -- 胶带扎带：机箱理线/固定到位，装机时配件价值折损更少
    if G.tools and G.tools.tape then partsValue = math.floor(partsValue * 1.03) end
    if kind == "pc" then
        local cpu, mb, ram, gpu = selected.cpu, selected.mb, selected.ram, selected.gpu
        if cpu and mb and cpu.platform and mb.platform and cpu.platform ~= mb.platform then platformOk = false end
        if mb and ram and mb.mem and ram.mem and mb.mem ~= ram.mem then memOk = false end
        -- 无核显 U 必须配独显；无视频输出矿卡必须搭有核显 U
        if cpu and gpu and cpu.noIgpu and gpu.noDisplayOut then displayOk = false end
    end
    local psuW = selected.psu and psuWatt(selected.psu) or 0
    local powerOk = selected.psu ~= nil and psuW >= math.floor(power * 1.2)
    local avg = (count > 0) and (sumQ / count) or 0
    local chance = 0
    if missing == 0 and platformOk and memOk and displayOk and powerOk then
        local toolBonus = ((G.tools and G.tools.diagcard) and 0.05 or 0)
            + ((G.tools and G.tools.infrared) and 0.08 or 0)
            + ((G.tools and G.tools.rgb) and 0.03 or 0)
        if faults == 0 then
            -- 全好件不炸机：96% 起步，工具和成色把成功率顶到 100%
            chance = 0.96
                + toolBonus
                + math.min(0.02, (G.skill or 0) * 0.002)
                + math.max(0, (avg - 50) * 0.001)
            chance = math.min(1.0, chance)
        else
            -- 带了坏件才大幅掉点亮率
            chance = 0.45
                - faults * 0.15
                + toolBonus
                + math.min(0.05, (G.skill or 0) * 0.002)
                + math.max(0, (avg - 50) * 0.001)
            chance = math.max(0.10, math.min(0.80, chance))
        end
    end
    local val = buildValuation(selList, true)
    return { missing = missing, platformOk = platformOk, memOk = memOk, displayOk = displayOk,
        avg = avg, partsValue = partsValue, faults = faults, chance = chance,
        totalPower = power, psuWatt = psuW, powerOk = powerOk, score = score, usedCount = usedCount,
        honest = val.honest, newRef = val.newRef, avgQuality = val.avgQuality,
        repairedCount = val.repairedCount, cash = 0 }
end

function machineHonestPrice(it)
    if not it then return 120 end
    recomputeMachineStats(it)
    local parts = (it.build and it.build.parts) or (it.bench and it.bench.parts)
    if not parts or #parts == 0 then return math.max(120, it.sell or 600) end
    return buildValuation(parts, true).honest
end

function machineAsNewRisk(it, fg)
    local used = (it and it.usedPartCount) or 0
    if used == 0 then return 0 end
    local avgQ = (it and it.avgQuality) or 75
    local repN = (it and it.repairedCount) or 0
    local risk = 0.12 + used * 0.03 + math.max(0, (85 - avgQ) * 0.008)
        + repN * 0.06 + ((fg and fg.wantsNew) and 0.08 or 0)
        + ((fg and fg.sharpEye) or 0)
    return math.max(0.08, math.min(0.82, risk))
end

function partAsNewRisk(p, fg)
    if partIsGenuineNew(p) then return 0 end
    local risk = 0.14 + math.max(0, (88 - partQuality(p)) * 0.009)
        + ((p.repaired and 0.14) or 0)
        + ((fg and fg.wantsNew) and 0.08 or 0) + ((fg and fg.sharpEye) or 0)
    return math.max(0.08, math.min(0.80, risk))
end

-- 售后风险按货源分档：全新极低 < 二手/修过 < 洋垃圾/矿卡
function partWarrantyRisk(p)
    if not p then return 0.01 end
    if partIsGenuineNew(p) then return 0.004 end
    local risk = p.repaired and 0.022 or 0.012
    if p.channel == "yang" or p.source == "yang" then risk = risk + 0.022 end
    if p.noDisplayOut then risk = risk + 0.016 end
    return math.min(0.09, risk)
end
function buildWarrantyRisk(it)
    local parts = (it and it.build and it.build.parts)
        or (it and it.bench and it.bench.parts) or {}
    local n, sum = 0, 0
    for _, p in ipairs(parts) do
        n = n + 1
        local r = 0.004
        if not partIsGenuineNew(p) then
            r = p.repaired and 0.022 or 0.012
        end
        if p.channel == "yang" then r = r + 0.022 end
        if p.noDisplayOut then r = r + 0.016 end
        sum = sum + r
    end
    return (n > 0) and math.min(0.10, sum / n) or 0.012
end

function assemblySell(kind, e)
    return math.max(120, (e and e.honest) or 120)
end

function buildAssembledItem(kind, selected, e, state)
    local it = newItem(KIND_BY_KEY[kind], PLACE_BY_KEY["yard"])
    local specs, buildParts = {}, {}
    for _, slot in ipairs(ASSEMBLY_SLOTS[kind]) do
        local p = selected[slot]
        if p then
            specs[#specs + 1] = partSlotName(kind, slot) .. " " .. (p.model or p.name)
            buildParts[#buildParts + 1] = { slot = slot, name = p.model or p.name, tier = p.tier,
                price = p.price, used = p.used, platform = p.platform, mem = p.mem, year = p.year,
                era = p.era, channel = p.channel, tdp = p.tdp, watt = p.watt,
                noIgpu = p.noIgpu and true or false,
                noDisplayOut = p.noDisplayOut and true or false,
                legend = p.legend and true or false, lore = p.lore,
                quality = p.quality or (40 + (p.tier or 1) * 8), fault = p.fault,
                condition = p.condition, source = p.source,
                repaired = p.repaired and true or false, polished = p.polished and true or false }
        end
    end
    local name = "组装机 · " .. (selected.cpu and (selected.cpu.model or selected.cpu.name) or "?")
        .. " + " .. (selected.gpu and (selected.gpu.model or selected.gpu.name) or "?")
    it.state = state
    it.assembled = true
    it.isNew = false
    it.rare = false
    it.cleaned = true
    it.dirty = false
    it.old = false
    it.opened = true
    it.tested = true
    it.testResult = (state == "fixed") and "ok" or "flaky"
    it.build = { kind = kind, parts = buildParts }
    it.power = e.totalPower or 0
    it.psuWatt = e.psuWatt or 0
    it.score = e.score or 0
    local val = buildValuation(buildParts, true)
    it.usedPartCount = val.usedCount
    it.newRefSell = val.newRef
    it.avgQuality = val.avgQuality
    it.repairedCount = val.repairedCount
    it.sell = assemblySell(kind, val)
    if kind == "pc" and not G.firstBuildDone then
        it.sell = math.min(it.sell, 1450)
    end
    G.firstBuildDone = true
    it.fix = math.floor(e.partsValue * 0.12)
    it.junk = math.floor(e.partsValue * 0.22)
    it.ask = it.sell
    it.price = it.sell
    it.floor = it.sell
    it.case = "solid"
    local gt = selected.gpu and (selected.gpu.tier or 1) or 0
    it.gpu = (gt >= 4) and "high" or ((gt >= 2) and "low" or "none")
    it.psu = (selected.psu and (selected.psu.tier or 1) >= 4) and "good" or "junk"
    it.model = { name = name, specs = specs, cond = "组装机",
        tag = "组装", sell = it.sell }
    it.place = "shop"
    it.bench = nil
    ensureAssembledBench(it)
    return it
end

-- 挑件小白结论：只对照已选件，兼容绿字、卡点红字一句说清
function pickCompat(sel, slot, p)
    sel = sel or {}
    local function cur(s)
        local q = sel[s]
        if q and not q.undetected then return q end
        return nil
    end
    local cpu, mb, ram, gpu, psu = cur("cpu"), cur("mb"), cur("ram"), cur("gpu"), cur("psu")
    if slot == "cpu" then
        if mb and mb.platform and p.platform and mb.platform ~= p.platform then
            return "平台不合(需" .. mb.platform .. ")", false
        end
        if gpu and gpu.noDisplayOut and p.noIgpu then
            return "无核显须搭独显", false
        end
    elseif slot == "mb" then
        if cpu and cpu.platform and p.platform and cpu.platform ~= p.platform then
            return "平台不合(需" .. cpu.platform .. ")", false
        end
        if ram and ram.mem and p.mem and ram.mem ~= p.mem then
            return "内存不合(已选" .. ram.mem .. ")", false
        end
    elseif slot == "ram" then
        if mb and mb.mem and p.mem and mb.mem ~= p.mem then
            return "需" .. mb.mem .. "内存", false
        end
    elseif slot == "gpu" then
        if cpu and cpu.noIgpu and p.noDisplayOut then
            return "矿卡无视频口须核显U", false
        end
    end
    local req = 0
    if slot ~= "cpu" and cpu then req = req + partPower(cpu) end
    if slot ~= "mb" and mb then req = req + partPower(mb) end
    if slot ~= "ram" and ram then req = req + partPower(ram) end
    if slot ~= "gpu" and gpu then req = req + partPower(gpu) end
    if slot ~= "psu" then req = req + partPower(p) end
    local needW = math.floor(req * 1.2)
    if slot == "psu" then
        if psuWatt(p) < needW then
            return "电源功率不足（需 " .. needW .. "W）", false
        end
    elseif psu and psuWatt(psu) < needW then
        return "电源功率不足（需 " .. needW .. "W）", false
    end
    return "兼容当前配置 · 可用", true
end

function screenPickPart()
    local a = G.assembly
    if not a or not a.pickSlot then G.screen = "assemble"; return screenAssemble() end
    local slot = a.pickSlot
    local list = {}
    for _, p in ipairs(G.partsInv or {}) do
        if p.kind == "pc" and p.slot == slot and not p.undetected then list[#list + 1] = p end
    end
    table.sort(list, function(x, y) return partScore(x) > partScore(y) end)
    local kids = { homeHeader(), pageHead("选择 " .. partSlotName("pc", slot),
        "只挑能用的散件；沾灰或有毛病的先去【散件清修】。") }
    if #list == 0 then
        kids[#kids + 1] = wrap("这个槽位没有可用件；去废品站淘件，或去电脑城补一个。", 22, C.dim, CW, 2)
    end
    local rows = {}
    for _, p in ipairs(list) do
        local pp = p
        local q = partQuality(p)
        local grade = partGrade(p)
        local wat = (p.slot == "psu") and psuWatt(p) or partPower(p)
        local fate = "可用"
        if p.fault then
            local fname = (FAULTS[p.fault] and FAULTS[p.fault].name) or "故障"
            fate = fname .. " · 拖点亮"
        elseif p.noDisplayOut then
            fate = "无视频输出 · 需有核显U"
        end
        local lg = p.legend
        local compatTxt, compatOk = pickCompat(a.selected, slot, p)
        rows[#rows + 1] = row({
            icon(partIcon("pc", slot), 60),
            UI.Panel { flexDirection = "column", alignItems = "flex-start", gap = 3, width = CW - 610,
                children = {
                    wrap((p.model or p.name) .. (lg and "  ★传奇" or ""), 24, lg and C.gold or C.text, CW - 610, 2),
                    lbl((p.platform or "") .. (p.mem and (" · " .. p.mem) or "")
                        .. " · " .. (p.year or ""), 20, C.dim),
                    wrap(compatTxt, 20, compatOk and C.green or C.red, CW - 610, 2),
                    (lg and p.lore and p.lore ~= "") and wrap("「" .. p.lore .. "」", 20, C.gold, CW - 610, 2) or nil,
                } },
            UI.Panel { width = 230, flexDirection = "column", alignItems = "flex-start", gap = 2,
                children = {
                    lbl(grade.name .. " · " .. wat .. "W", 20, grade.col),
                    lbl("成色 " .. q .. " · 跑分 " .. partScore(p), 20, C.dim),
                    wrap(fate, 20, p.fault and C.red or C.green, 230, 2),                } },
            btn("用这个", function()
                a.selected[slot] = pp
                a.pickSlot = nil
                G.screen = "assemble"
                render()
            end, "primary", 150, 72, 22),
        }, { width = CW - 24, padding = 10, backgroundColor = C.card, boxShadow = SHADOW_CARD,
            borderRadius = 0, gap = 8, justify = "space-between" })
    end
    if #rows > 0 then
        local listView = UI.ScrollView { width = CW, flexGrow = 1, flexBasis = 0, scrollY = true, showScrollbar = true }
        listView:AddChild(UI.Panel { width = CW - 8, flexDirection = "column", alignItems = "flex-start",
            gap = 8, paddingRight = 8, children = rows })
        kids[#kids + 1] = listView
    else
        kids[#kids + 1] = UI.Panel { width = 1, height = 1, flexGrow = 1 }
    end
    kids[#kids + 1] = row({
        btn("回自由装机", function() a.pickSlot = nil; G.msg = ""; G.screen = "assemble"; render() end,
            "secondary", CW, 80, 24),
    }, { width = CW })
    kids[#kids + 1] = wrap(G.msg, 22, C.dim, CW, 2)
    kids[#kids + 1] = tabBar("workbench")
    return root(kids, BENCH_BG, nil, 155)
end

function oneClickBuild(a, budget, use, priority)
    local pools = { cpu = {}, mb = {}, ram = {}, gpu = {}, hdd = {}, psu = {} }
    for _, p in ipairs(G.partsInv or {}) do
        if p.kind == "pc" and not p.undetected and not p.fault and pools[p.slot] then
            pools[p.slot][#pools[p.slot] + 1] = p
        end
    end
    for slot, list in pairs(pools) do
        table.sort(list, function(x, y) return partScore(x) > partScore(y) end)
        local top = {}
        for i = 1, math.min(8, #list) do top[i] = list[i] end
        pools[slot] = top
    end
    local weights = { cpu = 1.0, mb = 1.0, ram = 1.0, gpu = 1.0, hdd = 1.0, psu = 0.8 }
    local pri = buildPriorityOf(use, priority)
    if pri == "work" then
        weights.cpu, weights.ram, weights.hdd = 1.3, 1.25, 1.1
    elseif pri == "gpu" then
        weights.gpu = 1.35
    end
    local best, bestScore, bestCost
    for _, cpu in ipairs(pools.cpu) do
        for _, mb in ipairs(pools.mb) do
            if cpu.platform == mb.platform then
                for _, ram in ipairs(pools.ram) do
                    if ram.mem == mb.mem then
                        local basePower = partPower(cpu) + partPower(mb) + partPower(ram)
                        for _, gpu in ipairs(pools.gpu) do
                            for _, hdd in ipairs(pools.hdd) do
                                local power = basePower + partPower(gpu) + partPower(hdd)
                                for _, psu in ipairs(pools.psu) do
                                    local sel = { cpu = cpu, mb = mb, ram = ram, gpu = gpu, hdd = hdd, psu = psu }
                                    local est = buildValuation(
                                        { cpu, mb, ram, gpu, hdd, psu }, true).honest
                                    local displayOk = not (cpu.noIgpu and gpu.noDisplayOut)
                                    if est <= budget and displayOk
                                        and psuWatt(psu) >= math.floor(power * 1.2) then
                                        local sc = 0
                                        for slot, p in pairs(sel) do sc = sc + partScore(p) * (weights[slot] or 1) end
                                        if not bestScore or sc > bestScore then
                                            best, bestScore, bestCost = sel, sc, est
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    if not best then
        local miss = {}
        for _, s in ipairs({ "cpu", "mb", "ram", "gpu", "hdd", "psu" }) do
            if #pools[s] == 0 then miss[#miss + 1] = partSlotName("pc", s) end
        end
        if #miss > 0 then
            return false, "缺 " .. table.concat(miss, "、") .. "：散件柜里没有已清理、无故障的可用件。"
        end
        -- 平台匹配诊断
        local platList, platSet = {}, {}
        for _, c in ipairs(pools.cpu) do
            local k = c.platform or "未知平台"
            if not platSet[k] then platSet[k] = true; platList[#platList + 1] = k end
        end
        table.sort(platList)
        local havePlat = {}
        for _, m in ipairs(pools.mb) do if m.platform then havePlat[m.platform] = true end end
        local lackPlat = {}
        for _, k in ipairs(platList) do if not havePlat[k] then lackPlat[#lackPlat + 1] = k end end
        if #lackPlat > 0 then
            return false, "平台对不上：现有 CPU 是 " .. table.concat(platList, "/")
                .. "，缺 " .. table.concat(lackPlat, "/") .. " 主板。"
        end
        -- 内存代次诊断
        local memList, memSet = {}, {}
        for _, m in ipairs(pools.mb) do
            local k = m.mem or "未知"
            if not memSet[k] then memSet[k] = true; memList[#memList + 1] = k end
        end
        table.sort(memList)
        local haveMem = {}
        for _, r in ipairs(pools.ram) do if r.mem then haveMem[r.mem] = true end end
        local lackMem = {}
        for _, k in ipairs(memList) do if not haveMem[k] then lackMem[#lackMem + 1] = k end end
        if #lackMem > 0 then
            return false, "内存对不上：主板要 " .. table.concat(lackMem, "/") .. " 内存。"
        end
        -- 无输出矿卡与无核显 U 的硬冲突
        local hasMining, hasIgpu = false, false
        for _, g in ipairs(pools.gpu) do if g.noDisplayOut then hasMining = true end end
        for _, c in ipairs(pools.cpu) do if not c.noIgpu then hasIgpu = true end end
        if hasMining and not hasIgpu then
            return false, "P106/P104 这种无视频输出矿卡必须搭有核显的 CPU 代输出，散件柜里没有带核显的 U。"
        end
        -- 最省组合（不看预算），用来区分电源不够还是预算不够
        local minCost, minPower
        for _, cpu in ipairs(pools.cpu) do
            for _, mb in ipairs(pools.mb) do
                if cpu.platform == mb.platform then
                    for _, ram in ipairs(pools.ram) do
                        if ram.mem == mb.mem then
                            local bp = partPower(cpu) + partPower(mb) + partPower(ram)
                            for _, gpu in ipairs(pools.gpu) do
                                for _, hdd in ipairs(pools.hdd) do
                                    local power = bp + partPower(gpu) + partPower(hdd)
                                    for _, psu in ipairs(pools.psu) do
                                        local est = buildValuation(
                                            { cpu, mb, ram, gpu, hdd, psu }, true).honest
                                        if not (cpu.noIgpu and gpu.noDisplayOut)
                                            and (not minCost or est < minCost) then minCost, minPower = est, power end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
        local bestWatt = 0
        for _, p in ipairs(pools.psu) do bestWatt = math.max(bestWatt, psuWatt(p)) end
        if minPower and bestWatt < math.floor(minPower * 1.2) then
            return false, "电源瓦数不够：这套至少 " .. math.floor(minPower * 1.2)
                .. "W，散件柜里最高只有 " .. bestWatt .. "W。"
        end
        if minCost and minCost > budget then
            return false, "预算不够：最省的一套诚实价约 " .. minCost .. " 币" .. "，当前预算 " .. budget .. " 币" .. "。"
        end
        return false, "凑不出一套能点亮的组合，先补件或换用途再试。"
    end
    a.selected = best
    return true, "一键配齐完成：预计诚实价 " .. bestCost .. " 币" .. "，总跑分 " .. math.floor(bestScore) .. "。"
end

function screenAssemble()
    local a = G.assembly or { kind = "pc", selected = {}, result = nil }
    G.assembly = a
    a.kind = "pc"
    local kind = "pc"
    if a.result then
        local res = a.result
        local kids = { homeHeader(), wbTabs("assemble"), pageHead("自由装机") }
        -- 结果卡与操作按钮成组靠下，中间不再插死弹簧
        kids[#kids + 1] = UI.Panel { width = 1, height = 1, flexGrow = 1 }
        kids[#kids + 1] = UI.Panel { width = CW, flexDirection = "column", alignItems = "flex-start", gap = 10,
            padding = 20, backgroundColor = C.card2, borderRadius = 0,
            borderWidth = 1, borderColor = res.ok and { 110, 200, 140, 120 } or { 226, 92, 92, 120 },
            children = {
                lbl(res.title, 34, res.ok and C.green or C.red),
                wrap(res.text, 22, C.text, CW - 60, 4),
            } }
        local fg0 = G.frontGuest
        if res.ok and res.item and fg0 and fg0.mode == "build" then
            kids[#kids + 1] = btn("拿去交付给当前客人 · " .. fg0.name, function()
                local it0 = res.item
                G.deliver = { mode = "build", item = it0,
                    price = math.min(it0.sell or 0, fg0.budget or it0.sell or 0) }
                G.screen = "deliver"
                render()
            end, "primary", CW, 104, 26)
        end
        kids[#kids + 1] = row({
            btn("回整机槽", function()
                G.assembly = nil; G.msg = ""; G.stockTab = "machines"; G.screen = "stock"; render()
            end, "secondary", 340, 90, 22),
            btn("再装一台", function()
                G.msg = ""
                G.assembly = { kind = "pc", selected = {}, result = nil }; render()
            end, "secondary", 260, 90, 22),
        }, { gap = 12 })
        kids[#kids + 1] = tabBar("workbench")
        return root(kids, BENCH_BG, nil, 155)
    end

    local e = assemblyEval(kind, a.selected)
    local budget = G.buildOrder and G.buildOrder.budget or 4500
    local use = G.buildOrder and G.buildOrder.use or "自由装机"
    local kids = { homeHeader(), wbTabs("assemble"), pageHead("自由装机",
        "一键配齐，或逐样挑件；通电前先看平台、内存和电源。") }
    kids[#kids + 1] = row({
        UI.Panel { flexDirection = "column", alignItems = "flex-start", gap = 2, width = CW - 340,
            children = {
                lbl("装机单：预算 " .. budget .. " 币", 24, C.text),
                wrap("用途 " .. use .. " · 从散件柜凑件，也可手动换。", 20, C.dim, CW - 340, 2),
            } },
        btn("一键配齐", function()
            local ok, msg = oneClickBuild(a, budget, use, G.buildOrder and G.buildOrder.priority)
            G.msg = msg
            render()
        end, "primary", 260, 72, 24),
    }, { width = CW, gap = 16 })

    local slotRows = {}
    for _, slot in ipairs(ASSEMBLY_SLOTS.pc) do
        local p = a.selected[slot]
        local grade = p and partGrade(p) or nil
        local wat = p and ((slot == "psu") and psuWatt(p) or partPower(p)) or 0
        local status = p and UI.Panel { width = 190, flexDirection = "column",
            alignItems = "flex-start", gap = 1, children = {
                lbl(grade.name .. " · " .. wat .. "W", 20, grade.col),
                lbl("跑分 " .. partScore(p), 20, C.dim),
            } } or lbl("", 20, C.dim, 190)
        slotRows[#slotRows + 1] = row({
            icon(partIcon("pc", slot), 56),
            UI.Panel { width = CW - 450, flexDirection = "column", alignItems = "flex-start", gap = 1,
                children = {
                    lbl(partSlotName("pc", slot), 20, C.amber),
                    wrap(p and (p.model or p.name) or "未选", 22, p and C.text or C.dim, CW - 450, 2),
                } },
            status,
            btn(p and "换" or "选择", function()
                a.pickSlot = slot; G.screen = "pickpart"; render()
            end, p and "secondary" or "primary", 130, 72, 22),
        }, { width = CW - 24, padding = 8, backgroundColor = C.card, boxShadow = SHADOW_CARD,
            borderRadius = 0, gap = 6, borderWidth = 1, borderColor = C.edge })
    end
    local slotScroll = UI.ScrollView { width = CW, flexGrow = 1, flexBasis = 0, scrollY = true, showScrollbar = true }
    slotScroll:AddChild(UI.Panel { width = CW - 8, flexDirection = "column", alignItems = "flex-start",
        gap = 8, paddingRight = 8, children = slotRows })
    kids[#kids + 1] = slotScroll

    local status, scol
    if e.missing > 0 then
        status, scol = "还差 " .. e.missing .. " 个件", C.red
    elseif not e.platformOk then
        status, scol = "CPU 和主板平台对不上，装不上", C.red
    elseif not e.memOk then
        status, scol = "内存和主板代次对不上，插不上", C.red
    elseif not e.displayOk then
        status, scol = "矿卡没视频输出，必须搭有核显的 CPU", C.red
    elseif not e.powerOk then
        status, scol = "电源不够：总功耗 " .. e.totalPower .. "W / 电源 " .. e.psuWatt .. "W", C.red
    else
        status, scol = string.format("可以通电 · 总跑分 %d · 点亮率 %d%%", e.score,
            math.floor(e.chance * 100 + 0.5)), (e.chance >= 0.65 and C.green or C.gold)
    end
    kids[#kids + 1] = UI.Panel { width = CW, flexDirection = "column", alignItems = "flex-start", gap = 6,
        padding = 12, backgroundColor = C.card2, borderRadius = 0, children = {
            lbl(status, 24, scol),
            lbl("总功耗 " .. e.totalPower .. "W · 电源 " .. e.psuWatt .. "W · 总跑分 " .. e.score
                .. " · 配件价值 " .. e.partsValue .. " 币"
                .. ((e.missing > 0) and "\n配齐一整台后自动算卖价"
                    or ("\n预计卖 " .. assemblySell(kind, e) .. " 币")), 20, C.dim),
            e.faults > 0 and lbl("件里有毛病，点亮率会掉", 20, C.red) or nil,
        } }

    local ready = e.missing == 0 and e.platformOk and e.memOk and e.displayOk and e.powerOk
    local function doAssemble()
        local ee = assemblyEval(kind, a.selected)
        if ee.missing > 0 then G.msg = "还差件。"; render(); return end
        if not ee.platformOk then G.msg = "CPU 和主板平台对不上。"; render(); return end
        if not ee.memOk then G.msg = "内存和主板代次对不上。"; render(); return end
        if not ee.displayOk then
            G.msg = "P106/P104 这种矿卡没有视频输出，得换一颗有核显的 CPU 才能点亮。"
            render(); return
        end
        if not ee.powerOk then G.msg = "电源瓦数不够，开机就跳。"; render(); return end
        playSfx("power", 1.0, 0.8)
        if rnd() < ee.chance then
            local it = buildAssembledItem(kind, a.selected, ee, "fixed")
            for _, slot in ipairs(ASSEMBLY_SLOTS[kind]) do
                if a.selected[slot] then removePartByRef(a.selected[slot]) end
            end
            G.own[#G.own + 1] = it
            a.result = { ok = true, item = it, title = "点亮了",
                text = (it.model and it.model.name or "组装机") .. " 装好了，已进整机槽。"
                    .. " 总功耗 " .. it.power .. "W，跑分 " .. it.score
                    .. "，预计卖 " .. it.sell .. " 币" .. "。" }
            G.msg = "点亮了。" .. (it.model and it.model.name or "")
        else
            local roll = rnd()
            if roll < 0.40 then
                a.result = { ok = false, title = "没点亮",
                    text = "风扇不转，屏幕没反应。件都还在，回去查平台、内存和故障件。" }
                G.msg = "没点亮，件还在。"
            elseif roll < 0.70 then
                local victimSlot = a.selected.psu and "psu" or (a.selected.mb and "mb" or "cpu")
                local victim = a.selected[victimSlot]
                if victim then removePartByRef(victim); a.selected[victimSlot] = nil end
                a.result = { ok = false, title = "冒烟了",
                    text = "一股焦味，" .. (victim and (victim.model or victim.name) or "一个件")
                        .. " 烧了。损失一个件，其他件退回散件柜。" }
                G.msg = "冒烟了，烧了一个件。"
            else
                local it = buildAssembledItem(kind, a.selected, ee, "needfix")
                for _, slot in ipairs(ASSEMBLY_SLOTS[kind]) do
                    if a.selected[slot] then removePartByRef(a.selected[slot]) end
                end
                G.own[#G.own + 1] = it
                a.result = { ok = false, title = "亮了，但蓝屏",
                    text = "机器进了待修仓。去整机槽上台查件，修好还能卖。" }
                G.msg = "亮了但蓝屏，进待修仓。"
            end
        end
        render()
    end

    local assembleLabel = ready and "通电开机测试" or "装不亮（点看原因）"
    local failText = ""
    if not ready then
        if e.missing > 0 then
            local lack = {}
            for _, slot in ipairs(ASSEMBLY_SLOTS.pc) do
                if not a.selected[slot] then lack[#lack + 1] = partSlotName("pc", slot) end
            end
            failText = "缺件：" .. table.concat(lack, "、") .. "。点配件行里的【选择】补上。"
        elseif not e.platformOk then
            failText = "CPU 和主板平台对不上，换一块同平台的主板或 CPU。"
        elseif not e.memOk then
            failText = "内存代次和主板对不上，换一条同代内存。"
        elseif not e.displayOk then
            failText = "P106/P104 没有视频输出，必须换一颗有核显的 CPU 代输出。"
        elseif not e.powerOk then
            failText = "电源瓦数不够：这套要吃 " .. math.floor(e.totalPower * 1.2)
                .. "W，现在只有 " .. e.psuWatt .. "W。"
        else
            failText = "还差点东西，检查一下平台、内存和电源。"
        end
    end
    kids[#kids + 1] = row({
        btn(assembleLabel, function()
            if not ready then G.msg = failText; render(); return end
            doAssemble()
        end, ready and "primary" or "secondary", 560, 84, 24),
        btn("回散件柜", function()
            G.assembly = nil; G.msg = ""; G.stockTab = "parts"; G.screen = "stock"; render()
        end, "secondary", 240, 84, 22),
    }, { gap = 12 })
    kids[#kids + 1] = wrap(G.msg, 22, C.dim, CW, 2)
    kids[#kids + 1] = tabBar("workbench")
    return root(kids, BENCH_BG, nil, 155)
end

function screenDeliver()
    local d = G.deliver
    if not d then G.screen = "shop"; return screenShop() end
    local fg = G.frontGuest or makeFrontGuest()
    local isBuild = d.mode == "build"
    local title, honest, newPrice, risk, score, power, iconPath, detail
    if isBuild then
        local it = d.item
        recomputeMachineStats(it)
        title = it.model and it.model.name or "组装机"
        local basePrice = math.max(1, d.price or it.sell or machineHonestPrice(it) or 0)
        honest = (d.weakMatch and math.max(1, math.floor(basePrice * 0.9))) or basePrice
        local used = it.usedPartCount or 0
        score, power = it.score or 0, it.power or 0
        newPrice = (used > 0) and (it.newRefSell or math.floor(honest * 1.65)) or honest
        if used == 0 or newPrice <= honest then
            risk = 0
        else
            risk = machineAsNewRisk(it, fg)
        end
        iconPath = itemIcon(it)
        detail = string.format("整机 · 跑分 %d · 功耗 %dW · 旧件 %d 个", score, power, used)
    else
        local p = d.part
        title = p.model or p.name
        local fee = d.fee or partInstallFee(p)
        honest = partHonestPrice(p) + fee
        local genuine = partIsGenuineNew(p)
        score = partScore(p)
        power = (p.slot == "psu") and psuWatt(p) or partPower(p)
        newPrice = genuine and honest or (partNewRefPrice(p) + fee)
        risk = genuine and 0 or partAsNewRisk(p, fg)
        iconPath = partIcon("pc", p.slot)
        detail = partSlotName("pc", p.slot) .. " · " .. partGrade(p).name
            .. " · 成色 " .. partQuality(p) .. " · 跑分 " .. score
            .. " · 含手工费 " .. fee .. " 币"
            .. (p.legend and " · ★传奇" or "")
    end
    -- 客人的预算就是天花板：报价再高也不能让他掏超过兜里的钱
    if fg.budget and newPrice > fg.budget then newPrice = fg.budget end
    if newPrice <= honest then risk = 0 end
    local capNote = (newPrice <= honest) and "客人预算顶死了，没法再抬价"
        or "本来就是全新件，不用冒险"
    local target = fg.mode == "build" and fg.need or fg.partName
    local titleCol = ((not isBuild) and d.part and d.part.legend) and C.goldInk or C.ink
    local loreText = ((not isBuild) and d.part and d.part.legend and d.part.lore
        and d.part.lore ~= "") and ("★传奇 · 「" .. d.part.lore .. "」") or nil
    -- 整机配置里只要带传奇件，报价票也亮金字 + Lore
    if isBuild and d.item then
        for _, p in ipairs((d.item.build and d.item.build.parts) or {}) do
            if p.legend then
                local lore = (p.lore and p.lore ~= "") and (" · 「" .. p.lore .. "」") or ""
                loreText = "★传奇 · " .. (p.model or "传奇件") .. lore
                break
            end
        end
    end
    local TW = CW - 56
    local ticketKids = {}
    -- 上方预算吊牌已经展示过预算；右上角只放生活化眼力暗示，不写具体概率
    local eye = fg.sharpEye or 0
    local eyeText, eyeCol
    if eye <= -0.05 then
        eyeText, eyeCol = "眼神随和 · 不爱抠细节", C.greenInk
    elseif eye >= 0.10 then
        eyeText, eyeCol = "懂行老手 · 专盯成色", C.warnInk
    else
        eyeText, eyeCol = "会挑两眼 · 别太过分", C.paperInk
    end
    local head = { lbl(fg.name, 24, C.paperInk), lbl(eyeText, 20, eyeCol) }
    ticketKids[#ticketKids + 1] = row(head, { width = TW, justify = "space-between" })
    ticketKids[#ticketKids + 1] = wrap(target, 24, C.paperInk, TW, 1)
    ticketKids[#ticketKids + 1] = row({
        icon(iconPath, 64),
        UI.Panel { flexGrow = 1, flexBasis = 0, minWidth = 0, flexDirection = "column",
            alignItems = "flex-start", gap = 2, children = {
                lbl(title, 26, titleCol),
                wrap(detail, 20, C.paperInk, TW - 82, 2),
            } },
    }, { width = TW, gap = 8 })
    if loreText then
        ticketKids[#ticketKids + 1] = wrap(loreText, 20, C.goldInk, TW, 1)
    end
    ticketKids[#ticketKids + 1] = UI.Panel { width = TW, height = 6,
        backgroundImage = "assets/image/ui_divider_edges.png",
        backgroundFit = "fill", opacity = 0.6 }
    local priceKids = { lbl("诚实价 " .. honest .. " 币", 30, C.paperInk) }
    if risk > 0 then
        priceKids[#priceKids + 1] = lbl("当全新 " .. newPrice .. " 币", 24, C.warnInk)
    else
        priceKids[#priceKids + 1] = lbl(capNote, 20, C.greenInk)
    end
    ticketKids[#ticketKids + 1] = row(priceKids, { width = TW, justify = "space-between" })
    if isBuild and d.weakMatch then
        ticketKids[#ticketKids + 1] = wrap(
            "缺一块像样独显，客人怕跑游戏卡，只能按诚实价 9 折收。",
            20, C.warnInk, TW, 2)
    end

    local function settle(asNew)
        if (G.ap or 0) < 1 then
            G.msg = "体力不够交付了：点顶栏体力电池买杯冰镇柠檬水，或者先打烊。"
            render(); return
        end
        local caught = asNew and rnd() < risk
        local price, rep, msg = honest, 1, "诚实交付，口碑 +1。"
        if asNew then
            if caught then
                price = math.max(1, math.floor(honest * 0.55)); rep = -2
                msg = "客人当场认出旧件，只按 " .. price .. " 币" .. " 收了，口碑 -2。"
            else
                price = newPrice; rep = 0
                msg = "没被看出来，客人满意拎走，多赚了 " .. (newPrice - honest)
                    .. " 币" .. "，但这事不厚道。"
            end
        elseif isBuild and score >= 800 then
            rep = 2; msg = "诚实交付，机器还超配，口碑 +2。"
        elseif (not isBuild) and partQuality(d.part) >= 85 then
            rep = 2; msg = "诚实交付，件成色好，口碑 +2。"
        end
        -- 牛皮纸记账本：每笔成交多赚 3%
        if G.tools and G.tools.ledger then price = math.floor(price * 1.03) end
        G.money = G.money + price
        G.led.income = G.led.income + price
        G.ap = math.max(0, (G.ap or 0) - 1)
        G.soldToday = (G.soldToday or 0) + 1
        G.rep = math.max(0, (G.rep or 0) + rep)
        -- 真实售后池：按货源挂保修，14 天内每晚小概率出问题
        local naive = (fg.sharpEye or 0) < 0
        if isBuild then
            local it = d.item
            G.warranty[#G.warranty + 1] = {
                name = (it.model and it.model.name) or "组装机", sell = price,
                risk = buildWarrantyRisk(it), day = G.day, naive = naive, mode = "build",
                portrait = fg.portrait, custName = fg.name }
        else
            local p = d.part
            G.warranty[#G.warranty + 1] = {
                name = (p and (p.model or p.name)) or "配件", sell = price,
                risk = partWarrantyRisk(p), day = G.day, naive = naive, mode = "part",
                portrait = fg.portrait, custName = fg.name }
        end
        if isBuild then
            local it = d.item
            for i, e in ipairs(G.display or {}) do
                if e.it == it then removeDisplay(e); break end
            end
            for i, x in ipairs(G.own or {}) do
                if x == it then table.remove(G.own, i); break end
            end
            G.buildOrder = nil
        else
            removePartByRef(d.part)
        end
        G.deliver = nil
        G.frontGuest = makeFrontGuest()
        local extra = ""
        if G.day == 1 and not G.tutorialDone then
            G.tutorialDone = true
            extra = " 第一桶金到手！去城东废品站翻几处、砍价淘 1 件试试。"
        end
        G.msg = msg .. " 收到 " .. price .. " 币。" .. extra
        FX.coin = true
        FX.coinText = "+" .. price .. " 币"
        if caught then
            playSfx("refuse", 0.95, 0.70)
        else
            playSfx("deal", 1.05, 0.6)
        end
        G.screen = "shop"
        render()
    end

    local dealRow = {
        btn("诚实交付 " .. honest .. " 币", function() settle(false) end, "primary", 400, 80, 26),
    }
    if risk > 0 then
        dealRow[#dealRow + 1] = UI.Panel { width = 320, flexDirection = "column",
            alignItems = "flex-start", gap = 6, children = {
                btn("当全新卖 " .. newPrice .. " 币", function() settle(true) end, "secondary", 320, 70, 24),
                lbl("被识破：口碑 -2，可能退款", 20, C.warnInk, 320),
            } }
    else
        dealRow[#dealRow + 1] = lbl(capNote, 20, C.greenInk, 300)
    end
    dealRow[#dealRow + 1] = btn("先不卖", function()
        G.deliver = nil; G.screen = "shop"; render()
    end, "secondary", 170, 72, 22)
    ticketKids[#ticketKids + 1] = row(dealRow, { width = TW, gap = 10, justify = "space-between" })

    return shopStage(ticketKids, { portrait = fg.portrait, width = 430, height = 580,
        tag = fg.budget, minHeight = 320, hideTop = true })
end

local function screenDisplay()
    local kids = { homeHeader(), pageHead("展架",
        "已摆 " .. #G.display .. "/" .. G.slots .. " 台 · 门面 Lv" .. G.facade) }

    if #G.showcase > 0 then
        local cards = {}
        for i, it in ipairs(G.showcase) do
            local idx = i
            cards[#cards + 1] = UI.Panel { width = 280, height = 140, flexDirection = "column",
                alignItems = "center", justifyContent = "center", gap = 3, borderRadius = 0,
                backgroundColor = { 70, 52, 22, 255 }, borderWidth = 1,
                borderColor = { 150, 104, 22, 255 },
                onClick = function()
                    table.remove(G.showcase, idx)
                    it.state = it.prevState or "fixed"
                    it.prevState = nil
                    G.own[#G.own + 1] = it
                    G.msg = "把" .. ((it.model and it.model.name) or it.kind.name) .. "从展示位取回来了。"
                    render()
                end,
                children = {
                    icon(itemIcon(it), 62),
                    wrap((it.model and it.model.name) or it.kind.name, 22, C.gold, 260, 2),
                    lbl("点击取回", 20, C.dim),
                } }
        end
        kids[#kids + 1] = UI.Panel { width = CW, flexDirection = "column", alignItems = "flex-start",
            gap = 6, padding = 10, backgroundColor = C.card2, borderRadius = 0,
            children = {
                lbl("镇店之宝 · 客人出价 +2%/件", 20, C.gold),
                row(cards, { gap = 8 }),
            } }
    end

    local cards = {}
    for _, e in ipairs(G.display) do
        local it = e.it
        local ee = e
        local step = math.max(10, math.floor(it.sell * 0.05))
        local lo = math.floor(it.sell * 0.7)
        local hi = math.floor(it.sell * 1.4)
        local rejP, markup = shelfRejectChance(e.price, it.sell)
        cards[#cards + 1] = cardPanel({
            row({ icon(itemIcon(it), 64),
                UI.Panel { flexDirection = "column", alignItems = "flex-start", gap = 3, width = CW - 222,
                    children = {
                        lbl((it.model and it.model.name) or it.kind.name, 26, C.text),
                        lbl("建议 " .. it.sell .. " 币" .. " · 改价幅度 " .. step .. " 币", 20, C.dim),
                        (markup > 1.15) and lbl("偏贵 · 客人易嫌贵扭头（约 " .. math.floor(rejP * 100 + 0.5) .. "% 拒买）",
                            20, C.coral) or nil } },
                btn("下架", function() unlist(ee); render() end, "secondary", 110, 72, 22),
            }, { width = CW - 24, gap = 12 }),
            row({ lbl("标价", 20, C.dim),
                UI.Panel { flexGrow = 1, flexBasis = 0, minWidth = 0 },
                btn("－", function() ee.price = math.max(lo, ee.price - step); render() end, "secondary", 72, 68, 24),
                UI.Panel { width = 200, alignItems = "center",
                    children = { lbl(e.price .. " 币", 32, (markup > 1.15) and C.coral or C.gold) } },
                btn("＋", function() ee.price = math.min(hi, ee.price + step); render() end, "secondary", 72, 68, 24),
            }, { width = CW - 24, gap = 10 }),
        }, { padding = 12, gap = 8 })
    end
    if #G.display == 0 then
        -- 空态不再用尾部弹簧把按钮拽到屏底：提示卡与操作区一起靠下，中间不留半屏死空
        kids[#kids + 1] = UI.Panel { width = 1, height = 1, flexGrow = 1 }
        kids[#kids + 1] = cardPanel({
            lbl("展架空着", 24, C.text),
            wrap("店里修好的整机，摆到展架后客人才会问价。先去整机槽挑一台。",
                20, C.dim, CW - 32, 2),
        }, { bg = { 26, 24, 21, 255 }, padding = 20 })
    else
        cards[#cards + 1] = UI.Panel { width = 1, height = 20 }
        local list = UI.ScrollView { width = CW, flexGrow = 1, flexBasis = 0, scrollY = true, showScrollbar = true }
        list:AddChild(UI.Panel { width = CW - 8, flexDirection = "column", alignItems = "flex-start",
            gap = 10, paddingRight = 8, children = cards })
        kids[#kids + 1] = list
    end

    kids[#kids + 1] = wrap("标价越高，客人越可能扭头就走；标太低，等于白干。", 20, C.dim, CW, 2)
    kids[#kids + 1] = row({
        btn("回前台", function() G.msg = ""; G.screen = "shop"; render() end,
            "secondary", math.floor((CW - 14) / 2), 84, 24),
        btn(G.confirmClear and ("再点一次，打包 " .. (function() local t = 0
                for _, e in ipairs(G.display) do t = t + bulkSalePrice(e.it, e.price) end return t end)() .. " 币")
            or ("打包甩给同行（" .. (function() local t = 0
                for _, e in ipairs(G.display) do t = t + bulkSalePrice(e.it, e.price) end return t end)() .. " 币）"),
            function()
            if #G.display == 0 then G.msg = "展架是空的。"; render(); return end
            if not G.confirmClear or G.confirmClearN ~= #G.display then
                G.confirmClear = true
                G.confirmClearN = #G.display   -- 记下当时的件数：展架一变，确认就作废
                G.msg = "同行按回收价整批收。再点一次就成交。"
                render(); return
            end
            local total = 0
            for _, e in ipairs(G.display) do total = total + bulkSalePrice(e.it, e.price) end
            G.money = G.money + total
            G.led.income = G.led.income + total
            for _, e in ipairs(G.display) do e.it.state = "sold" end
            G.display = {}
            G.confirmClear = false
            G.msg = "同行点清 " .. total .. " 币，展架空了。"
            render()
        end, "secondary", math.floor((CW - 14) / 2), 84, 24) },
        { width = CW, gap = 14 })
    kids[#kids + 1] = wrap(G.msg, 22, C.dim, CW, 2)
    kids[#kids + 1] = tabBar("display")
    return root(kids, SHOP_BG, nil, 155)
end

-- 统一重开：清空存档并从第 1 天开局（首页与工具页共用）
function resetRun()
    G.money = 50; G.day = 1; G.ap = 5; G.apMax = 5; G.rep = 0
    G.coffeeToday = 0; G.svcItem = nil; G.svcOpened = false
    G.shopLv = 1; G.starterGiven = false; G.firstFrontDone = false
    G.dex = {}; G.dexCount = 0; G.birdDate = nil; G.birdToday = false; G.yardFirstDone = false
    G.slots = 3; G.facade = 1; G.tools = {}; G.partsStock = {}; G.partsInv = {}; G.partSeq = 0
    G.assemblyUnlocked = true
    G.firstBuildDone = false; G.buildOrder = nil; G.orderSeq = 0; G.lastOrderDay = 0
    G.uiScale = 1.0
    G.stockTab = "machines"; G.partsFilter = "all"; G.assembly = nil
    G.marketPartsKind = "pc"; G.marketSlot = "cpu"
    G.marketCounter = "hi"; G.yangSlot = "cpu"; G.afterSaleOffer = nil
    G.own = {}; G.display = {}; G.showcase = {}
    G.frontGuest = nil
    G.adsToday = false; G.confirmReset = false; G.confirmClear = false
    G.tutorialDone = false; G.firstDay = true
    G.tutStep = 1; G.tutSawMarket = false; G.yardSel = 1; G.yardSpots = nil
    G.yardFirstDone = false; G.yardVisitMachine = false
    G.visitedMarketToday = false; G.visitedUsedToday = false; G.visitedYardToday = false
    G.goal = newGoal(); G.skill = 0; G.skillXp = 0
    G.marketFactors = {}; G.trends = {}; G.warranty = {}; G.nightWarrantyDone = false
    G.openedToday = false; G.rentPaid = false; G.rentDebt = 0; G.rentRepaidToday = 0
    G.rareFound = 0; G.lastShopLevel = 1; G.levelUp = nil
    G.dailyEvent = nil; G.eventCustomerBonus = 0; G.eventMarketFactor = 1.0; G.eventNote = ""
    G.rumor = nil; G.rumorFor = 0; rollRumor()
    G.communityUnlocked = false; G.benchItem = nil
    G.led = { buy = 0, parts = 0, income = 0, tools = 0, ad = 0, shop = 0, afterSale = 0, rent = 0, event = 0 }
    G.place = "yard"
    giveStarter()
    G.ap = G.apMax
    G.screen = "shop"
    G.msg = "重开了：50 币 + 一条入门内存。跟学生小李做完这单，攒第一桶金。"
    pcall(saveGame)
    render()
end

-- ===== 添置家伙 =====
local function screenTools()
    local kids = { homeHeader(), pageHead("扩店·工具") }
    do
        local lv = shopLevel()
        local nd = SHOP_LEVELS[lv + 1]
        local skill = G.skill or 0
        local tail
        if not nd then
            tail = "店铺已升到最高级"
        else
            local gap = math.max(0, (nd.cost or 0) - (G.money or 0))
            tail = (gap <= 0) and ("升 Lv" .. (lv + 1) .. " 的钱已攒够")
                or ("距离升到下一级店铺还差 " .. gap .. " 币")
        end
        kids[#kids + 1] = UI.Panel { width = CW, padding = { 10, 14, 10, 14 },
            backgroundColor = C.card, boxShadow = SHADOW_CARD, borderRadius = 0, borderWidth = 1, borderColor = C.edge,
            children = { wrap("当前手艺 Lv" .. skill .. "（修机 +"
                .. math.min(30, skill * 3) .. "%） · " .. tail, 21, C.gold, CW - 28, 2) } }
    end

    do
        local lv, name = shopLevel()
        local nextLv = lv + 1
        local nd = SHOP_LEVELS[nextLv]
        kids[#kids + 1] = upgradeCard("店铺升级",
            nd and ("升至 Lv" .. nextLv .. " · 解锁 " .. eraOfLevel(nextLv) .. " 新品 · 体力上限 "
                .. nd.apMax) or ("已到顶 · 年代 " .. eraOfLevel(lv)),
            nd and ("升级 " .. nd.cost .. " 币") or "到顶了",
            function()
                if not nd then render(); return end
                if G.money < nd.cost then G.msg = "钱不够，先攒 " .. nd.cost .. " 币" .. " 再升级。"; render(); return end
                G.money = G.money - nd.cost
                G.led.shop = (G.led.shop or 0) + nd.cost
                G.shopLv = nextLv
                G.lastShopLevel = nextLv
                G.apMax = apMaxForLevel(nextLv)
                G.ap = G.apMax
                G.levelUp = { lv = nextLv, name = nd.name }
                G.msg = "店铺升到 Lv" .. nextLv .. " " .. nd.name .. "，开卖 "
                    .. eraOfLevel(nextLv) .. " 新品，上代件流入二手店。"
                render()
            end, nd and "primary" or "secondary", not nd, "assets/image/ico_home.png")
    end

    do
        -- 店升到 Lv2 会把展架直接置成 4 格，这里必须按“小于 5 / 小于 8”判断，
        -- 否则 4 格时 nxt 恒为 nil，展架永远显示“已经到顶”，扩位买不到
        local nxt = (G.slots < 5) and { to = 5, price = 900 }
            or (G.slots < 8) and { to = 8, price = 2200 } or nil
        kids[#kids + 1] = upgradeCard("展架",
            nxt and ("当前 " .. G.slots .. " 格 · 扩到 " .. nxt.to .. " 格，多摆 "
                .. (nxt.to - G.slots) .. " 台") or ("当前 " .. G.slots .. " 格 · 已到顶"),
            nxt and ("扩 " .. nxt.price .. " 币") or "到顶了",
            function()
                if not nxt then render(); return end
                if G.money < nxt.price then G.msg = "钱不够，先攒着。"; render(); return end
                G.money = G.money - nxt.price; G.led.shop = G.led.shop + nxt.price
                G.slots = nxt.to; G.msg = "展架扩到 " .. nxt.to .. " 格。"; render()
            end, nxt and "primary" or "secondary", not nxt, "assets/image/ico_menuGrid.png")
    end

    do
        local nxt = (G.facade == 1) and { to = 2, price = 1200 }
            or (G.facade == 2) and { to = 3, price = 3000 } or nil
        kids[#kids + 1] = upgradeCard("门面",
            nxt and ("当前 Lv" .. G.facade .. " · 装到 Lv" .. nxt.to .. "，客人预算 +"
                .. (nxt.to - 1) .. " 档") or ("当前 Lv" .. G.facade .. " · 已到顶"),
            nxt and ("装 " .. nxt.price .. " 币") or "到顶了",
            function()
                if not nxt then render(); return end
                if G.money < nxt.price then G.msg = "钱不够，先攒着。"; render(); return end
                G.money = G.money - nxt.price; G.led.shop = G.led.shop + nxt.price
                G.facade = nxt.to; G.msg = "门面装到 Lv" .. nxt.to .. "。"; render()
            end, nxt and "primary" or "secondary", not nxt, "assets/image/ico_door.png")
    end

    local toolCards = {}
    local lastGroup
    for _, t in ipairs(TOOLS) do
        if t.group ~= lastGroup then
            toolCards[#toolCards + 1] = lbl(t.group .. "工具", 24, C.gold)
            lastGroup = t.group
        end
        local owned = G.tools[t.key] and true or false
        local locked = t.unlockRep and (G.rep or 0) < t.unlockRep
        local nameCol = owned and C.green or (locked and C.dim or C.text)
        local textW = CW - 32 - 46 - 230 - 30
        toolCards[#toolCards + 1] = cardPanel({
            row({
                icon("assets/image/" .. (t.ico or "ico_wrench.png"), 46),
                UI.Panel { width = textW, flexDirection = "column", alignItems = "flex-start",
                    gap = 2, children = {
                        lbl(t.name, 26, nameCol, textW),
                        wrap(t.short or t.desc, 20, C.dim, textW, 1),
                    } },
                btn(owned and "已经有了" or (locked and ("信誉 " .. t.unlockRep .. " 解锁") or ("买 " .. t.price .. " 币")),
                    function()
                        if owned then render(); return end
                        if locked then G.msg = "先跟街坊混熟，信誉到 " .. t.unlockRep .. " 再来。"; render(); return end
                        if G.money < t.price then G.msg = "钱不够，先攒着。"; render(); return end
                        G.money = G.money - t.price
                        G.led.tools = G.led.tools + t.price
                        G.tools[t.key] = true
                        if t.key == "vipcard" then
                            G.marketFavor = math.min(100, (G.marketFavor or 0) + 10)
                        end
                        G.msg = "买了个" .. t.name .. "。"
                        render()
                    end, owned and "secondary" or (locked and "secondary" or "primary"), 230, 68, 22),
            }, { width = CW - 32, justify = "space-between", gap = 10 }),
        }, { padding = 16, gap = 8 })
    end

    toolCards[#toolCards + 1] = UI.Panel { width = 1, height = 24 }
    local toolList = UI.ScrollView { width = CW, flexGrow = 1, flexBasis = 0, scrollY = true, showScrollbar = true }
    toolList:AddChild(UI.Panel { width = CW - 8, flexDirection = "column", alignItems = "flex-start",
        gap = 10, paddingRight = 8, children = toolCards })
    kids[#kids + 1] = toolList

    kids[#kids + 1] = row({
        btn("回店里", function() G.msg = ""; G.screen = "shop"; render() end,
            "secondary", 360, 74, 24),
    }, { width = CW, justify = "center" })
    kids[#kids + 1] = wrap(G.msg, 22, C.dim, CW, 2)
    kids[#kids + 1] = tabBar("shop")
    return root(kids, SHOP_BG)
end

local function screenDaybreak()
    local from = G.daybreakFrom or G.day
    local to = G.daybreakTo or G.day
    local event = G.daybreakEvent or ""
    local cardW = math.min(860, W - 80)
    local nightText = UI.Panel { position = "absolute", left = math.floor((W - cardW) / 2),
        top = math.floor(H * 0.40), width = cardW, padding = 26,
        backgroundColor = { 8, 14, 22, 220 }, borderRadius = 0,
        borderWidth = 2, borderColor = { 245, 183, 59, 110 },
        flexDirection = "column", alignItems = "center", gap = 12, opacity = 1,
        children = {
            lbl("第 " .. from .. " 天 · 收摊", 46, C.gold),
            lbl("灯关了，卷帘门拉下来。", 24, C.text),
            lbl("手里 " .. G.money .. " 币 · 明天继续", 22, C.green),
        } }
    local dayText = UI.Panel { position = "absolute", left = math.floor((W - cardW) / 2),
        top = math.floor(H * 0.40), width = cardW, padding = 26,
        backgroundColor = { 8, 14, 22, 220 }, borderRadius = 0,
        borderWidth = 2, borderColor = { 245, 183, 59, 110 },
        flexDirection = "column", alignItems = "center", gap = 12, opacity = 0,
        children = {
            lbl("第 " .. to .. " 天 · 天亮了", 46, C.gold),
            lbl(event ~= "" and ("今日事件 · " .. event) or "今天也去翻点货。", 24, C.text),
            lbl("卷帘门拉开，街上开始有人了。", 22, C.green),
        } }
    local nightVeil = UI.Panel { position = "absolute", left = 0, top = 0, width = W, height = H,
        backgroundColor = { 6, 10, 22, 230 }, opacity = 1 }
    local dawnVeil = UI.Panel { position = "absolute", left = 0, top = 0, width = W, height = H,
        backgroundColor = { 255, 158, 82, 48 }, opacity = 0 }
    local sun = UI.Panel { position = "absolute", left = math.floor(W * 0.62), top = math.floor(H * 0.16),
        width = 130, height = 130, borderRadius = 65, backgroundColor = { 255, 196, 84, 230 },
        borderWidth = 3, borderColor = { 255, 230, 160, 120 }, opacity = 0, translateY = 240 }
    local moon = UI.Panel { position = "absolute", left = math.floor(W * 0.76), top = math.floor(H * 0.08),
        width = 100, height = 100, borderRadius = 50, backgroundColor = { 210, 220, 235, 170 },
        opacity = 1 }
    local skip = UI.Button { text = "跳过", variant = "secondary", width = 200, height = 70,
        fontSize = math.max(18, math.floor(snapFont(30) * uiFontScale() + 0.5)),
        position = "absolute", left = math.floor(W / 2 - 100), top = math.floor(H - 110),
        backgroundColor = C.btnSecondary, textColor = C.text,
        borderWidth = 2, borderColor = C.btnSecondaryD, borderRadius = 0, boxShadow = SHADOW_BTN,
        onClick = function()
            G.screen = "shop"
            render()
        end }
    local screen = UI.Panel { width = W, height = H, backgroundImage = SHOP_BG,
        backgroundFit = "cover", overflow = "hidden",
        children = { nightVeil, dawnVeil, sun, moon, nightText, dayText, skip } }
    if not G.daybreakAnimated then
        G.daybreakAnimated = true
        nightVeil:Animate { keyframes = { [0] = { opacity = 1 }, [0.55] = { opacity = 0.4 }, [1] = { opacity = 0 } },
            duration = 2.3, easing = "easeInOut", fillMode = "both" }
        dawnVeil:Animate { keyframes = { [0] = { opacity = 0 }, [0.55] = { opacity = 0.22 }, [1] = { opacity = 0.52 } },
            duration = 2.3, easing = "easeInOut", fillMode = "both" }
        sun:Animate { keyframes = { [0] = { opacity = 0, translateY = 240 }, [0.55] = { opacity = 0.8, translateY = 60 },
            [1] = { opacity = 1, translateY = 0 } }, duration = 2.3, easing = "easeOut", fillMode = "both" }
        moon:Animate { keyframes = { [0] = { opacity = 1, translateY = 0 }, [0.55] = { opacity = 0.25, translateY = -35 },
            [1] = { opacity = 0, translateY = -60 } }, duration = 2.3, easing = "easeInOut", fillMode = "both" }
        nightText:Animate { keyframes = { [0] = { opacity = 1 }, [0.45] = { opacity = 0 }, [1] = { opacity = 0 } },
            duration = 2.3, easing = "easeInOut", fillMode = "both" }
        dayText:Animate { keyframes = { [0] = { opacity = 0 }, [0.5] = { opacity = 0 }, [1] = { opacity = 1 } },
            duration = 2.3, easing = "easeInOut", fillMode = "both" }
        after(1.1, function()
            if G.screen == "daybreak" then playSfx("door_bell", 1.0, 0.45) end
        end)
        after(2.5, function()
            if G.screen == "daybreak" then
                G.screen = "shop"
                render()
            end
        end)
    end
    return screen
end

local function screenNight()
    if not G.nightWarrantyDone then
        G.nightWarrantyDone = true
        for i = #G.warranty, 1, -1 do
            local w = G.warranty[i]
            if (G.day - (w.day or G.day)) > 14 then
                -- 保修只有 14 天：不过期的话保修池会一直堆，后期每晚必然赔一笔
                table.remove(G.warranty, i)
            elseif rnd() < (w.risk or 0.05) then
                -- 小白客人可能只是线插错/开关没开：先记成“乌龙售后”，第二天让玩家选怎么处理
                if w.naive and not G.afterSaleOffer and rnd() < 0.55 then
                    G.afterSaleOffer = {
                        name = w.name or "那台机器", sell = w.sell or 0,
                        refund = math.floor((w.sell or 0) * 0.8), day = G.day,
                        mode = w.mode or "build",
                        portrait = w.portrait, custName = w.custName,
                    }
                    table.remove(G.warranty, i)
                    G.msg = "售后回访：" .. (w.name or "那台机器")
                        .. " 的客人说开不了机，约好明天再看。"
                    break
                end
                local refund = math.floor((w.sell or 0) * 0.8)
                table.remove(G.warranty, i)
                local paid = math.min(G.money, refund)
                -- 售后不把玩家赔到一分钱没有：至少留 50 币周转，避免彻底卡死
                if G.money - paid < 50 then paid = math.max(0, G.money - 50) end
                G.money = G.money - paid
                G.rep = math.max(0, G.rep - 1)
                G.led.afterSale = (G.led.afterSale or 0) + paid
                G.msg = "售后：" .. w.name .. " 出问题，赔给客人 " .. paid .. " 币"
                    .. (paid < refund and "（手头紧，先赔这么多）。" or "。")
                break
            end
        end
        local paidRent, rent, repaidDebt = chargeRent()
        if rent > paidRent then
            G.msg = "房租没凑齐，欠 " .. (rent - paidRent) .. " 币，先记在账上。"
        elseif (repaidDebt or 0) > 0 then
            if (G.rentDebt or 0) > 0 then
                G.msg = "顺手补还往日欠租 " .. repaidDebt .. " 币，还剩欠租 " .. G.rentDebt .. " 币。"
            else
                G.msg = "顺手把往日欠租 " .. repaidDebt .. " 币全结清了，无债一身轻！"
            end
        end
    end
    local l = G.led
    local net = (l.income or 0) - (l.buy or 0) - (l.parts or 0)
        - (l.tools or 0) - (l.shop or 0) - (l.ad or 0)
        - (l.afterSale or 0) - (l.rent or 0) + (l.event or 0)
    local after = G.money
    local kids = { header(), pageHead("收摊", "第 " .. G.day .. " 天，天黑了。把账对一对。") }

    kids[#kids + 1] = moneyRow("收进来的货", -l.buy, C.red)
    kids[#kids + 1] = moneyRow("零件钱", -l.parts, C.red)
    kids[#kids + 1] = moneyRow("卖出去的", l.income, C.green)
    if l.tools and l.tools > 0 then kids[#kids + 1] = moneyRow("扩店·工具", -l.tools, C.red) end
    if l.shop and l.shop > 0 then kids[#kids + 1] = moneyRow("店面升级", -l.shop, C.red) end
    if l.ad and l.ad > 0 then kids[#kids + 1] = moneyRow("发传单", -l.ad, C.red) end
    if l.afterSale and l.afterSale > 0 then kids[#kids + 1] = moneyRow("售后赔偿", -l.afterSale, C.red) end
    if l.rent and l.rent > 0 then kids[#kids + 1] = moneyRow("房租水电", -l.rent, C.red) end
    if (G.rentRepaidToday or 0) > 0 then
        kids[#kids + 1] = wrap("含自动补还往日欠租 " .. G.rentRepaidToday .. " 币"
            .. ((G.rentDebt or 0) > 0 and ("，剩余欠租 " .. G.rentDebt .. " 币。") or "，欠租已结清。"),
            20, C.green, CW, 2)
    elseif (G.rentDebt or 0) > 0 then
        kids[#kids + 1] = wrap("房租还差 " .. G.rentDebt .. " 币" .. "，先记在欠租账上。",
            20, C.warnInk, CW, 2)
    end
    if l.event and l.event ~= 0 then kids[#kids + 1] = moneyRow("杂项事件", l.event, l.event > 0 and C.green or C.red) end
    kids[#kids + 1] = moneyRow("今天", net, net >= 0 and C.green or C.red, true)

    local note
    if net >= 400 then
        note = "今天顺得像刚涂完新硅脂，数钱数到手软！"
    elseif net >= 0 then
        note = "没白跑腿，电费早饭全挣回来了，明天继续捡漏。"
    else
        note = "今天权当交学费了，明天去废品站狠狠翻回来！"
    end
    kids[#kids + 1] = row({ lbl("收摊后手上", 26, C.dim),
        lbl(math.max(after, 0) .. " 币", 34, C.gold) },
        { width = CW, padding = 16, backgroundColor = C.card2, borderRadius = 0, justify = "space-between" })
    kids[#kids + 1] = wrap(note, 20, C.dim, CW, 2)
    do
        -- 收摊时给明天定一条消息：第二天去对应那堆翻，出货率和成色真的会高一点
        if not G.rumor or (G.rumorFor or 0) ~= G.day + 1 then
            rollRumorFor(G.day + 1)
        end
        local tip = (G.rumor and G.rumor.text) or "明天电脑城可能有批好货，早点去。"
        local where = G.rumor and ({ bag = "蛇皮袋", basket = "蓝塑料筐", trike = "三轮车铁斗" })[G.rumor.pileKey]
        kids[#kids + 1] = UI.Panel { width = CW, padding = 12, gap = 4,
            backgroundColor = C.card, boxShadow = SHADOW_CARD, borderRadius = 0, borderWidth = 1, borderColor = C.edge,
            children = {
                lbl("明日进货小道消息" .. (where and (" · " .. where) or ""), 22, C.text),
                wrap(tip, 20, C.dim, CW - 28, 2),
            } }
    end

    kids[#kids + 1] = row({
        tutMark(btn("睡了，明儿再来", function()
            local prevDay = G.day
            G.day = G.day + 1
            G.tutorialDone = true
            G.marketFactors = {}
            G.trends = {}
            G.nightWarrantyDone = false
            G.ap = G.apMax
            G.openedToday = false
            G.benchItem = nil
            G.visitedMarketToday = false
            G.visitedUsedToday = false
            G.visitedYardToday = false
            G.marketChatDay = 0
            G.soldToday = 0
            G.usedOffers = nil
            G.usedOfferDay = 0
            G.frontGuest = nil
            G.yardSpots = nil
            G.yardVisitMachine = false
            G.led = { buy = 0, parts = 0, income = 0, tools = 0, ad = 0, shop = 0, afterSale = 0, rent = 0, event = 0 }
            G.rentPaid = false
            G.rentRepaidToday = 0
            G.tutorialDone = true
            G.coffeeToday = 0
            G.goal = newGoal()
            rollDailyEvent()
            -- 小道消息是昨晚收摊时定好的，这里不再重抽，保证“明日消息”真的对应今天
            G.adsToday = false
            G.confirmClear = false
            G.place = "yard"
            G.msg = "第 " .. G.day .. " 天。" .. (G.dailyEvent and (G.dailyEvent.name .. "。") or "先出门收货。")
            G.daybreakFrom = prevDay
            G.daybreakTo = G.day
            G.daybreakEvent = G.dailyEvent and G.dailyEvent.name or ""
            G.daybreakAnimated = false
            G.screen = "daybreak"
            -- 过夜是最关键的一次状态跃迁：立刻落盘并推云端，别等节流窗口
            savePending = false
            pcall(saveGame)
            render()
        end, "primary", CW, 100, 26)) }, { width = CW })

    kids[#kids + 1] = wrap(G.msg, 22, C.dim, CW, 2)
    return root(kids, SHOP_BG)
end

-- 帧驱动：和 UI.Init 一样，用挂在 Node 上的脚本对象接 Update
local animNode, animSO = nil, nil
local function ensureAnimTick()
    if animSO then return end
    animNode = Node()
    animSO = animNode:CreateScriptObject("LuaScriptObject")
    animSO:SubscribeToEvent("Update", function(self, eventType, eventData)
        local dt = eventData["TimeStep"]:GetFloat()
        if not dt or dt <= 0 then return end
        if dt > 0.1 then dt = 0.1 end
        NOW = NOW + dt
        if G.pendingRender then
            G.pendingRender = false
            render()
            return
        end
        for i = #AFTER, 1, -1 do
            if NOW >= AFTER[i].at then
                local fn = AFTER[i].fn
                table.remove(AFTER, i)
                pcall(fn)
            end
        end
        -- 落盘节流：交互里只置脏标记，这里合并写盘，别每点一下就整档写一遍
        if savePending and (NOW - lastSaveAt) >= 1.5 then
            savePending = false
            pcall(saveGame)
        end
        -- 纯单机：不再做云端同步
    end)
end

function render()
    checkShopLevelUp()
    -- 旧版《破烂王》点位/看货/砍价/老前台流程已下线，统一走新版前台 + 拆修 + 组装
    if G.screen == "stock" then r = screenStock()
    elseif G.screen == "shop" then r = screenShop()
    elseif G.screen == "menu" then r = screenMenu()
    elseif G.screen == "profile" then r = screenProfile()
    elseif G.screen == "display" then r = screenDisplay()
    elseif G.screen == "tools" then r = screenTools()
    elseif G.screen == "daybreak" then r = screenDaybreak()
    elseif G.screen == "night" then r = screenNight()
    elseif G.screen == "svc_pick" then r = screenSvcPick()
    elseif G.screen == "assemble" then r = screenAssemble()
    elseif G.screen == "pickpart" then r = screenPickPart()
    elseif G.screen == "market_parts" then r = screenMarketParts()
    elseif G.screen == "yang_parts" then r = screenYangParts()
    elseif G.screen == "source" then r = screenSource()
    elseif G.screen == "used_parts" then r = screenUsedParts()
    elseif G.screen == "scrap_parts" then r = screenScrapParts()
    elseif G.screen == "workbench" then r = screenWorkbench()
    elseif G.screen == "part_bench" then r = screenPartBench()
    elseif G.screen == "deliver" then r = screenDeliver()
    else r = screenShop() end
    applyTutLock(r)
    UI.SetRoot(r, true)
    local bgm = "bgm_shop"
    if G.screen == "scrap_parts" then bgm = "bgm_yard"
    elseif G.screen == "workbench" or G.screen == "part_bench" then bgm = "bgm_bench" end
    pcall(playBgm, bgm)
    requestSave()
end

function Start()
    graphics.windowTitle = "垃圾佬的装机日常"
    UI.Init({ fonts = {
            { family = "sans", weights = {
                normal = "Fonts/FusionPixel-12px-Prop-zh_hans.ttf",
                bold = "Fonts/FusionPixel-12px-Prop-zh_hans-Bold.ttf",
            } },
            { family = "mono", weights = {
                normal = "Fonts/FusionPixel-12px-Mono-zh_hans.ttf",
            } },
        },
        scale = UI.Scale.DESIGN_SHORT_SIDE(1080) })
    ensureAnimTick()
    -- 按实际窗口反算设计区（短边恒为 1080），这样各种手机/预览窗口都能整屏装下
    local sc = UI.GetScale() or 1
    if sc > 0 then
        W = graphics.width / sc
        H = graphics.height / sc
        CW = W - PAD * 2
    end
    print("[垃圾佬] window " .. graphics.width .. "x" .. graphics.height .. " scale " .. tostring(sc) .. " design " .. math.floor(W) .. "x" .. math.floor(H))
    local loaded, why = loadGame()
    if loaded then
        print("[垃圾佬] 读档成功 day=" .. G.day .. " money=" .. G.money)
    else
        print("[垃圾佬] 没读到存档(" .. tostring(why) .. ")，新开一局")
        G.place = "yard"
        rollRumor()
        G.goal = newGoal()
        if why == "bad" then G.msg = "上次的存档读不出来，给你重开了。坏档留在 save.json.bad。" end
    end
    if not G.starterGiven then giveStarter() end
    -- 开局不再叠早鸟体力：干净 4 点，第 1 天账才能刚好算到 500
    G.birdToday = false
    render()
    -- 预加载列表必须和 playSfx 里真正用到的名字一致，否则首次触发才现场加载、白卡一帧
    local sfxPreload = { "ui_click", "list", "haggle_cut", "deal", "refuse",
        "dig", "empty", "repair_ok", "repair_fail", "door_bell",
        "screw", "pry", "power" }
    for _, n in ipairs(sfxPreload) do playSfx(n, 1, 0) end
    print("[垃圾佬] 音效载入 " .. sfxCount() .. "/" .. #sfxPreload)
    print("lajilao v08")
end

function Stop()
    -- 退出时兜一次：节流窗口里还没落盘的进度
    pcall(saveGame)
    UI.Shutdown()
end
