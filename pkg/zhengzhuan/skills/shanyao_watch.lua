-- 星锑 · 闪耀的隐藏强制子技：使用【闪电】时自动触发（不询问是否发动），可改为置入其他角色判定区。
local shanyao_watch = fk.CreateSkill {
  name = "#1999-shanyao_watch",
  tags = { Skill.Compulsory },
}

Fk:loadTranslationTable {
  ["#1999-shanyao_watch"] = "闪耀",
  ["#1999-shanyao-target"] = "闪耀：选择【闪电】置入其判定区的角色（选自己=正常使用）",
}

shanyao_watch:addEffect(fk.AfterCardTargetDeclared, {
  can_trigger = function(self, event, target, player, data)
    return player:hasSkill("1999-shanyao")
      and data.card and Xingti.isLightningCard(data.card)
      and data.from == player
      and data.tos and #data.tos == 1 and data.tos[1] == player
  end,
  on_use = function(self, event, target, player, data)
    local room = player.room
    -- 只允许置入“判定区当前没有闪电”的角色（避免一个判定区出现两张闪电）
    local targets = table.filter(room.alive_players, function(p)
      return #Xingti.judgeLightnings(p) == 0
    end)
    if #targets == 0 then return end
    local tos = room:askToChoosePlayers(player, {
      min_num = 1, max_num = 1, targets = targets,
      skill_name = "1999-shanyao", prompt = "#1999-shanyao-target", cancelable = true,
    })
    local to = tos and tos[1]
    if to and to ~= player then
      data.tos = { to } -- 置入该角色的判定区
    end
  end,
})

return shanyao_watch
