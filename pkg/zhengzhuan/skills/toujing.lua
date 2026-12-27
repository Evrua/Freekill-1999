local toujing = fk.CreateSkill {
  name = "1999-toujing",
  tags = { Skill.Compulsory },
}

Fk:loadTranslationTable {
  ["1999-toujing"] = "透镜",
  [":1999-toujing"] = "锁定技，你的牌进入其他角色手牌区时标记为“情”，其他角色使用“情”牌不能指定你为目标。",
  ["@toujing_qing-inhand"] = "情",
  ["toujing_qing-inhand"] = "情",
  ["$1999-toujing1"] = "A simple arcane trick.",
  ["$1999-toujing2"] = "Didn't see that coming, did you?",
}

-- 显示标记：仅在手牌区显示“情”
local QING_SHOW_MARK = "@toujing_qing-inhand"
-- 逻辑标记：牌在手牌/装备/判定区时保留，离开这些区域（如进入弃牌堆）时由引擎自动清除
local QING_LOGIC_MARK = "toujing_qing-inarea"
local QING_AREAS = { Player.Hand, Player.Equip, Player.Judge, Card.Processing }

-- 判断一张牌（含转化牌的子卡）是否带有“情”标记。
-- 注意：客户端只同步了 @ 开头的显示标记（且仅同步给卡卡尼亚与持牌者），
-- 因此这里必须同时识别 @toujing_qing-inhand，否则客户端选目标时 isProhibited 会失效。
local function isQingCard(card)
  if not card then return false end
  if card:hasMark("toujing_qing") or card:hasMark("@toujing_qing") then return true end
  for _, id in ipairs(card.subcards) do
    local c = Fk:getCardById(id)
    if c and (c:hasMark("toujing_qing") or c:hasMark("@toujing_qing")) then return true end
  end
  return false
end

toujing:addEffect(fk.AfterCardsMove, {
  can_trigger = function(self, event, target, player, data)
    if not player:hasSkill(toujing.name) then return false end
    for _, move in ipairs(data) do
      -- 卡卡尼亚的牌进入处理区（如交换中转），先打逻辑标记；正常使用/打出不算“情”
      if move.from == player and move.toArea == Card.Processing
        and move.moveReason ~= fk.ReasonUse and move.moveReason ~= fk.ReasonResponse then
        return true
      end
      if move.to and move.to ~= player and move.toArea == Card.PlayerHand then
        if move.from == player then return true end
        -- “情”牌在非卡卡尼亚的角色之间流转时，需要把可见标记重新同步给新的持牌者
        for _, info in ipairs(move.moveInfo) do
          local card = Fk:getCardById(info.cardId, true)
          if card and card:hasMark(QING_LOGIC_MARK) then return true end
        end
      end
    end
    return false
  end,
  on_use = function(self, event, target, player, data)
    local room = player.room
    local playedVoice = false
    for _, move in ipairs(data) do
      if move.from == player and move.toArea == Card.Processing
        and move.moveReason ~= fk.ReasonUse and move.moveReason ~= fk.ReasonResponse then
        for _, info in ipairs(move.moveInfo) do
          local card = Fk:getCardById(info.cardId, true)
          if card then
            card:setMark(QING_LOGIC_MARK, QING_AREAS)
          end
        end
      elseif move.to and move.to ~= player and move.toArea == Card.PlayerHand then
        if not playedVoice then
          player:broadcastSkillInvoke(toujing.name, table.random { 1, 2 })
          playedVoice = true
        end
        for _, info in ipairs(move.moveInfo) do
          local card = Fk:getCardById(info.cardId, true)
          if card and (move.from == player or card:hasMark(QING_LOGIC_MARK)) then
            card:setMark(QING_SHOW_MARK, 1)
            card:setMark(QING_LOGIC_MARK, QING_AREAS)
            -- 仅卡卡尼亚与牌所在手牌区的角色可见
            room:doBroadcastNotify("SetCardMark", { card.id, QING_SHOW_MARK, 1 }, { player, move.to })
          end
        end
      end
    end
  end,
})

