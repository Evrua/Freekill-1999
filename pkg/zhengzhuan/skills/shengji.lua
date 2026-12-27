-- 诺谛卡 · 生祭（转换技，阳/阴）+ 与薪血共享的工具
-- 说明：
--   * 生祭/薪血本身是“展示型”技能（名称/描述），真正的计数与触发逻辑放在隐藏的锁定技能 nuodika_watch.lua 中，
--     通过本技能的 add_skills 获得 —— 失去牌时【静默计数】，不会每次弹“是否发动”。
--   * 计数以单 @ 玩家标记显示在武将牌上（@@ 不显示，单 @ 才显示），格式“当前/阈值”。
--   * 转换技状态自管（不依赖引擎自动翻转），用 @nuodika_yang / @nuodika_yin 显示。
--   * Nuodika.offer：每次计数变化后结算；减阈值后若仍 ≥ 阈值，则继续发动，直到低于阈值（有循环上限保护）。

Nuodika = Nuodika or {}

Nuodika.STATE_MARK  = "nuodika_shengji_state"   -- 0=阳 1=阴（逻辑）
Nuodika.COUNT_CARDS = "nuodika_shengji_count"   -- 生祭：累计失去张数（逻辑）
Nuodika.COUNT_TIMES = "nuodika_xinxue_count"    -- 薪血：累计失去次数（逻辑）
Nuodika.SHIELD      = "nuodika_shengji_shield"  -- 阳护盾（逻辑）
Nuodika.BUSY        = "nuodika_busy"            -- 结算中标记（防止递归重入）

Nuodika.SHOW_SJ   = "@nuodika_shengji_prog"     -- 显示：生祭 当前/阈值
Nuodika.SHOW_XX   = "@nuodika_xinxue_prog"      -- 显示：薪血 当前/阈值
Nuodika.SHOW_YANG = "@nuodika_yang"
Nuodika.SHOW_YIN  = "@nuodika_yin"

--- 统计一次移牌事件中 player 失去的牌数（手牌/装备离开；判定区不算；含使用/打出）
function Nuodika.countLostCards(moves, player)
  local n = 0
  for _, move in ipairs(moves) do
    if move.from == player then
      for _, info in ipairs(move.moveInfo or {}) do
        if info.fromArea == Card.PlayerHand or info.fromArea == Card.PlayerEquip then
          n = n + 1
        end
      end
    end
  end
  return n
end

--- 生祭阴阳状态：0=阳 1=阴
function Nuodika.getState(player)
  return player:getMark(Nuodika.STATE_MARK) == 1 and 1 or 0
end

function Nuodika.setState(player, state)
  local room = player.room
  room:setPlayerMark(player, Nuodika.STATE_MARK, state)
  room:setPlayerMark(player, Nuodika.SHOW_YANG, state == 0 and 1 or 0)
  room:setPlayerMark(player, Nuodika.SHOW_YIN, state == 1 and 1 or 0)
end

function Nuodika.toggle(player)
  Nuodika.setState(player, Nuodika.getState(player) == 0 and 1 or 0)
end

--- 刷新计数显示（“当前/阈值”）
function Nuodika.updateProg(player)
  local room = player.room
  local x = math.max(1, player.hp)
  local y = player.maxHp
  local c = player:getMark(Nuodika.COUNT_CARDS)
  local t = player:getMark(Nuodika.COUNT_TIMES)
  room:setPlayerMark(player, Nuodika.SHOW_SJ, tostring(c) .. "/" .. x)
  room:setPlayerMark(player, Nuodika.SHOW_XX, tostring(t) .. "/" .. y)
end

--- 生祭·阳：获得本回合防止下一次伤害的护盾，然后失去 1 点体力
function Nuodika.doYang(room, player)
  room:setPlayerMark(player, Nuodika.SHIELD, 1)
  room:loseHp(player, 1, "1999-shengji")
end

--- 生祭·阴：重铸一张牌（手牌或装备），然后回复 1 点体力；重铸弃牌计入计数
--- 若没有牌可重铸，则跳过重铸，直接执行后半段（回复体力）
function Nuodika.doYin(room, player)
  if #player:getCardIds("he") > 0 then
    local cards = room:askToChooseCards(player, {
      target = player,
      flag = "he",
      min = 1,
      max = 1,
      skill_name = "1999-shengji",
      prompt = "#1999-shengji-recast",
      cancelable = true,
    })
    if #cards > 0 then
      room:recastCard(cards, player, "1999-shengji")
      -- 重铸造成的弃牌由 nuodika_watch 的 AfterCardsMove 自然计入（不再手动重复加）
    end
  end
  if not player.dead then
    room:recover({ who = player, num = 1, skillName = "1999-shengji" })
  end
end

--- 交换：全部手牌入弃牌堆，本回合因重铸进入弃牌堆的牌收入手牌；交换弃置计入计数
function Nuodika.exchangeRecast(room, player)
  local recastIds = {}
  local events = room.logic:getEventsOfScope(GameEvent.MoveCards, 999, function(e)
    for _, move in ipairs(e.data) do
      if move.moveReason == fk.ReasonRecast and move.toArea == Card.DiscardPile then
        return true
      end
    end
    return false
  end, Player.HistoryTurn)
  for _, e in ipairs(events) do
    for _, move in ipairs(e.data) do
      if move.moveReason == fk.ReasonRecast and move.toArea == Card.DiscardPile then
        for _, info in ipairs(move.moveInfo) do
          if room:getCardArea(info.cardId) == Card.DiscardPile then
            table.insertIfNeed(recastIds, info.cardId)
          end
        end
      end
    end
  end
  local handIds = player:getCardIds("h")
  if #handIds > 0 then
    room:moveCardTo(handIds, Card.DiscardPile, nil, fk.ReasonPutIntoDiscardPile, "1999-xinxue")
    -- 交换的失去由 nuodika_watch 的 AfterCardsMove 自然计入（不再手动重复加）
  end
  if #recastIds > 0 and not player.dead then
    room:moveCardTo(recastIds, Card.PlayerHand, player, fk.ReasonPut, "1999-xinxue", nil, true, player)
  end
  Nuodika.updateProg(player)
