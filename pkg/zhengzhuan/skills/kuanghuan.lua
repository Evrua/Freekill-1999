-- 星锑 · 狂欢（1999-kuanghuan）
local kuanghuan = fk.CreateSkill {
  name = "1999-kuanghuan",
}

Fk:loadTranslationTable {
  ["1999-kuanghuan"] = "狂欢",
  [":1999-kuanghuan"] = "当其他角色进行【闪电】判定时，你可以将一张手牌置于牌堆顶，并令所有判定区有【闪电】的角色共同计入此次判定；若你不在此次判定中，你可以将你计入此次判定，且于此次判定中你受到的雷电伤害-1。",
  ["#1999-kuanghuan-put"] = "狂欢：是否将一张手牌置于牌堆顶？（否则不发动）",
  ["#1999-kuanghuan-put2"] = "狂欢：选择一张手牌置于牌堆顶",
  ["#1999-kuanghuan-join"] = "狂欢：是否将你计入此次判定（受到雷电伤害-1）？",
}

kuanghuan:addEffect(fk.StartJudge, {
  can_trigger = function(self, event, target, player, data)
    return target ~= player and player:hasSkill("1999-kuanghuan") and data.reason == "lightning"
  end,
  on_use = function(self, event, target, player, data)
    local room = player.room
    if player:isKongcheng() then return end
    if not room:askToSkillInvoke(player, { skill_name = "1999-kuanghuan", prompt = "#1999-kuanghuan-put" }) then
      return
    end
    local cards = room:askToChooseCards(player, {
      target = player, flag = "h", min = 1, max = 1,
      skill_name = "1999-kuanghuan", prompt = "#1999-kuanghuan-put2", cancelable = false,
    })
    if #cards == 0 then return end
    room:moveCardTo(cards, Card.DrawPile, nil, fk.ReasonPut, "1999-kuanghuan", nil, false, player)
    local list = {}
    for _, p in ipairs(room.alive_players) do
      if #Xingti.judgeLightnings(p) > 0 then table.insert(list, p.id) end
    end
    local starIn = false
    for _, id in ipairs(list) do if id == player.id then starIn = true end end
    if not starIn and room:askToSkillInvoke(player, { skill_name = "1999-kuanghuan", prompt = "#1999-kuanghuan-join" }) then
      table.insert(list, player.id)
      room:setPlayerMark(player, "xingti_star_minus", 1)
    end
    room:setPlayerMark(target, "xingti_shared", list)
  end,
})

return kuanghuan
