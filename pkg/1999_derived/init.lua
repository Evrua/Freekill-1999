-- 1999衍生牌（可选卡牌扩展包）：一张与原生【闪电】完全相同的 ♠5 闪电（仅花色不同）。
-- 牌名即 `lightning`（`&` 前缀仅标记为衍生、不进默认公共牌堆），因此引擎判重/流转/技能都按原生闪电处理。
local pack = Package:new("1999_derived", Package.CardPack)
pack.extensionName = "Freekill-1999"

Fk:loadTranslationTable {
  ["1999_derived"] = "1999衍生牌",
}

local lightning = fk.CreateCard {
  name = "&lightning",
  type = Card.TypeTrick,
  sub_type = Card.SubtypeDelayedTrick,
  damage_type = fk.ThunderDamage,
  skill = "lightning_skill",
}
pack:addCardSpec("lightning", Card.Spade, 5)

pack:loadCardSkels {
  lightning,
}

return pack
