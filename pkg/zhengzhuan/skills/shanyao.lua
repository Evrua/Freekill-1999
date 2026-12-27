-- 星锑 · 闪耀（1999-shanyao）——被动触发，不额外弹“是否发动”
-- ① 你使用【闪电】时：可选择将其“置入其他角色判定区”（对自己则正常使用；对他人是置入）。
-- ② 当你进行【闪电】判定时：可选择至多 x 名其他角色共同计入此次判定（x=场上判定区【闪电】数）。

local shanyao = fk.CreateSkill {
  name = "1999-shanyao",
  tags = { Skill.Compulsory },
}

Fk:loadTranslationTable {
  ["1999-shanyao"] = "闪耀",
  [":1999-shanyao"] = "你使用【闪电】时，可以将其置入其他角色的判定区内。当你进行【闪电】判定时，你可以选择至多x名其他角色共同计入此次判定（x为当前场上【闪电】数）。",
  ["#1999-shanyao-target"] = "闪耀：选择【闪电】置入其判定区的角色（选自己=正常使用）",
  ["#1999-shanyao-pick"] = "闪耀：选择至多x名其他角色共同计入此次【闪电】判定",
}

-- ① 使用【闪电】时：可选置入其他角色判定区（他人为“置入”，自己为正常使用）
shanyao:addEffect(fk.AfterCardTargetDeclared, {
  can_trigger = function(self, event, target, player, data)
    return player:hasSkill("1999-shanyao")
      and data.card and Xingti.isLightningCard(data.card)
      and data.from == player
      and data.tos and #data.tos == 1 and data.tos[1] == player
  end,
  on_use = function(self, event, target, player, data)
    local room = player.room
    local players = room.alive_players
    if #players <= 1 then return end
    local tos = room:askToChoosePlayers(player, {
      min_num = 1, max_num = 1, targets = players,
      skill_name = "1999-shanyao", prompt = "#1999-shanyao-target", cancelable = true,
    })
    local to = tos and tos[1]
    if to and to ~= player then
      data.tos = { to }
    end
  end,
})

-- ② 自己进行【闪电】判定时，选至多 x 名其他角色共同计入
shanyao:addEffect(fk.StartJudge, {
  can_trigger = function(self, event, target, player, data)
    return target == player and player:hasSkill("1999-shanyao") and data.reason == "lightning"
  end,
  on_use = function(self, event, target, player, data)
    local room = player.room
    local x = Xingti.countJudgeLightning(room)
    if x <= 0 then return end
    local others = table.filter(room.alive_players, function(p) return p ~= player end)
    if #others == 0 then return end
    local tos = room:askToChoosePlayers(player, {
      min_num = 0, max_num = math.min(x, #others), targets = others,
      skill_name = "1999-shanyao", prompt = "#1999-shanyao-pick", cancelable = true,
    })
    if tos and #tos > 0 then
      local list = {}
      for _, p in ipairs(tos) do table.insert(list, p.id) end
      room:setPlayerMark(player, "xingti_shared", list)
    end
  end,
})

return shanyao
