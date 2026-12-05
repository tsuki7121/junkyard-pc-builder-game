-- 拆机台数据：PC 6 个部件（CPU/主板/内存/显卡/硬盘/电源）
-- x/y 是部件标记在内部图上的归一化坐标（左上 0,0 / 右下 1,1）
-- fault 类型见 main.lua 的 FAULTS：bulge 鼓包 / burnt 烧黑 / cut 断线 / worn 磨损 / oxid 氧化
return {
    pc = {
        name = "台式主机",
        steps = { "拧侧板螺丝", "抽侧板", "拔线抽件" },
        parts = {
            { key = "cpu", name = "CPU",    x = 0.30, y = 0.30, price = 450, faults = { "burnt", "oxid" } },
            { key = "mb",  name = "主板",   x = 0.50, y = 0.30, price = 320, faults = { "burnt", "bulge" } },
            { key = "ram", name = "内存条", x = 0.68, y = 0.30, price = 120, faults = { "oxid", "cut" } },
            { key = "gpu", name = "显卡",   x = 0.34, y = 0.70, price = 450, faults = { "cut", "burnt", "worn" } },
            { key = "hdd", name = "硬盘",   x = 0.60, y = 0.70, price = 160, faults = { "worn", "cut" } },
            { key = "psu", name = "电源",   x = 0.80, y = 0.26, price = 180, faults = { "bulge", "burnt" } },
        },
    },
}
