local toujing = fk.CreateSkill {
  name = "toujing",
  tags = { Skill.Compulsory },
}

Fk:loadTranslationTable {
  ["toujing"] = "透镜",
  [":toujing"] = "锁定技，你的牌进入其他角色手牌区时标记为“情”，其他角色使用“情”牌不能指定你为目标。",
  ["@toujing_qing-inhand"] = "情",
  ["toujing_qing-inhand"] = "情",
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
      -- 卡卡尼亚的牌进入处理区（如交换中转），先打逻辑标记，等进入其他角色手牌区时再同步
      if move.from == player and move.toArea == Card.Processing then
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
    for _, move in ipairs(data) do
      if move.from == player and move.toArea == Card.Processing then
        for _, info in ipairs(move.moveInfo) do
          local card = Fk:getCardById(info.cardId, true)
          if card then
            card:setMark(QING_LOGIC_MARK, QING_AREAS)
          end
        end
      elseif move.to and move.to ~= player and move.toArea == Card.PlayerHand then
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
    if to:hasSkill(toujing.name) and from ~= to and isQingCard(card) then
      return true
    end
  end,
})

return toujing
