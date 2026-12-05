-- 垃圾佬的装机日常 · PC 散件总表（2012~2026 定稿版）
-- 规模：主表 108 件 + 洋垃圾 15 件 = 123 件，其中传奇 13 件。
-- 阵营：蓝芯 / 红农 / 绿皮 / 洋大船 / 寨厂（全部为防版权虚构名）
-- 字段：
--   slot         槽位 cpu / mb / ram / gpu / hdd / psu
--   name         游戏内型号
--   era          T0~T4 / yang
--   channel      used_only 只进二手与废品站 / mid 中档新 / hi 高档新 / yang 洋垃圾
--   year         代表年份
--   tier         跑分档位 1 入门 / 2 主流 / 3 进阶 / 4 旗舰
--   platform     CPU/主板必须一致；显卡/硬盘填接口，电源填 ATX
--   mem          内存代次：DDR3 / DDR3_ECC / DDR4 / DDR4_ECC / DDR5
--   tdp          典型功耗（电源写 watt 额定瓦数）
--   price        参考新价（奸商估值锚点，不代表柜台一定卖）
--   used         二手 / 洋垃圾实价（保值率已按阵营差异写死）
--   noIgpu       无核显 CPU
--   noDisplayOut 无视频输出矿卡（P106 / P104）
--   legend       传奇件
--   lore         传奇一句话梗
local HARDWARE = {
  pc = {
    -- ===== T0（2012~2014 淘汰底仓 · 21 件）渠道：二手店 & 废品站 =====
    cpu = {
      { slot = "cpu", name = "蓝芯 4代 四核 3.2G", era = "T0", channel = "used_only", year = 2013, tier = 1, platform = "LGA1150", mem = "DDR3", tdp = 84, price = 160, used = 95 },
      { slot = "cpu", name = "蓝芯 4代 四核八线 4.0G", era = "T0", channel = "used_only", year = 2014, tier = 2, platform = "LGA1150", mem = "DDR3", tdp = 88, price = 240, used = 165, legend = true, lore = "DDR3 末代超频神U，「再战三年」口头禅本人" },
      { slot = "cpu", name = "红农 F1 六核 3.5G", era = "T0", channel = "used_only", year = 2012, tier = 1, platform = "AM3+", mem = "DDR3", tdp = 95, price = 150, used = 65, noIgpu = true },
    },
    mb = {
      { slot = "mb", name = "蓝芯 H81 小板 DDR3", era = "T0", channel = "used_only", year = 2013, tier = 1, platform = "LGA1150", mem = "DDR3", tdp = 35, price = 90, used = 50 },
      { slot = "mb", name = "蓝芯 B85 大板 DDR3", era = "T0", channel = "used_only", year = 2013, tier = 2, platform = "LGA1150", mem = "DDR3", tdp = 42, price = 120, used = 70 },
      { slot = "mb", name = "蓝芯 Z97 大板 DDR3", era = "T0", channel = "used_only", year = 2014, tier = 3, platform = "LGA1150", mem = "DDR3", tdp = 45, price = 190, used = 115 },
      { slot = "mb", name = "红农 970 大板 DDR3", era = "T0", channel = "used_only", year = 2012, tier = 1, platform = "AM3+", mem = "DDR3", tdp = 45, price = 120, used = 55 },
    },
    ram = {
      { slot = "ram", name = "蓝芯 DDR3 4G 1600", era = "T0", channel = "used_only", year = 2013, tier = 1, mem = "DDR3", tdp = 3, price = 40, used = 20 },
      { slot = "ram", name = "蓝芯 DDR3 8G 1600", era = "T0", channel = "used_only", year = 2013, tier = 2, mem = "DDR3", tdp = 4, price = 75, used = 38 },
      { slot = "ram", name = "绿皮 DDR3 8G 1600 灯条", era = "T0", channel = "used_only", year = 2013, tier = 2, mem = "DDR3", tdp = 4, price = 90, used = 46 },
    },
    gpu = {
      { slot = "gpu", name = "绿皮 GT-650 1G", era = "T0", channel = "used_only", year = 2012, tier = 1, platform = "PCIe 3.0", tdp = 64, price = 100, used = 50 },
      { slot = "gpu", name = "绿皮 GT-750Ti 2G", era = "T0", channel = "used_only", year = 2014, tier = 2, platform = "PCIe 3.0", tdp = 60, price = 160, used = 95, legend = true, lore = "免外接供电亮机神卡，网吧与二手界的永久钉子户" },
      { slot = "gpu", name = "红农 RX-270 2G", era = "T0", channel = "used_only", year = 2013, tier = 1, platform = "PCIe 3.0", tdp = 150, price = 160, used = 70 },
      { slot = "gpu", name = "红农 RX-280X 3G", era = "T0", channel = "used_only", year = 2013, tier = 2, platform = "PCIe 3.0", tdp = 250, price = 240, used = 105 },
    },
    hdd = {
      { slot = "hdd", name = "绿皮 500G 机械盘", era = "T0", channel = "used_only", year = 2012, tier = 1, platform = "SATA3", tdp = 6, price = 55, used = 28 },
      { slot = "hdd", name = "蓝芯 120G SATA 固态", era = "T0", channel = "used_only", year = 2013, tier = 1, platform = "SATA3", tdp = 3, price = 65, used = 33 },
      { slot = "hdd", name = "绿皮 1T 机械盘", era = "T0", channel = "used_only", year = 2013, tier = 2, platform = "SATA3", tdp = 7, price = 90, used = 45 },
      { slot = "hdd", name = "蓝芯 240G SATA 固态", era = "T0", channel = "used_only", year = 2014, tier = 2, platform = "SATA3", tdp = 3, price = 105, used = 55 },
    },
    psu = {
      { slot = "psu", name = "红农 额定 350W 白牌", era = "T0", channel = "used_only", year = 2013, tier = 1, platform = "ATX", watt = 350, tdp = 0, price = 70, used = 35 },
      { slot = "psu", name = "蓝芯 额定 450W 铜牌", era = "T0", channel = "used_only", year = 2013, tier = 2, platform = "ATX", watt = 450, tdp = 0, price = 100, used = 52 },
      { slot = "psu", name = "蓝芯 额定 550W 金牌", era = "T0", channel = "used_only", year = 2014, tier = 3, platform = "ATX", watt = 550, tdp = 0, price = 160, used = 85 },
    },

  },
}

