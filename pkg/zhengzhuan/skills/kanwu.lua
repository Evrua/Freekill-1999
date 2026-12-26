local kanwu = fk.CreateSkill {
  name = "s37_kanwu",
}

Fk:loadTranslationTable {
  ["s37_kanwu"] = "勘误",
  [":s37_kanwu"] = "其他角色于回合内使用牌时，你可以弃置一张类型不同的牌令此牌无效。若是该角色本回合首次使用牌，你可以令其本回合使用的下一张牌无效。",
  ["#s37_kanwu-invoke"] = "勘误：是否发动勘误？",
  ["#s37_kanwu-discard"] = "勘误：弃置一张类型不同的牌",
  ["#s37_kanwu-invoke2"] = "勘误：是否令 %dest 本回合使用的下一张牌无效？",
  ["@@s37_kanwu-turn"] = "勘误",
  ["$s37_kanwu1"] = "The Form ... is above all!",
  ["$s37_kanwu2"] = "Intersect and divide!",
}

--- 判断该角色本回合是否首次使用牌
---@param room Room
---@param target ServerPlayer
---@return boolean
local function isFirstUseInTurn(room, target)
  local events = room.logic:getEventsOfScope(GameEvent.UseCard, 2, function(e)
    return e.data.from == target
  end, Player.HistoryTurn)
  return #events == 1
end

--- 判断玩家是否有与指定类型不同的牌
---@param player ServerPlayer
---@param typeStr string
---@return boolean
local function hasDifferentTypeCard(player, typeStr)
  for _, id in ipairs(player:getCardIds("he")) do
    local card = Fk:getCardById(id)
    if card and card:getTypeString() ~= typeStr then
      return true
    end
  end
  return false
end

kanwu:addEffect(fk.CardUsing, {
  anim_type = "control",
  global = true,
  can_trigger = function(self, event, target, player, data)
    if not player:hasSkill(kanwu.name) then return false end
    if target == player then return false end
    local room = player.room
    if target ~= room.current then return false end
    if not data.card or data.nullified then return false end
    local typeStr = data.card:getTypeString()
    if typeStr == "notype" then return false end
    return hasDifferentTypeCard(player, typeStr)
  end,
  on_cost = function(self, event, target, player, data)
    local room = player.room
    if not room:askToSkillInvoke(player, {
      skill_name = kanwu.name,
      prompt = "#s37_kanwu-invoke",
    }) then
      return false
    end
    local typeStr = data.card:getTypeString()
    local cards = room:askToDiscard(player, {
      min_num = 1,
      max_num = 1,
      include_equip = true,
      pattern = ".|.|.|.|.|^" .. typeStr,
      skill_name = kanwu.name,
      prompt = "#s37_kanwu-discard",
      cancelable = false,
    })
    if #cards == 0 then return false end
    event:setCostData(self, { cards = cards })
    return true
  end,
  on_use = function(self, event, target, player, data)
    local room = player.room
    player:broadcastSkillInvoke(kanwu.name, table.random { 1, 2 })
    data:setNullified()
    if not target.dead and isFirstUseInTurn(room, target) then
      if room:askToSkillInvoke(player, {
        skill_name = kanwu.name,
        prompt = "#s37_kanwu-invoke2::" .. target.id,
      }) then
        player:broadcastSkillInvoke(kanwu.name, table.random { 1, 2 })
        room:setPlayerMark(target, "@@s37_kanwu-turn", 1)
      end
    end
  end,
})

kanwu:addEffect(fk.CardUsing, {
  can_refresh = function(self, event, target, player, data)
    return player:hasSkill(kanwu.name) and target:getMark("@@s37_kanwu-turn") > 0
  end,
  on_refresh = function(self, event, target, player, data)
    local room = player.room
    room:setPlayerMark(target, "@@s37_kanwu-turn", 0)
    if data.card then
      data:setNullified()
    end
  end,
})

return kanwu
