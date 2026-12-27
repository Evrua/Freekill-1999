-- 诺谛卡 · 薪血（展示型技能；计数与触发逻辑在隐藏锁定技能 nuodika_watch.lua 中）
-- 裁定（已与用户确认）：
--   * 薪血按「失去次数」累计，满 y（体力上限）触发；详见 nuodika_watch.lua / Nuodika.offer。
--   * 计数显示在武将牌上：@nuodika_xinxue_prog（当前/阈值）。

local xinxue = fk.CreateSkill {
  name = "1999-xinxue",
}

Fk:loadTranslationTable {
  ["1999-xinxue"] = "薪血",
  [":1999-xinxue"] = "当你每累计失去y次牌时，若“生祭”状态处于阳：你可以将“生祭”阴阳状态进行转换；阴：你可以执行一次“生祭”阴或阳的效果（y为你的体力上限）；然后你可以将你的全部手牌与本回合因重铸而进入弃牌堆的牌交换。",
  ["#1999-xinxue-invoke"] = "薪血：是否发动薪血？",
  ["#1999-xinxue-choose"] = "薪血：执行生祭的阳效果或阴效果",
  ["#1999-xinxue-swap"] = "薪血：是否将全部手牌与本回合重铸的牌交换？",
  ["#1999-xinxue-postswap"] = "薪血：生祭与薪血条件同时满足，选择发动其一或取消",
  ["@nuodika_xinxue_prog"] = "薪血",
}

return xinxue
