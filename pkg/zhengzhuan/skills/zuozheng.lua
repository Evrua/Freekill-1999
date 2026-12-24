local zuozheng = fk.CreateSkill {
  name = "s37_zuozheng",
}

Fk:loadTranslationTable {
  ["s37_zuozheng"] = "佐证",
  [":s37_zuozheng"] = "其他角色于回合外使用牌后，你可以获得牌堆中一张与此牌类型相同的牌，然后你可以视为使用一张与此牌类型相同牌。若是该角色本回合首次使用牌，你可以令其选择是否使用一张牌。",
  ["#s37_zuozheng-invoke"] = "佐证：是否发动佐证？",
  ["#s37_zuozheng-use"] = "佐证：选择一张同类型牌视为使用",
  ["#s37_zuozheng-invoke2"] = "佐证：是否令 %dest 选择是否使用一张牌？",
  ["#s37_zuozheng-use2"] = "佐证：你可以使用一张牌",
}

--- 获取牌堆中与指定类型相同的牌
---@param room Room
---@param typeStr string
---@return integer[]
local function getDrawPileCardsByType(room, typeStr)
  local matched = {}
  for _, id in ipairs(room.draw_pile) do
    local card = Fk:getCardById(id)
    if card and card:getTypeString() == typeStr then
      table.insert(matched, id)
    end
  end
  return matched
end

--- 获取指定类型的所有牌名
---@param typeStr string
---@return string[]
local function getCardNamesByType(typeStr)
  local cardType = "b"
  if typeStr == "trick" then
    cardType = "td"
  elseif typeStr == "equip" then
    cardType = "e"
  end
  return Fk:getAllCardNames(cardType)
end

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

zuozheng:addEffect(fk.CardUseFinished, {
  anim_type = "support",
  global = true,
  can_trigger = function(self, event, target, player, data)
    if not player:hasSkill(zuozheng.name) then return false end
    if target == player then return false end
    local room = player.room
    if target == room.current then return false end
    if not data.card then return false end
    local typeStr = data.card:getTypeString()
    if typeStr == "notype" then return false end
    return #getDrawPileCardsByType(room, typeStr) > 0
  end,
  on_cost = function(self, event, target, player, data)
    return player.room:askToSkillInvoke(player, {
      skill_name = zuozheng.name,
      prompt = "#s37_zuozheng-invoke",
    })
  end,
  on_use = function(self, event, target, player, data)
    local room = player.room
    local typeStr = data.card:getTypeString()

    -- ① 随机获得牌堆中一张同类型牌
    local matched = getDrawPileCardsByType(room, typeStr)
    if #matched > 0 then
      local id = matched[room:random(1, #matched)]
      room:obtainCard(player, id, true, fk.ReasonGive, player, zuozheng.name)
    end

    -- ② 选择一张同类型且有合法目标的牌名，视为使用
    -- 视为使用不计入次数限制，因此筛选可用牌名时也要带上 bypass_times
    local names = {}
    for _, name in ipairs(getCardNamesByType(typeStr)) do
      local card = Fk:cloneCard(name)
      if #card:getAvailableTargets(player, { bypass_times = true }) > 0 then
        table.insert(names, name)
      end
    end
    if #names > 0 then
      room:askToUseVirtualCard(player, {
        name = names,
        skill_name = zuozheng.name,
        prompt = "#s37_zuozheng-use",
        cancelable = true,
        extra_data = {
          bypass_times = true,
          extraUse = true,
        },
      })
    end

    -- ③ 若该角色本回合首次使用牌，可令其选择是否使用一张牌
    if not target.dead and isFirstUseInTurn(room, target) then
      if room:askToSkillInvoke(player, {
        skill_name = zuozheng.name,
        prompt = "#s37_zuozheng-invoke2::" .. target.id,
      }) then
        room:askToPlayCard(target, {
          skill_name = zuozheng.name,
          prompt = "#s37_zuozheng-use2",
          extra_data = {
            bypass_times = true,
            extraUse = true,
          },
        })
      end
    end
  end,
})

return zuozheng