toujing:addEffect("prohibit", {
  is_prohibited = function(self, from, to, card)
    if not from or from == to then return false end
    if from:hasSkill(toujing.name) then return false end -- 卡卡尼亚自己使用牌不受此限制
    if to:hasSkill(toujing.name) and isQingCard(card) then
      return true
    end
    return false
  end,
})

-- 回归测试：卡卡尼亚的牌经处理区中转进入其他角色手牌区后仍带“情”标记（如娴辅交换）
-- 注意：card.mark 读取依赖 Fk:currentRoom()，断言所用状态必须在 runInRoom 内捕获
toujing:addTest(function(room, me)
  local other = room.players[2]
  local myCard = room:printCard("slash")
  local otherCard = room:printCard("slash")
  local state = {}
  FkTest.runInRoom(function()
    room:handleAddLoseSkills(me, "1999-toujing")
    room:handleAddLoseSkills(me, "-jianxiong|-hujia")
    room:obtainCard(me, myCard)
    room:obtainCard(other, otherCard)
    room:swapCards(me, { { me, { myCard.id } }, { other, { otherCard.id } } }, "toujing_test")
    -- 卡卡尼亚的牌进入他人手牌区，带“情”标记
    state.area = room:getCardArea(myCard.id)
    state.owner = room:getCardOwner(myCard.id)
    state.qing = Fk:getCardById(myCard.id):hasMark("toujing_qing") ~= nil
    state.qingShow = Fk:getCardById(myCard.id):hasMark("@toujing_qing") ~= nil
    -- 对方的牌进入卡卡尼亚手牌区，不带标记
    state.otherOwner = room:getCardOwner(otherCard.id)
    state.otherQing = Fk:getCardById(otherCard.id):hasMark("toujing_qing") ~= nil
    -- “情”牌不能指定卡卡尼亚为目标
    state.prohibited = other:isProhibited(me, Fk:getCardById(myCard.id))
  end)
  lu.assertEquals(state.area, Card.PlayerHand)
  lu.assertEquals(state.owner and state.owner.id, other.id)
  lu.assertIsTrue(state.qing)
  lu.assertIsTrue(state.qingShow)
  lu.assertEquals(state.otherOwner and state.otherOwner.id, me.id)
  lu.assertIsFalse(state.otherQing)
  lu.assertIsTrue(state.prohibited)
end)

-- 补充回归：任意“经处理区中转进入他人手牌”的移牌路径都应保留“情”标记（不依赖具体封装），
-- 且进入弃牌堆时 -inarea 逻辑标记应被引擎清除
toujing:addTest(function(room, me)
  local other = room.players[2]
  local card = room:printCard("slash")
  local state = {}
  FkTest.runInRoom(function()
    room:handleAddLoseSkills(me, "1999-toujing")
    room:handleAddLoseSkills(me, "-jianxiong|-hujia")
    room:obtainCard(me, card)
    -- 手工两段移牌：手牌 -> 处理区 -> 他人手牌
    room:moveCards({
      from = me, ids = { card.id }, toArea = Card.Processing,
      moveReason = fk.ReasonExchange, proposer = me, skillName = "toujing_test",
    })
    room:moveCards({
      ids = { card.id }, fromArea = Card.Processing, to = other, toArea = Card.PlayerHand,
      moveReason = fk.ReasonExchange, proposer = me, skillName = "toujing_test",
    })
    state.owner = room:getCardOwner(card.id)
    state.qing = Fk:getCardById(card.id):hasMark("toujing_qing") ~= nil
    -- 再移入弃牌堆：-inarea 逻辑标记应被清除
    room:moveCardTo(card.id, Card.DiscardPile, nil, fk.ReasonPutIntoDiscardPile, "toujing_test")
    state.area = room:getCardArea(card.id)
    state.qingAfterDiscard = Fk:getCardById(card.id):hasMark("toujing_qing") ~= nil
  end)
  lu.assertEquals(state.owner and state.owner.id, other.id)
  lu.assertIsTrue(state.qing)
  lu.assertEquals(state.area, Card.DiscardPile)
  lu.assertIsFalse(state.qingAfterDiscard)
end)

return toujing
