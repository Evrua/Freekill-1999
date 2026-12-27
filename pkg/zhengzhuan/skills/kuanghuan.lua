-- 星锑 · 狂欢（1999-kuanghuan）——主技能；触发效果在隐藏强制子技 #1999-kuanghuan_watch（自动触发，不询问是否发动）
local kuanghuan = fk.CreateSkill {
  name = "1999-kuanghuan",
  add_skills = { "#1999-kuanghuan_watch" },
}

Fk:loadTranslationTable {
  ["1999-kuanghuan"] = "狂欢",
  [":1999-kuanghuan"] = "当其他角色进行【闪电】判定时，你可以将一张手牌置于牌堆顶，并令所有判定区有【闪电】的角色共同计入此次判定；若你不在此次判定中，你可以将你计入此次判定，且于此次判定中你受到的雷电伤害-1。",
}

return kuanghuan
