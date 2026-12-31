-- 星锑 · 狂欢的隐藏强制子技：其他角色进行【闪电】判定时自动触发（不询问是否发动）
-- ① 令所有判定区有【闪电】的角色共同计入此次判定；
-- ② 然后你可以摸一张牌并将一张牌置于牌堆顶（都在判定牌翻出前完成）；
-- ③ 若你不在此次判定中，你可以将你计入此次判定，且于此次判定中你受到的雷电伤害-1。
local kuanghuan_watch = fk.CreateSkill {
  name = "#1999-kuanghuan_watch",
  tags = { Skill.Compulsory },
}

Fk:loadTranslationTable {
  ["#1999-kuanghuan_watch"] = "狂欢",
  ["#1999-kuanghuan-share"] = "狂欢：是否令所有判定区有【闪电】的角色共同计入此次判定？",
  ["#1999-kuanghuan-draw"] = "狂欢：是否摸一张牌并将一张牌置于牌堆顶？",
  ["#1999-kuanghuan-put"] = "狂欢：选择一张牌置于牌堆顶",
  ["#1999-kuanghuan-join"] = "狂欢：是否将你计入此次判定（受到雷电伤害-1）？",
}

kuanghuan_watch:addEffect(fk.StartJudge, {
  global = true,
  can_trigger = function(self, event, target, player, data)
    if not player:hasSkill("1999-kuanghuan") or data.reason ~= "lightning" then return false end
    if target ~= player then return true end
    -- 星锑自己判定，但闪耀已拉入其他参与者（他人也在共同判定）时，同样触发狂欢
    local shared = target:getMark("xingti_shared")
    return type(shared) == "table" and #shared > 0
  end,
  on_use = function(self, event, target, player, data)
    local room = player.room
    -- ① 你可以令所有判定区有【闪电】的角色共同计入此次判定（可选）
    local list = {}
    -- 自己判定时，先并入闪耀已选的共同计入者
    if target == player then
      local pre = player:getMark("xingti_shared")
      if type(pre) == "table" then
        for _, id in ipairs(pre) do table.insertIfNeed(list, id) end
      end
    end
    if room:askToSkillInvoke(player, { skill_name = "1999-kuanghuan", prompt = "#1999-kuanghuan-share" }) then
      for _, p in ipairs(room.alive_players) do
        if #Xingti.judgeLightnings(p) > 0 then table.insertIfNeed(list, p.id) end
      end
    end
    -- ② 你可以摸一张牌并将一张牌置于牌堆顶（判定前）
    if room:askToSkillInvoke(player, { skill_name = "1999-kuanghuan", prompt = "#1999-kuanghuan-draw" }) then
      player:drawCards(1, "1999-kuanghuan")
      if player.dead then
        room:setPlayerMark(target, "xingti_shared", list)
        return
      end
      local cards = room:askToChooseCards(player, {
        target = player, flag = "he", min = 1, max = 1,
        skill_name = "1999-kuanghuan", prompt = "#1999-kuanghuan-put", cancelable = false,
      })
      if #cards > 0 then
        room:moveCardTo(cards, Card.DrawPile, nil, fk.ReasonPut, "1999-kuanghuan", nil, false, player)
      end
    end
    -- ③ 若你不在此次判定中，可将你计入此次判定，且受到雷电伤害-1
    local starIn = false
    for _, id in ipairs(list) do if id == player.id then starIn = true end end
    if target ~= player and not starIn and room:askToSkillInvoke(player, { skill_name = "1999-kuanghuan", prompt = "#1999-kuanghuan-join" }) then
      table.insert(list, player.id)
      room:setPlayerMark(player, "xingti_star_minus", 1)
    end
    -- 星锑被计入他人判定时，也算“自己判定”，触发闪耀：可再选至多 x 名其他角色一起计入
    if target ~= player then
      local starInFinal = false
      for _, id in ipairs(list) do if id == player.id then starInFinal = true end end
      if starInFinal and player:hasSkill("1999-shanyao") then
        local x = Xingti.countJudgeLightning(room) + 1
        local exclude = { [target.id] = true, [player.id] = true }
        local others = table.filter(room.alive_players, function(p) return not exclude[p.id] end)
        if #others > 0 then
          local tos = room:askToChoosePlayers(player, {
            min_num = 0, max_num = math.min(x, #others), targets = others,
            skill_name = "1999-shanyao", prompt = "#1999-shanyao-pick", cancelable = true,
          })
          if tos then
            for _, p in ipairs(tos) do table.insertIfNeed(list, p.id) end
          end
        end
      end
    end
    room:setPlayerMark(target, "xingti_shared", list)
  end,
})

return kuanghuan_watch
