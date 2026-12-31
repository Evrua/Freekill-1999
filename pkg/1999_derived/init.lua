-- 1999衍生牌（可选卡牌扩展包）。
--
-- 星锑【躁动】开局需要“从游戏外”造一张 ♠5【闪电】洗入牌堆。
-- 为让这张闪电与原生【闪电】完全一致（仅花色点数不同），本包不再单独定义衍生牌。

-- 原先自定义的 `1999_lightning` 原型，会与原生 `lightning` 成为两张不同的牌
-- （trueName 也不同），且其描述/立绘/语音都要另维护。现改为直接复用原生原型：
-- 【躁动】的 GameStart 效果用 `prepareDeriveCards({ {"lightning", Card.Spade, 5} }, ...)`
-- 克隆一张 ♠5 原生【闪电】，名称/类型/子类型/伤害属性/技能/描述/立绘/语音全部与原生一致。
--
-- 本包保留为衍生牌扩展位，后续若新增真正的衍生牌（需独立牌名时）再在此注册。
local pack = Package:new("1999_derived", Package.CardPack)
pack.extensionName = "Freekill-1999"

Fk:loadTranslationTable {
  ["1999_derived"] = "1999衍生牌",
}

return pack
