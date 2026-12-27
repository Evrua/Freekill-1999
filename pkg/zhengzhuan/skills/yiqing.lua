local yiqing = fk.CreateSkill {
  name = "1999-yiqing",
}

Fk:loadTranslationTable{
  ["1999-yiqing"] = "移情",
  [":1999-yiqing"] = "一名角色进入濒死状态时，你可以交给其至少一张牌，然后其视为使用一张基本牌，若如此做，你受到一点无来源的伤害；若该角色为你，则改为：你可以选择一名有“情”的角色获得其所有“情”并视为使用一张基本牌。",

  ["#1999-yiqing-invoke1"] = "移情：你可以交给 %dest 至少一张牌，然后其视为使用一张基本牌，然后你受到1点无来源的伤害",
  ["#1999-yiqing-choose-cards"] = "移情：选择交给其的牌（至少一张）",
  ["#1999-yiqing-choose"] = "移情：选择一名有“情”牌的角色",
  ["#1999-yiqing-use-basic"] = "移情：视为使用一张基本牌",
  ["$1999-yiqing1"] = "Oh please, I know how to use it!",
  ["$1999-yiqing2"] = "I'll be right here.",
}

local QING_MARK = "toujing_qing"

--- 判断一张牌是否带有“情”标记
---@param card Card
---@return boolean
local function hasQingMark(card)
  return card ~= nil and card:hasMark(QING_MARK) ~= nil
end

--- 获取一名角色拥有的所有“情”牌
---@param p ServerPlayer
---@param excludeHand boolean 是否排除手牌区（选择自己时手牌中的“情”牌无需获得）
---@return integer[]
local function getQingCardsOfPlayer(p, excludeHand)
  local cards = {}
  local areas = excludeHand and { Player.Equip, Player.Judge } or { Player.Hand, Player.Equip, Player.Judge }
  for _, area in ipairs(areas) do
    for _, id in ipairs(p:getCardIds(area)) do
      if hasQingMark(Fk:getCardById(id, true)) then
        table.insert(cards, id)
      end
    end
  end
  return cards
end

--- 获取拥有“情”牌的角色
---@param room Room
---@param player ServerPlayer
---@return ServerPlayer[]
local function getQingTargets(room, player)
  local targets = {}
  for _, p in ipairs(room.alive_players) do
    if #getQingCardsOfPlayer(p, p == player) > 0 then
      table.insert(targets, p)
    end
  end
  return targets
end

--- 令一名角色视为使用一张基本牌（牌名与目标由其自己选择）
---@param room Room
---@param user ServerPlayer
---@param skillName string
---@return boolean 是否成功使用
local function useBasicCard(room, user, skillName)
  local names = {}
  for _, name in ipairs(Fk:getAllCardNames("b")) do
    local card = Fk:cloneCard(name)
    card.skillName = skillName
    local extra_data = { bypass_times = true }
    if name == "analeptic" then
      extra_data.analepticRecover = true
    end
    if #card:getAvailableTargets(user, extra_data) > 0 then
      table.insert(names, name)
    end
  end
  if #names == 0 then return false end

  local use = room:askToUseVirtualCard(user, {
    name = names,
    skill_name = skillName,
    prompt = "#1999-yiqing-use-basic",
    cancelable = true,
    skip = true,
    extra_data = { bypass_times = true },
  })
  if use then
    use.extra_data = { bypass_times = true }
    if use.card.trueName == "analeptic" then
      use.extra_data.analepticRecover = true
    end
    room:useCard(use)
    return true
  end
  return false
end

-- 分支1：其他角色进入濒死状态时
yiqing:addEffect(fk.EnterDying, {
  anim_type = "support",
  can_trigger = function(self, event, target, player, data)
    -- 没有牌则无法发动
    return target ~= player and player:hasSkill(yiqing.name) and #player:getCardIds("he") > 0
  end,
  on_cost = function(self, event, target, player, data)
    local room = player.room
    if not room:askToSkillInvoke(player, {
      skill_name = yiqing.name,
      prompt = "#1999-yiqing-invoke1::" .. target.id,
    }) then
      return false
    end
    local all = player:getCardIds("he")
    if #all == 0 then return false end
    local cards = room:askToChooseCards(player, {
      target = player,
      flag = "he",
      min = 1,
      max = #all,
      skill_name = yiqing.name,
      prompt = "#1999-yiqing-choose-cards",
      cancelable = false,
    })
    if #cards == 0 then return false end
    event:setCostData(self, { cards = cards })
    return true
  end,
  on_use = function(self, event, target, player, data)
    local room = player.room
    player:broadcastSkillInvoke(yiqing.name, table.random { 1, 2 })
    local cards = event:getCostData(self).cards or {}
    if #cards > 0 then
      room:moveCardTo(cards, Card.PlayerHand, target, fk.ReasonGive, yiqing.name, nil, false, player)
    end
    if not target.dead then
      useBasicCard(room, target, yiqing.name)
    end
    -- 只要发动了移情，无论如何你都要受到一点无来源的伤害
    if not player.dead then
      room:damage({
        from = nil,
        to = player,
        damage = 1,
        damageType = fk.NormalDamage,
        skillName = yiqing.name,
      })
    end
  end,
})

-- 分支2：你进入濒死状态时
yiqing:addEffect(fk.EnterDying, {
  anim_type = "support",
  can_trigger = function(self, event, target, player, data)
    -- 需要同时满足：进入濒死的是你，且场上存在有“情”牌的角色
    return target == player and player:hasSkill(yiqing.name) and #getQingTargets(player.room, player) > 0
  end,
  on_cost = function(self, event, target, player, data)
    local room = player.room
    local targets = getQingTargets(room, player)
    if #targets == 0 then return false end
    local tos = room:askToChoosePlayers(player, {
      targets = targets,
      min_num = 1,
      max_num = 1,
      skill_name = yiqing.name,
      prompt = "#1999-yiqing-choose",
      cancelable = true,
    })
    if #tos > 0 then
      event:setCostData(self, { tos = tos })
      return true
    end
    return false
  end,
  on_use = function(self, event, target, player, data)
    local room = player.room
    player:broadcastSkillInvoke(yiqing.name, table.random { 1, 2 })
    local tos = event:getCostData(self).tos or {}
    local cards = {}
    if #tos > 0 then
      local to = tos[1]
      if to and not to.dead then
        cards = getQingCardsOfPlayer(to, to == player)
        if #cards > 0 then
          room:moveCardTo(cards, Card.PlayerHand, player, fk.ReasonPrey, yiqing.name, nil, true, player)
        end
      end
    end
    -- 若没有获得“情”牌，则没有使用基本牌的后继
    if #cards > 0 and not player.dead then
      useBasicCard(room, player, yiqing.name)
    end
  end,
})

return yiqing
