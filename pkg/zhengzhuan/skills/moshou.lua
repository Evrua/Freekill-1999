-- 十四行诗 · 墨守（锁定技 / Prohibit）
-- 你的回合外，上家与下家：于回合内只能使用【其体力值】张牌；于回合外只能使用【其已损失体力值】张牌。
-- 若你在其他角色回合内发动过缄诗，则此技能失效直到本回合结束。
-- 计数与“是否受限”全部用玩家标记维护（由隐藏锁定技 #1999-moshou_watch 在服务器端计算，setPlayerMark 会同步到所有客户端）：
--   moshou_active：该角色当前是否受墨守限制(1/0)
--   moshou_cap   ：其当前允许使用牌数上限
--   moshou_used  ：其本回合已使用牌数（含装备；CardUseFinished 累计，回合开始清零）

local moshou = fk.CreateSkill {
  name = "1999-moshou",
  tags = { Skill.Compulsory },
  add_skills = { "#1999-moshou_watch" },
}

Fk:loadTranslationTable {
  ["1999-moshou"] = "墨守",
  [":1999-moshou"] = "锁定技，你的回合外，你的上家和下家：于回合内只能使用其体力值数张牌；于回合外只能使用其已损失体力值数张牌。若你在其他角色的回合内发动过“缄诗”，则此技能失效直到本回合结束。",
}

moshou:addEffect("prohibit", {
  prohibit_use = function(self, actor, card)
    if (actor:getMark("moshou_active") or 0) > 0 then
      local used = actor:getMark("moshou_used") or 0
      local cap = actor:getMark("moshou_cap") or 0
      if used >= cap then return true end
    end
    return false
  end,
})

return moshou