end

--- 执行一次“生祭效果”（按当前阴阳），并切换阴阳（不在此扣计数）
function Nuodika.executeShengji(room, player)
  if Nuodika.getState(player) == 0 then
    Nuodika.doYang(room, player)
  else
    Nuodika.doYin(room, player)
  end
  Nuodika.toggle(player)
end

--- 执行一次“薪血效果”（阳转阴 / 阴->执行一次生祭阴或阳效果，不改生祭状态）
function Nuodika.executeXinxueEffect(room, player)
  if Nuodika.getState(player) == 0 then
    Nuodika.setState(player, 1)
  else
    local c = room:askToChoice(player, {
      choices = { "阳", "阴" },
      skill_name = "1999-xinxue",
      prompt = "#1999-xinxue-choose",
    })
    if c == "阳" then
      Nuodika.doYang(room, player)
    else
      Nuodika.doYin(room, player)
    end
  end
end

--- 执行一次“薪血”（效果 + 可选交换）；返回是否交换
function Nuodika.executeXinxue(room, player, withSwap)
  Nuodika.executeXinxueEffect(room, player)
  if withSwap and not player.dead and
    room:askToSkillInvoke(player, { skill_name = "1999-xinxue", prompt = "#1999-xinxue-swap" }) then
    Nuodika.exchangeRecast(room, player)
  end
  Nuodika.updateProg(player)
end

--- 触发结算：反复处理，直到计数都低于阈值或玩家取消（有循环上限保护）
function Nuodika.offer(room, player, depth)
  if player.dead then return end
  room:setPlayerMark(player, Nuodika.BUSY, 1)
  local guard = 0
  while guard < 20 and not player.dead do
    guard = guard + 1
    local y = player.maxHp
    local sjFull = player:getMark(Nuodika.COUNT_CARDS) >= math.max(1, player.hp)
    local xxFull = player:getMark(Nuodika.COUNT_TIMES) >= y
    if not sjFull and not xxFull then break end
    if sjFull and xxFull then
      -- 两者同时满足：三选一
      local pick = room:askToChoice(player, {
        choices = { "生祭", "薪血", "取消" },
        skill_name = "1999-xinxue",
        prompt = "#1999-xinxue-postswap",
      })
      if pick == "生祭" then
        Nuodika.executeShengji(room, player)
        room:setPlayerMark(player, Nuodika.COUNT_CARDS,
          math.max(0, player:getMark(Nuodika.COUNT_CARDS) - math.max(1, player.hp)))
        if not player.dead and room:askToSkillInvoke(player, { skill_name = "1999-xinxue", prompt = "#1999-xinxue-invoke" }) then
          Nuodika.executeXinxue(room, player, true)
          room:setPlayerMark(player, Nuodika.COUNT_TIMES,
            math.max(0, player:getMark(Nuodika.COUNT_TIMES) - y))
        end
      elseif pick == "薪血" then
        Nuodika.executeXinxue(room, player, true)
        room:setPlayerMark(player, Nuodika.COUNT_TIMES,
          math.max(0, player:getMark(Nuodika.COUNT_TIMES) - y))
        if not player.dead and room:askToSkillInvoke(player, { skill_name = "1999-shengji", prompt = "#1999-shengji-invoke" }) then
          Nuodika.executeShengji(room, player)
          room:setPlayerMark(player, Nuodika.COUNT_CARDS,
            math.max(0, player:getMark(Nuodika.COUNT_CARDS) - math.max(1, player.hp)))
        end
      else
        break -- 取消：停止继续
      end
    elseif sjFull then
      if room:askToSkillInvoke(player, { skill_name = "1999-shengji", prompt = "#1999-shengji-invoke" }) then
        Nuodika.executeShengji(room, player)
      end
      room:setPlayerMark(player, Nuodika.COUNT_CARDS,
        math.max(0, player:getMark(Nuodika.COUNT_CARDS) - math.max(1, player.hp)))
    elseif xxFull then
      if room:askToSkillInvoke(player, { skill_name = "1999-xinxue", prompt = "#1999-xinxue-invoke" }) then
        Nuodika.executeXinxue(room, player, true)
      end
      room:setPlayerMark(player, Nuodika.COUNT_TIMES,
        math.max(0, player:getMark(Nuodika.COUNT_TIMES) - y))
    end
  end
  room:setPlayerMark(player, Nuodika.BUSY, 0)
  Nuodika.updateProg(player)
end

local shengji = fk.CreateSkill {
  name = "1999-shengji",
  add_skills = { "#1999-nuodika_watch" },
}

Fk:loadTranslationTable {
  ["1999-shengji"] = "生祭",
  [":1999-shengji"] = "转换技，当你每累计失去x张牌时，你可以：阳：防止你本回合下一次受到的伤害，然后失去一点体力；阴：重铸一张牌，然后回复一点体力（x为你当前体力值且至少为1）。",
  ["#1999-shengji-invoke"] = "生祭：是否发动生祭？",
  ["#1999-shengji-recast"] = "生祭：重铸一张牌",
  ["@nuodika_yang"] = "生祭·阳",
  ["@nuodika_yin"] = "生祭·阴",
  ["@nuodika_shengji_prog"] = "生祭",
}

return shengji
