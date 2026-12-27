-- 1999衍生牌（可选扩展包）：仅作为“衍生闪电”功能开关。
-- 衍生闪电不再自建卡种——由【躁动】开局用原生 `lightning` 原型印一张 ♠5 闪电，
-- 与原生【闪电】完全一致（判重/图片/音效/技能都相同），仅花色不同。
local pack = Package:new("1999_derived", Package.CardPack)
pack.extensionName = "Freekill-1999"

Fk:loadTranslationTable {
  ["1999_derived"] = "1999衍生牌",
}

-- 功能开关：本扩展被加载后置真，供【躁动】判断是否开局生成衍生闪电
Fk._1999_derived = true

return pack
