local zuozheng = fk.CreateSkill {
  name = "1999-zuozheng",
}

Fk:loadTranslationTable {
  ["1999-zuozheng"] = "佐证",
  [":1999-zuozheng"] = "其他角色于回合外使用牌后，你可以获得牌堆中一张与此牌类型相同的牌，然后你可以视为使用一张与此牌类型相同牌。若是该角色本回合首次使用牌，你可以令其选择是否使用一张牌。",
  ["#1999-zuozheng-invoke"] = "佐证：是否发动佐证？",
  ["#1999-zuozheng-use"] = "佐证：选择一张同类型牌视为使用",
  ["#1999-zuozheng-invoke2"] = "佐证：是否令 %dest 选择是否使用一张牌？",
  ["#1999-zuozheng-use2"] = "佐证：你可以使用一张牌",
  ["$1999-zuozheng1"] = "Given that ...",
  ["$1999-zuozheng2"] = "It could be found ...",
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
      prompt = "#1999-zuozheng-invoke",
    })
  end,
  on_use = function(self, event, target, player, data)
    local room = player.room
    player:broadcastSkillInvoke(zuozheng.name, table.random { 1, 2 })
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
        prompt = "#1999-zuozheng-use",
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
        prompt = "#1999-zuozheng-invoke2::" .. target.id,
      }) then
        player:broadcastSkillInvoke(zuozheng.name, table.random { 1, 2 })
        room:askToPlayCard(target, {
          skill_name = zuozheng.name,
          prompt = "#1999-zuozheng-use2",
          extra_data = {
            bypass_times = true,
            extraUse = true,
          },
        })
      end
    end
  end,
})

-- 回归测试：视为使用牌不受次数限制（extraUse/bypass_times 必须传递给两次询问）
-- 做法：仿官方 1v3 测试，覆写 Room 交互方法，确定性捕获参数
zuozheng:addTest(function(room, me)
  local other = room.players[2]
  local state = { invoked = 0, virtualArgs = nil, playArgs = nil, handBefore = nil, handAfter = nil }
  local slash = room:printCard("slash")
  FkTest.runInRoom(function()
    room:handleAddLoseSkills(me, "1999-zuozheng")
    room:handleAddLoseSkills(me, "-jianxiong|-hujia")
    room:obtainCard(other, slash)
    state.handBefore = me:getHandcardNum()
    local origInvoke = room.askToSkillInvoke
    function room:askToSkillInvoke(p, params)
      if params and params.skill_name == zuozheng.name then
        state.invoked = state.invoked + 1
        return true
      end
      return origInvoke(self, p, params)
    end
    local origVirtual = room.askToUseVirtualCard
    function room:askToUseVirtualCard(p, params)
      state.virtualArgs = params
      return nil -- 取消，跳过实际视为使用
    end
    local origPlay = room.askToPlayCard
    function room:askToPlayCard(p, params)
      state.playArgs = params
      return nil
    end
    -- 在一个回合事件内，other 于回合外（非当前角色）使用杀触发佐证
    local origTrigger = room.logic.trigger
    room.logic.trigger = function(self, event, target, data, ...)
      if event == fk.TurnStart then
        room:useVirtualCard("slash", nil, other, { me })
      end
      return origTrigger(self, event, target, data, ...)
    end
  end)
  FkTest.runInRoom(function()
    local turn = TurnData:new(me, "game_rule", {})
    GameEvent.Turn:create(turn):exec()
  end)
  FkTest.runInRoom(function()
    room.logic.trigger = origTrigger
    room.askToSkillInvoke = origInvoke
    room.askToUseVirtualCard = origVirtual
    room.askToPlayCard = origPlay
    state.handAfter = me:getHandcardNum()
  end)
  -- ①发动询问与③invoke2 都询问过
  lu.assertEquals(state.invoked, 2)
  -- 步骤②：同类型牌名里有杀，且 extra_data 带无次数限制标记
  lu.assertNotIsNil(state.virtualArgs)
  lu.assertIsTrue(table.contains(state.virtualArgs.name or {}, "slash"))
  lu.assertEquals(state.virtualArgs.extra_data and state.virtualArgs.extra_data.bypass_times, true)
  lu.assertEquals(state.virtualArgs.extra_data and state.virtualArgs.extra_data.extraUse, true)
  -- 步骤③：askToPlayCard 同样带无次数限制标记
  lu.assertNotIsNil(state.playArgs)
  lu.assertEquals(state.playArgs.extra_data and state.playArgs.extra_data.bypass_times, true)
  lu.assertEquals(state.playArgs.extra_data and state.playArgs.extra_data.extraUse, true)
  -- ① 从牌堆获得了一张同类型牌
  lu.assertEquals(state.handAfter - state.handBefore, 1)
end)

return zuozheng
