-- 1999衍生牌（可选卡牌扩展包）：提供一张衍生 ♠5【闪电】原型（不进默认公共牌堆）。
-- 由【躁动】开局用 prepareDeriveCards 依此原型实例化并置入牌堆。
-- 拓展包与本体独立：卡名用唯一的 `1999_lightning`（不与原生 `lightning` 同名，避免与本体相互牵连/冲突）。
local pack = Package:new("1999_derived", Package.CardPack)
pack.extensionName = "Freekill-1999"

Fk:loadTranslationTable {
  ["1999_derived"] = "1999衍生牌",
}

local lightning = fk.CreateCard {
  name = "&1999_lightning",
  type = Card.TypeTrick,
  sub_type = Card.SubtypeDelayedTrick,
  damage_type = fk.ThunderDamage,
  skill = "lightning_skill",
}
pack:addCardSpec("1999_lightning", Card.Spade, 5)

Fk:loadTranslationTable {
  ["1999_lightning"] = "闪电",
  [":1999_lightning"] = "延时锦囊<br/>出牌阶段，对自己使用。若判定结果为黑桃2~9，则目标角色受到3点雷电伤害，然后将此牌置入弃牌堆；否则将此牌移动到下家的判定区。",
}

pack:loadCardSkels {
  lightning,
}

return pack
