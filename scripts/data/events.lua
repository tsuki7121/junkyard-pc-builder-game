-- 垃圾佬的装机日常 · 每日随机事件
-- 纯数据表，不含逻辑。数组顺序无关，抽取时按 weight 加权。
--
-- 字段：
--   key           唯一 id，snake_case
--   name          事件名，界面上一行放得下
--   desc          旁白口吻，1–2 句，两行内
--   weight        加权抽签权重，正整数，越大越常见
--   minDay        最早出现天数（含当天）
--   tag           "good" / "bad" / "neutral"，只影响提示颜色，不影响结算
--   money         一次性收支，正数进、负数出
--   rep           信誉增减
--   ap            行动点增减
--   customerBonus 当天客人出价倍率加成，0.10 = 客人多出 10%
--   marketFactor  当天市场进货价倍率，0.92 = 便宜 8%，1.06 = 贵 6%
--   stockKind     送/收一台的品类：只保留 pc
--   stockPrice    有值=花钱收（从钱里扣），不写=白送
--
-- 约定：同一天只抽一条；有 stockPrice 的事件，钱不够就只播 desc，不进这台货。
return {
    {
        key    = "landlord_raise",
        name   = "房东涨租",
        desc   = "房东拎着保温杯进来，说这个月水费涨了，先补 50 币。",
        weight = 10,
        minDay = 6,
        tag    = "bad",
        money  = -50,
    },
    {
        key             = "neighbor_reno",
        name            = "隔壁装修",
        desc            = "隔壁理发店砸墙，电钻从早上响到中午。客人进门先皱眉，说话得凑到耳边。",
        weight          = 10,
        minDay          = 3,
        tag             = "bad",
        customerBonus   = -0.10,
    },
    {
        key             = "old_customer_ref",
        name            = "老客户介绍",
        desc            = "上月买整机那位又来了，身后跟着他表弟，进门就说我这人不坑人。",
        weight          = 12,
        minDay          = 4,
        tag             = "good",
        customerBonus   = 0.12,
        rep             = 1,
    },
    {
        key    = "rain_soak",
        name   = "暴雨泡货",
        desc   = "后半夜下暴雨，卷闸门底下渗进一条水。靠地的两个纸箱湿透了，一捏就烂。",
        weight = 8,
        minDay = 5,
        tag    = "bad",
        money  = -70,
    },
    {
        key         = "graduation_move",
        name        = "毕业季清宿舍",
        desc        = "学生一车一车往外搬，宿管在楼下催。旧主机、台灯、小风扇，给钱就卖。",
        weight      = 10,
        minDay      = 10,
        tag         = "good",
        stockKind   = "pc",
        stockPrice  = 120,
    },
    {
        key         = "netbar_close",
        name        = "网吧倒闭",
        desc        = "西街网吧贴了封条，老板连夜抬机器，问我要不要先接一台，价钱好说。",
        weight      = 8,
        minDay      = 12,
        tag         = "good",
        stockKind   = "pc",
        stockPrice  = 160,
    },
    {
        key             = "school_season",
        name            = "开学装机",
        desc            = "开学前一周，家长带孩子来配电脑。市场那边也涨了价，问完还是掏了钱。",
        weight          = 10,
        minDay          = 14,
        tag             = "good",
        customerBonus   = 0.10,
        marketFactor    = 1.06,
    },
    {
        key             = "street_fair",
        name            = "街口赶集",
        desc            = "街口赶集，路堵了一天，收货的三轮进不来。看热闹的多，也有顺手买台旧主机的。",
        weight          = 8,
        minDay          = 9,
        tag             = "neutral",
        customerBonus   = 0.06,
    },
}
