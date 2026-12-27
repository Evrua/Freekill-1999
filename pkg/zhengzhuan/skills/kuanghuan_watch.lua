-- 星锑 · 狂欢的隐藏强制子技：其他角色进行【闪电】判定时自动触发（不询问是否发动），
-- 第一步直接询问“是否将一张手牌置于牌堆顶（放置牌）”；选否则无后继。
-- 另外：星锑自己判定、且闪耀已把其他角色拉入共同计入时，也视作“其他角色参与判定”触发本技能，
-- 并与闪耀已选的人合并（不覆盖）。
local kuanghuan_watch = fk.CreateSkill {
  name = "#1999-kuanghuan_watch",
  tags = { Skill.Compulsory },
}

Fk:loadTranslationTable {
  ["#1999-kuanghuan_watch"] = "狂欢",
  ["#1999-kuanghuan-put"] = "狂欢：是否将一张手牌置于牌堆顶？",
  ["#1999-kuanghuan-put2"] = "狂欢：选择一张手牌置于牌堆顶",
  ["#1999-kuanghuan-join"] = "狂欢：是否将你计入此次判定（受到雷电伤害-1）？",
}

kuanghuan_watch:addEffect(fk.StartJudge, {
  global = true,
  can_trigger = function(self, event, target, player, data)
    if not player:hasSkill("1999-kuanghuan") or data.reason ~= "lightning" then return false end
    if target ~= player then return true end
    -- 星锑自己判定：仅当闪耀已拉入其他参与者时触发
    local shared = target:getMark("xingti_shared")
    return type(shared) == "table" and #shared > 0
  end,
  on_use = function(self, event, target, player, data)
    local room = player.room
    if player:isKongcheng() then return end
    -- 直接询问是否放置牌（不询问是否发动狂欢）
    if not room:askToSkillInvoke(player, { skill_name = "1999-kuanghuan", prompt = "#1999-kuanghuan-put" }) then
      return
    end
    local cards = room:askToChooseCards(player, {
      target = player, flag = "h", min = 1, max = 1,
      skill_name = "1999-kuanghuan", prompt = "#1999-kuanghuan-put2", cancelable = false,
    })
    if #cards == 0 then return end
    room:moveCardTo(cards, Card.DrawPile, nil, fk.ReasonPut, "1999-kuanghuan", nil, false, player)
    -- 名单：先并入闪耀已选的人（target==player 时），再加入所有判定区有闪电的角色
    local list = {}
    if target == player then
      local pre = player:getMark("xingti_shared")
      if type(pre) == "table" then
        for _, id in ipairs(pre) do table.insertIfNeed(list, id) end
      end
    end
    for _, p in ipairs(room.alive_players) do
      if #Xingti.judgeLightnings(p) > 0 then table.insertIfNeed(list, p.id) end
    end
    local starIn = false
    for _, id in ipairs(list) do if id == player.id then starIn = true end end
    if target ~= player and not starIn and room:askToSkillInvoke(player, { skill_name = "1999-kuanghuan", prompt = "#1999-kuanghuan-join" }) then
      table.insert(list, player.id)
      room:setPlayerMark(player, "xingti_star_minus", 1)
    end
    -- 星锑被计入他人判定时，也可再选至多 x 名其他角色一起计入（闪耀）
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