-- 为防止表头遗漏，下面按时代/渠道补全；全部平铺进对应槽位数组。
local function add(slot, list)
  local bucket = HARDWARE.pc[slot]
  for _, hw in ipairs(list) do
    hw.slot = slot
    bucket[#bucket + 1] = hw
  end
end

-- ---------- T1 高档新 ----------
add("cpu", {
  { name = "蓝芯 7代 四核八线 4.2G", era = "T1", channel = "hi", year = 2017, tier = 3, platform = "LGA1151", mem = "DDR4", tdp = 91, price = 420, used = 285 },
  { name = "红农 M4 八核 3.6G", era = "T1", channel = "hi", year = 2017, tier = 3, platform = "AM4", mem = "DDR4", tdp = 95, price = 400, used = 180, noIgpu = true },
})
add("mb", {
  { name = "蓝芯 Z270 大板 DDR4", era = "T1", channel = "hi", year = 2017, tier = 3, platform = "LGA1151", mem = "DDR4", tdp = 50, price = 280, used = 175 },
  { name = "红农 X370 大板 DDR4", era = "T1", channel = "hi", year = 2017, tier = 3, platform = "AM4", mem = "DDR4", tdp = 50, price = 270, used = 125 },
})
add("ram", {
  { name = "蓝芯 DDR4 16G 3200 特挑", era = "T1", channel = "hi", year = 2017, tier = 3, mem = "DDR4", tdp = 5, price = 180, used = 95 },
  { name = "绿皮 DDR4 16G 3600 灯条", era = "T1", channel = "hi", year = 2017, tier = 3, mem = "DDR4", tdp = 5, price = 210, used = 110 },
})
add("gpu", {
  { name = "绿皮 GT-1080 8G", era = "T1", channel = "hi", year = 2016, tier = 4, platform = "PCIe 3.0", tdp = 180, price = 620, used = 350 },
  { name = "绿皮 GT-1080Ti 11G", era = "T1", channel = "hi", year = 2017, tier = 4, platform = "PCIe 3.0", tdp = 250, price = 780, used = 500, legend = true, lore = "「卡皇钉子户」，四年坚挺不降价的理财产品" },
})
add("hdd", {
  { name = "蓝芯 960PRO 1T 固态", era = "T1", channel = "hi", year = 2017, tier = 4, platform = "M.2 NVMe", tdp = 6, price = 260, used = 135 },
  { name = "蓝芯 900P 480G 傲腾", era = "T1", channel = "hi", year = 2017, tier = 4, platform = "PCIe 信仰盘", tdp = 14, price = 340, used = 185, legend = true, lore = "4K 随机读写怪，「开机秒进桌面」的信仰盘" },
})
add("psu", {
  { name = "蓝芯 额定 850W 白金", era = "T1", channel = "hi", year = 2017, tier = 4, platform = "ATX", watt = 850, tdp = 0, price = 280, used = 150 },
  { name = "红农 额定 1000W 钛金", era = "T1", channel = "hi", year = 2017, tier = 4, platform = "ATX", watt = 1000, tdp = 0, price = 380, used = 195 },
})

-- ---------- T1 中档新 ----------
add("cpu", {
  { name = "蓝芯 7代 四核四线 3.8G", era = "T1", channel = "mid", year = 2017, tier = 2, platform = "LGA1151", mem = "DDR4", tdp = 91, price = 260, used = 160 },
  { name = "红农 M4 六核 3.2G", era = "T1", channel = "mid", year = 2017, tier = 2, platform = "AM4", mem = "DDR4", tdp = 65, price = 230, used = 105, noIgpu = true },
})
add("mb", {
  { name = "蓝芯 B250 小板 DDR4", era = "T1", channel = "mid", year = 2017, tier = 2, platform = "LGA1151", mem = "DDR4", tdp = 40, price = 150, used = 90 },
  { name = "红农 B350 小板 DDR4", era = "T1", channel = "mid", year = 2017, tier = 2, platform = "AM4", mem = "DDR4", tdp = 42, price = 160, used = 75 },
})
add("ram", {
  { name = "蓝芯 DDR4 8G 2400", era = "T1", channel = "mid", year = 2016, tier = 2, mem = "DDR4", tdp = 4, price = 80, used = 42 },
  { name = "绿皮 DDR4 16G 2400", era = "T1", channel = "mid", year = 2016, tier = 2, mem = "DDR4", tdp = 5, price = 130, used = 68 },
})
add("gpu", {
  { name = "绿皮 GT-1060 6G", era = "T1", channel = "mid", year = 2016, tier = 2, platform = "PCIe 3.0", tdp = 120, price = 420, used = 245, legend = true, lore = "网吧绝对主力，「6G 才是真 1060」" },
  { name = "红农 RX-580 8G 满血", era = "T1", channel = "mid", year = 2017, tier = 2, platform = "PCIe 3.0", tdp = 185, price = 360, used = 145, legend = true, lore = "「满血矿战神」，矿难后二手价格跳水铺满市场" },
})
add("hdd", {
  { name = "蓝芯 256G NVMe 固态", era = "T1", channel = "mid", year = 2016, tier = 2, platform = "M.2 NVMe", tdp = 4, price = 130, used = 65 },
})
add("psu", {
  { name = "绿皮 额定 550W 金牌", era = "T1", channel = "mid", year = 2016, tier = 2, platform = "ATX", watt = 550, tdp = 0, price = 150, used = 78 },
})

-- ---------- T2 高档新 ----------
add("cpu", {
  { name = "红农 M4 十六核 3.5G", era = "T2", channel = "hi", year = 2019, tier = 4, platform = "AM4", mem = "DDR4", tdp = 105, price = 1100, used = 495, noIgpu = true },
  { name = "蓝芯 10代 十核 3.7G", era = "T2", channel = "hi", year = 2020, tier = 4, platform = "LGA1200", mem = "DDR4", tdp = 125, price = 1050, used = 650 },
})
add("mb", {
  { name = "红农 X570 大板 DDR4", era = "T2", channel = "hi", year = 2019, tier = 4, platform = "AM4", mem = "DDR4", tdp = 55, price = 550, used = 260 },
  { name = "蓝芯 Z490 大板 DDR4", era = "T2", channel = "hi", year = 2020, tier = 4, platform = "LGA1200", mem = "DDR4", tdp = 55, price = 520, used = 310 },
})
add("ram", {
  { name = "绿皮 DDR4 32G 3600", era = "T2", channel = "hi", year = 2019, tier = 4, mem = "DDR4", tdp = 6, price = 380, used = 195 },
  { name = "绿皮 DDR4 32G 4000", era = "T2", channel = "hi", year = 2020, tier = 4, mem = "DDR4", tdp = 6, price = 460, used = 240 },
})
add("gpu", {
  { name = "绿皮 RT-3090 24G", era = "T2", channel = "hi", year = 2020, tier = 4, platform = "PCIe 4.0", tdp = 350, price = 2200, used = 920, legend = true, lore = "24G 显存矿潮神兽，矿难后二手半价大跳水" },
  { name = "红农 RX-6900XT 16G", era = "T2", channel = "hi", year = 2020, tier = 4, platform = "PCIe 4.0", tdp = 300, price = 1750, used = 790 },
})
add("hdd", {
  { name = "蓝芯 2T NVMe PCIe4", era = "T2", channel = "hi", year = 2019, tier = 4, platform = "M.2 PCIe4", tdp = 8, price = 480, used = 245 },
  { name = "蓝芯 1T NVMe PCIe4", era = "T2", channel = "hi", year = 2019, tier = 3, platform = "M.2 PCIe4", tdp = 7, price = 300, used = 155 },
})
add("psu", {
  { name = "蓝芯 额定 850W 金牌", era = "T2", channel = "hi", year = 2019, tier = 4, platform = "ATX", watt = 850, tdp = 0, price = 360, used = 190 },
  { name = "绿皮 额定 1000W 白金", era = "T2", channel = "hi", year = 2020, tier = 4, platform = "ATX", watt = 1000, tdp = 0, price = 500, used = 260 },
})

-- ---------- T2 中档新 ----------
add("cpu", {
  { name = "红农 M4 六核 3.6G", era = "T2", channel = "mid", year = 2019, tier = 2, platform = "AM4", mem = "DDR4", tdp = 65, price = 420, used = 195, noIgpu = true },
  { name = "蓝芯 10代 六核 2.9G", era = "T2", channel = "mid", year = 2020, tier = 2, platform = "LGA1200", mem = "DDR4", tdp = 65, price = 400, used = 245, noIgpu = true },
})
add("mb", {
  { name = "红农 B450 大板 DDR4", era = "T2", channel = "mid", year = 2019, tier = 2, platform = "AM4", mem = "DDR4", tdp = 42, price = 240, used = 115 },
  { name = "蓝芯 B460 小板 DDR4", era = "T2", channel = "mid", year = 2020, tier = 2, platform = "LGA1200", mem = "DDR4", tdp = 42, price = 260, used = 155 },
})
add("ram", {
  { name = "蓝芯 DDR4 16G 3200", era = "T2", channel = "mid", year = 2019, tier = 2, mem = "DDR4", tdp = 5, price = 180, used = 92 },
  { name = "红农 DDR4 16G 2666", era = "T2", channel = "mid", year = 2019, tier = 2, mem = "DDR4", tdp = 5, price = 150, used = 72 },
})
add("gpu", {
  { name = "绿皮 GT-1660S 6G", era = "T2", channel = "mid", year = 2019, tier = 2, platform = "PCIe 3.0", tdp = 125, price = 680, used = 360 },
  { name = "绿皮 RT-2060 6G", era = "T2", channel = "mid", year = 2019, tier = 2, platform = "PCIe 3.0", tdp = 160, price = 800, used = 420 },
})
add("hdd", {
  { name = "红农 1T NVMe PCIe3", era = "T2", channel = "mid", year = 2019, tier = 2, platform = "M.2 PCIe3", tdp = 6, price = 240, used = 115 },
})
add("psu", {
  { name = "红农 额定 600W 金牌", era = "T2", channel = "mid", year = 2019, tier = 2, platform = "ATX", watt = 600, tdp = 0, price = 220, used = 110 },
})

-- ---------- T3 高档新 ----------
add("cpu", {
  { name = "红农 M5 十六核 4.2G X3D", era = "T3", channel = "hi", year = 2023, tier = 4, platform = "AM5", mem = "DDR5", tdp = 120, price = 2200, used = 1400, legend = true, lore = "3D 缓存「游戏神U」，罕见不掉价的 AU 硬通货" },
  { name = "蓝芯 13代 二十四核 3.0G", era = "T3", channel = "hi", year = 2022, tier = 4, platform = "LGA1700", mem = "DDR5", tdp = 125, price = 2050, used = 1200 },
})
add("mb", {
  { name = "红农 X670E 大板 DDR5", era = "T3", channel = "hi", year = 2022, tier = 4, platform = "AM5", mem = "DDR5", tdp = 60, price = 1150, used = 550 },
  { name = "蓝芯 Z790 大板 DDR5", era = "T3", channel = "hi", year = 2022, tier = 4, platform = "LGA1700", mem = "DDR5", tdp = 60, price = 1100, used = 650 },
})
add("ram", {
  { name = "绿皮 DDR5 32G 6000", era = "T3", channel = "hi", year = 2022, tier = 4, mem = "DDR5", tdp = 8, price = 680, used = 350 },
  { name = "绿皮 DDR5 32G 7200", era = "T3", channel = "hi", year = 2022, tier = 4, mem = "DDR5", tdp = 8, price = 860, used = 440 },
})
add("gpu", {
  { name = "绿皮 RT-4090 24G", era = "T3", channel = "hi", year = 2022, tier = 4, platform = "PCIe 4.0", tdp = 450, price = 4600, used = 2900 },
  { name = "红农 RX-7900XTX 24G", era = "T3", channel = "hi", year = 2022, tier = 4, platform = "PCIe 4.0", tdp = 355, price = 3500, used = 1650 },
})
add("hdd", {
  { name = "蓝芯 2T NVMe PCIe5", era = "T3", channel = "hi", year = 2023, tier = 4, platform = "M.2 PCIe5", tdp = 10, price = 780, used = 400 },
  { name = "蓝芯 2T NVMe PCIe4 990PRO", era = "T3", channel = "hi", year = 2022, tier = 3, platform = "M.2 PCIe4", tdp = 8, price = 560, used = 290 },
})
add("psu", {
  { name = "绿皮 额定 1000W 金牌 ATX3.0", era = "T3", channel = "hi", year = 2022, tier = 4, platform = "ATX", watt = 1000, tdp = 0, price = 750, used = 390 },
  { name = "蓝芯 额定 1300W 白金 ATX3.0", era = "T3", channel = "hi", year = 2023, tier = 4, platform = "ATX", watt = 1300, tdp = 0, price = 1100, used = 580 },
})

-- ---------- T3 中档新 ----------
add("cpu", {
  { name = "红农 M5 六核 3.8G", era = "T3", channel = "mid", year = 2023, tier = 3, platform = "AM5", mem = "DDR5", tdp = 65, price = 850, used = 410 },
  { name = "蓝芯 13代 十四核 3.5G", era = "T3", channel = "mid", year = 2022, tier = 3, platform = "LGA1700", mem = "DDR4", tdp = 125, price = 980, used = 600 },
})
add("mb", {
  { name = "红农 B650 小板 DDR5", era = "T3", channel = "mid", year = 2022, tier = 3, platform = "AM5", mem = "DDR5", tdp = 45, price = 620, used = 300 },
  { name = "蓝芯 B660 小板 DDR4", era = "T3", channel = "mid", year = 2022, tier = 2, platform = "LGA1700", mem = "DDR4", tdp = 45, price = 520, used = 310 },
})
add("ram", {
  { name = "蓝芯 DDR5 16G 5600", era = "T3", channel = "mid", year = 2022, tier = 3, mem = "DDR5", tdp = 7, price = 320, used = 165 },
  { name = "红农 DDR4 16G 3600", era = "T3", channel = "mid", year = 2022, tier = 2, mem = "DDR4", tdp = 5, price = 220, used = 105 },
})
add("gpu", {
  { name = "绿皮 RT-4060 8G", era = "T3", channel = "mid", year = 2023, tier = 3, platform = "PCIe 4.0", tdp = 115, price = 1600, used = 850 },
  { name = "红农 RX-7600 8G", era = "T3", channel = "mid", year = 2023, tier = 3, platform = "PCIe 4.0", tdp = 165, price = 1380, used = 640 },
})
add("hdd", {
  { name = "绿皮 1T NVMe PCIe4", era = "T3", channel = "mid", year = 2022, tier = 2, platform = "M.2 PCIe4", tdp = 6, price = 360, used = 185 },
})
add("psu", {
  { name = "绿皮 额定 750W 金牌", era = "T3", channel = "mid", year = 2022, tier = 3, platform = "ATX", watt = 750, tdp = 0, price = 450, used = 230 },
})

-- ---------- T4 高档新 ----------
add("cpu", {
  { name = "红农 M5 十六核 4.3G X3D 双缓存", era = "T4", channel = "hi", year = 2026, tier = 4, platform = "AM5", mem = "DDR5", tdp = 200, price = 3400, used = 2200, legend = true, lore = "2026 双 3D 缓存新皇，「一颗顶一套」" },
  { name = "蓝芯 U9 二十四核 3.4G", era = "T4", channel = "hi", year = 2025, tier = 4, platform = "LGA1851", mem = "DDR5", tdp = 125, price = 2900, used = 1750 },
})
add("mb", {
  { name = "红农 X870E 大板 DDR5", era = "T4", channel = "hi", year = 2025, tier = 4, platform = "AM5", mem = "DDR5", tdp = 65, price = 1700, used = 850 },
  { name = "蓝芯 Z890 大板 DDR5", era = "T4", channel = "hi", year = 2025, tier = 4, platform = "LGA1851", mem = "DDR5", tdp = 65, price = 1600, used = 960 },
})
add("ram", {
  { name = "蓝芯 DDR5 32G 6400 C32", era = "T4", channel = "hi", year = 2025, tier = 4, mem = "DDR5", tdp = 8, price = 900, used = 460 },
  { name = "绿皮 DDR5 64G 6400 灯条", era = "T4", channel = "hi", year = 2025, tier = 4, mem = "DDR5", tdp = 10, price = 1450, used = 750 },
})
add("gpu", {
  { name = "绿皮 RT-5090 32G", era = "T4", channel = "hi", year = 2025, tier = 4, platform = "PCIe 5.0", tdp = 575, price = 7200, used = 4600, legend = true, lore = "575W 买卡送电暖器，2025 当代卡皇" },
  { name = "红农 RX-9070XT 16G", era = "T4", channel = "hi", year = 2025, tier = 4, platform = "PCIe 5.0", tdp = 304, price = 4200, used = 2000 },
})
add("hdd", {
  { name = "蓝芯 9100PRO 4T PCIe5", era = "T4", channel = "hi", year = 2025, tier = 4, platform = "M.2 PCIe5", tdp = 10, price = 1600, used = 820 },
  { name = "绿皮 SN8100 2T PCIe5", era = "T4", channel = "hi", year = 2025, tier = 4, platform = "M.2 PCIe5", tdp = 9, price = 950, used = 490 },
})
add("psu", {
  { name = "绿皮 额定 1200W 钛金 ATX3.1", era = "T4", channel = "hi", year = 2025, tier = 4, platform = "ATX", watt = 1200, tdp = 0, price = 1300, used = 680 },
  { name = "红农 额定 1600W 钛金 ATX3.1", era = "T4", channel = "hi", year = 2025, tier = 4, platform = "ATX", watt = 1600, tdp = 0, price = 1800, used = 920 },
})

-- ---------- T4 中档新 ----------
add("cpu", {
  { name = "红农 M5 六核 3.9G", era = "T4", channel = "mid", year = 2025, tier = 3, platform = "AM5", mem = "DDR5", tdp = 65, price = 1350, used = 650 },
  { name = "蓝芯 U5 十核 3.0G", era = "T4", channel = "mid", year = 2025, tier = 3, platform = "LGA1851", mem = "DDR5", tdp = 65, price = 1250, used = 760, noIgpu = true },
})
add("mb", {
  { name = "红农 B850 小板 DDR5", era = "T4", channel = "mid", year = 2025, tier = 3, platform = "AM5", mem = "DDR5", tdp = 45, price = 950, used = 460 },
  { name = "蓝芯 B860 小板 DDR5", era = "T4", channel = "mid", year = 2025, tier = 3, platform = "LGA1851", mem = "DDR5", tdp = 45, price = 900, used = 540 },
})
add("ram", {
  { name = "蓝芯 DDR5 32G 6000 C30", era = "T4", channel = "mid", year = 2025, tier = 3, mem = "DDR5", tdp = 8, price = 780, used = 400 },
})
add("gpu", {
  { name = "绿皮 RT-5060Ti 16G", era = "T4", channel = "mid", year = 2025, tier = 3, platform = "PCIe 5.0", tdp = 180, price = 2850, used = 1500 },
  { name = "红农 RX-9060XT 16G", era = "T4", channel = "mid", year = 2025, tier = 3, platform = "PCIe 5.0", tdp = 160, price = 2550, used = 1200 },
})
add("hdd", {
  { name = "绿皮 SN5100 2T PCIe4", era = "T4", channel = "mid", year = 2025, tier = 2, platform = "M.2 PCIe4", tdp = 7, price = 760, used = 380 },
})
add("psu", {
  { name = "蓝芯 额定 650W 金牌 ATX3.1", era = "T4", channel = "mid", year = 2025, tier = 2, platform = "ATX", watt = 650, tdp = 0, price = 520, used = 270 },
})

-- ---------- 洋垃圾 15 件 ----------
add("cpu", {
  { name = "洋大船 E3 四核八线 3.5G", era = "yang", channel = "yang", year = 2013, tier = 2, platform = "LGA1150", mem = "DDR3", tdp = 80, price = 180, used = 75, noIgpu = true, legend = true, lore = "「i5 的钱买 i7 的体验」，贴吧神教入门砖" },
  { name = "洋大船 E5 十核 2.8G", era = "yang", channel = "yang", year = 2013, tier = 3, platform = "LGA2011", mem = "DDR3_ECC", tdp = 115, price = 300, used = 90, noIgpu = true },
  { name = "洋大船 E5 十二核 2.5G", era = "yang", channel = "yang", year = 2014, tier = 3, platform = "LGA2011-3", mem = "DDR4_ECC", tdp = 120, price = 380, used = 110, noIgpu = true },
  { name = "洋大船 E5 十八核 2.3G", era = "yang", channel = "yang", year = 2014, tier = 4, platform = "LGA2011-3", mem = "DDR4_ECC", tdp = 145, price = 750, used = 240, noIgpu = true, legend = true, lore = "「E5 神教大雕」，十八核跑分炸裂、电表倒转" },
  { name = "洋大船 EPYC 三十二核 2.0G", era = "yang", channel = "yang", year = 2017, tier = 4, platform = "SP3", mem = "DDR4_ECC", tdp = 180, price = 1300, used = 400, noIgpu = true },
})
add("mb", {
  { name = "寨厂 X79 大板 DDR3", era = "yang", channel = "yang", year = 2013, tier = 2, platform = "LGA2011", mem = "DDR3_ECC", tdp = 40, price = 220, used = 105 },
  { name = "寨厂 X99 大板 DDR4", era = "yang", channel = "yang", year = 2014, tier = 3, platform = "LGA2011-3", mem = "DDR4_ECC", tdp = 45, price = 380, used = 195 },
  { name = "洋大船 SP3 工作站板", era = "yang", channel = "yang", year = 2017, tier = 4, platform = "SP3", mem = "DDR4_ECC", tdp = 55, price = 950, used = 480 },
})
add("ram", {
  { name = "洋大船 ECC DDR3 16G", era = "yang", channel = "yang", year = 2013, tier = 2, mem = "DDR3_ECC", tdp = 8, price = 130, used = 50 },
  { name = "洋大船 ECC DDR4 16G", era = "yang", channel = "yang", year = 2015, tier = 3, mem = "DDR4_ECC", tdp = 8, price = 220, used = 85 },
  { name = "洋大船 ECC DDR4 32G", era = "yang", channel = "yang", year = 2015, tier = 4, mem = "DDR4_ECC", tdp = 9, price = 380, used = 150 },
})
add("gpu", {
  { name = "寨厂 P106 6G 矿卡", era = "yang", channel = "yang", year = 2017, tier = 2, platform = "PCIe 3.0", tdp = 120, price = 320, used = 105, noDisplayOut = true, legend = true, lore = "便宜到离谱但没视频接口，逼着核显当工具人" },
  { name = "寨厂 P104 8G 矿卡", era = "yang", channel = "yang", year = 2017, tier = 3, platform = "PCIe 3.0", tdp = 180, price = 420, used = 140, noDisplayOut = true },
})
add("hdd", {
  { name = "洋大船 4T 企业拆机盘", era = "yang", channel = "yang", year = 2016, tier = 2, platform = "SATA3", tdp = 9, price = 300, used = 140 },
})
add("psu", {
  { name = "洋大船 额定 1200W 矿电", era = "yang", channel = "yang", year = 2017, tier = 3, platform = "ATX", watt = 1200, tdp = 0, price = 350, used = 95 },
})

-- 统一补齐字段，保证每条配件结构一致
for _, list in pairs(HARDWARE.pc) do
  for _, hw in ipairs(list) do
    if hw.noIgpu == nil then hw.noIgpu = false end
    if hw.noDisplayOut == nil then hw.noDisplayOut = false end
    if hw.legend == nil then hw.legend = false end
    if hw.lore == nil then hw.lore = "" end
    if hw.tdp == nil then hw.tdp = 0 end
    if hw.watt == nil then hw.watt = 0 end
    if hw.slot == "ram" and hw.platform == nil then hw.platform = "DIMM" end
  end
end

return HARDWARE
