local qianshi = fk.CreateSkill {
  name = "qianshi",
}

Fk:loadTranslationTable {
  ["qianshi"] = "潜识",
  [":qianshi"] = "每个回合结束时，若本回合有角色受到过伤害，你可以获得本回合因使用进入弃牌堆的所有牌并平均分配给本回合受到过伤害的角色，你保留剩余无法平均分配的牌。",
  ["#qianshi-arrange"] = "潜识：将本回合因使用进入弃牌堆的牌分配给本回合受到过伤害的角色",
}

--- 收集本回合受到过伤害且仍存活的角色
---@param room Room
---@return ServerPlayer[]
local function getDamagedPlayers(room)
  local damaged = {}
  local events = room.logic:getEventsOfScope(GameEvent.Damage, 999, function(e)
    -- 被防止的伤害不算“受到过伤害”
    return e.data.to and not e.data.to.dead and not e.data.prevented
  end, Player.HistoryTurn)
  for _, e in ipairs(events) do
    table.insertIfNeed(damaged, e.data.to)
  end
  return damaged
end

--- 收集本回合因使用进入弃牌堆、且当前仍在弃牌堆的牌
---@param room Room
---@return integer[]
local function getUsedCardsInDiscard(room)
  local cards = {}
  local events = room.logic:getEventsOfScope(GameEvent.MoveCards, 999, function(e)
    for _, move in ipairs(e.data) do
      if move.moveReason == fk.ReasonUse and move.toArea == Card.DiscardPile then
        for _, info in ipairs(move.moveInfo) do
          if room:getCardArea(info.cardId) == Card.DiscardPile then
            return true
          end
        end
      end
    end
    return false
  end, Player.HistoryTurn)
  for _, e in ipairs(events) do
    for _, move in ipairs(e.data) do
      if move.moveReason == fk.ReasonUse and move.toArea == Card.DiscardPile then
        for _, info in ipairs(move.moveInfo) do
          if room:getCardArea(info.cardId) == Card.DiscardPile then
            table.insertIfNeed(cards, info.cardId)
          end
        end
      end
    end
  end
  return cards
end

--- 取玩家在界面上的显示名（与引擎提示语一致：用武将名翻译）
---@param p ServerPlayer
---@return string
local function getPlayerName(p)
  if p.general and p.general ~= "" and p.general ~= "anjiang" then
    return p.general
  end
  return "seat#" .. p.seat
end

qianshi:addEffect(fk.TurnEnd, {
  global = true,
  can_trigger = function(self, event, target, player, data)
    if not player:hasSkill(qianshi.name) then return false end
    local room = player.room
    return #getDamagedPlayers(room) > 0 and #getUsedCardsInDiscard(room) > 0
  end,
  on_use = function(self, event, target, player, data)
    local room = player.room
    local damaged = getDamagedPlayers(room)
    local cards = getUsedCardsInDiscard(room)
    if #damaged == 0 or #cards == 0 then return end

    -- 第一步：将本回合因使用进入弃牌堆的牌全部回收到卡卡尼亚手上
    for _, id in ipairs(cards) do
      room:obtainCard(player, id, true, fk.ReasonGive, player, qianshi.name)
    end

    -- 第二步：系统计算每名受伤角色应得的张数
    local per = math.floor(#cards / #damaged)
    local rem = #cards - per * #damaged
    if per == 0 then
      -- 牌数不足以平均分配，全部由卡卡尼亚保留
      return
    end

    -- 构造分配行：卡卡尼亚（自己应得 + 余数）排第一行，其余受伤角色各一行
    local rows = {}
    local selfRow
    for _, p in ipairs(damaged) do
      if p == player then
        selfRow = { player = p, count = per + rem }
      else
        table.insert(rows, { player = p, count = per })
      end
    end
    if not selfRow and rem > 0 then
      selfRow = { player = player, count = rem }
    end
    if selfRow then
      table.insert(rows, 1, selfRow)
    end

    -- 只有一行时没有选择余地，直接分配
    if #rows == 1 then
      local row = rows[1]
      if row.player ~= player then
        for _, id in ipairs(cards) do
          room:moveCardTo(id, Card.PlayerHand, row.player, fk.ReasonGive, qianshi.name, nil, true, player)
        end
      end
      return
    end

    -- 第三步：由卡卡尼亚决定每张牌的归属
    -- 初始按系统默认分配摆放，卡卡尼亚可在各行之间拖拽交换
    local card_map, names, max_limit, min_limit = {}, {}, {}, {}
    local idx = 1
    for i, row in ipairs(rows) do
      card_map[i] = {}
      for _ = 1, row.count do
        table.insert(card_map[i], cards[idx])
        idx = idx + 1
      end
      names[i] = getPlayerName(row.player)
      max_limit[i] = row.count
      min_limit[i] = row.count
    end

    local result = room:askToArrangeCards(player, {
      skill_name = qianshi.name,
      card_map = card_map,
      names = names,
      box_size = 0,
      max_limit = max_limit,
      min_limit = min_limit,
      free_arrange = true,
      prompt = "#qianshi-arrange",
      default_choice = card_map,
    })

    -- 第四步：按卡卡尼亚的决定分配（卡卡尼亚那一行的牌已在其手上，无需移动）
    for i, row in ipairs(rows) do
      if row.player ~= player then
        for _, id in ipairs(result[i] or {}) do
          room:moveCardTo(id, Card.PlayerHand, row.player, fk.ReasonGive, qianshi.name, nil, true, player)
        end
      end
    end
  end,
})

return qianshi
