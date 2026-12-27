-- 星锑 · 闪耀（1999-shanyao）——非锁定；被动子技能见 shanyao_watch.lua
-- ① “使用【闪电】时可置入其他角色判定区”由隐藏强制子技 #1999-shanyao_watch 实现（自动触发，不询问是否发动）。
-- ② 当你进行【闪电】判定时，可选至多 x 名其他角色共同计入此次判定（x=场上判定区【闪电】数）。

local shanyao = fk.CreateSkill {
  name = "1999-shanyao",
  add_skills = { "#1999-shanyao_watch" },
}

Fk:loadTranslationTable {
  ["1999-shanyao"] = "闪耀",
  [":1999-shanyao"] = "你使用【闪电】时，可以将其置入其他角色的判定区内。当你进行【闪电】判定时，你可以选择至多x名其他角色共同计入此次判定（x为当前场上【闪电】数）。",
  ["#1999-shanyao-pick"] = "闪耀：选择至多x名其他角色共同计入此次【闪电】判定",
}

-- ② 自己进行【闪电】判定时，选至多 x 名其他角色共同计入
shanyao:addEffect(fk.StartJudge, {
  can_trigger = function(self, event, target, player, data)
    return target == player and player:hasSkill("1999-shanyao") and data.reason == "lightning"
  end,
  on_use = function(self, event, target, player, data)
    local room = player.room
    -- x = 当前场上【闪电】数；判定开始时当前这张闪电可能已移出判定区，故至少按 1 计
    local x = math.max(1, Xingti.countJudgeLightning(room))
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
