-- 星锑 · 躁动（1999-zaodong）+ 星锑共享工具
Xingti = Xingti or {}

function Xingti.isLightningCard(c)
  if not c then return false end
  local n, tn = c.name, c.trueName
  return n == "lightning" or n == "1999_lightning" or tn == "lightning" or tn == "1999_lightning"
end

function Xingti.isLightningById(id)
  return Xingti.isLightningCard(Fk:getCardById(id))
end

function Xingti.countJudgeLightning(room)
  local n = 0
  for _, p in ipairs(room.alive_players) do
    for _, id in ipairs(p:getCardIds("j")) do
      if Xingti.isLightningById(id) then n = n + 1 end
    end
  end
  return n
end

function Xingti.judgeLightnings(player)
  local ids = {}
  for _, id in ipairs(player:getCardIds("j")) do
    if Xingti.isLightningById(id) then table.insert(ids, id) end
  end
  return ids
end

function Xingti.findLightningInPiles(room)
  for _, id in ipairs(room.draw_pile) do
    if Xingti.isLightningById(id) then return id end
  end
  for _, id in ipairs(room.discard_pile) do
    if Xingti.isLightningById(id) then return id end
  end
  return nil
end

--- 共同计入的真实结算：judgeWho 已按标准结算；对其余“计入者”按同一结果各自结算
function Xingti.settleShared(room, judgeWho, result)
  local list = judgeWho:getMark("xingti_shared")
  room:setPlayerMark(judgeWho, "xingti_shared", 0)
  if type(list) ~= "table" then return end
  -- 先快照所有参与者及其闪电，避免中途有人死亡导致后续参与者结算被跳过/终止
  local targets = {}
  for _, pid in ipairs(list) do
    local p = room:getPlayerById(pid)
    if p and p ~= judgeWho and not p.dead then
      table.insert(targets, { p = p, lts = Xingti.judgeLightnings(p) })
    end
  end
  for _, t in ipairs(targets) do
    local p = t.p
    local lts = t.lts
    if not p.dead then
      pcall(function()
        if result then
          local dmg = 3
          if (p:getMark("xingti_star_minus") or 0) > 0 then
            dmg = dmg - 1
            room:setPlayerMark(p, "xingti_star_minus", 0)
          end
          room:damage { to = p, damage = dmg, damageType = fk.ThunderDamage, skillName = "1999-zaodong" }
          if #lts > 0 and not p.dead then
            room:moveCards { ids = lts, toArea = Card.DiscardPile, moveReason = fk.ReasonPut }
          end
        else
          for _, id in ipairs(lts) do
            if not p.dead then
              local nxt = p:getNextAlive()
              if nxt and not nxt:isProhibitedTarget(Fk:getCardById(id)) then
                room:moveCards { ids = { id }, to = nxt, toArea = Card.PlayerJudge, moveReason = fk.ReasonPut }
              end
            end
          end
        end
      end)
    end
  end
end

local zaodong = fk.CreateSkill {
  name = "1999-zaodong",
  derived_piles = { "1999_xingti_lightning" },
  tags = { Skill.Compulsory },
}

Fk:loadTranslationTable {
  ["1999-zaodong"] = "躁动",
  [":1999-zaodong"] = "分发起始手牌后，你从游戏外将一张【闪电】随机置入牌堆。每个准备阶段，你从牌堆、弃牌堆中获得一张【闪电】，然后你可以使用此次获得的【闪电】。",
  ["#1999-zaodong-use"] = "躁动：是否使用此次获得的【闪电】？",
  ["1999_xingti_lightning"] = "1999衍生牌",
}

-- 技能是否有效（未被失效/锁定）
local function zaodongOK(player)
  if not player:hasSkill("1999-zaodong") then return false end
  local sk = Fk.skills["1999-zaodong"]
  return (not sk) or sk:isEffectable(player)
end

-- 开局：从游戏外造一张 ♠5 闪电洗入牌堆
zaodong:addEffect(fk.GameStart, {
  global = true,
  mute = true,
  no_indicate = true,
  can_trigger = function(self, event, target, player, data)
    return zaodongOK(player)
  end,
  on_use = function(self, event, target, player, data)
    local room = player.room
    if not Fk.all_card_types["1999_lightning"] then return end
    local ids = room:prepareDeriveCards({ { "1999_lightning", Card.Spade, 5 } }, "1999_xingti_lightning")
    if ids and #ids > 0 then
      room:changeCardArea(ids, Card.DrawPile)
    end
  end,
})

-- 准备阶段（含其他角色的准备阶段）：从牌堆/弃牌堆获得一张闪电，然后可使用
zaodong:addEffect(fk.EventPhaseStart, {
  global = true,
  can_trigger = function(self, event, target, player, data)
    return target and target.phase == Player.Start and not player.dead and zaodongOK(player)
  end,
  on_use = function(self, event, target, player, data)
    local room = player.room
    local id = Xingti.findLightningInPiles(room)
    if not id then return end
    room:obtainCard(player, id, false, fk.ReasonPrey)
    if player.dead then return end
    -- 自身判定区已有闪电则不再重复使用（避免两张闪电）
    if #Xingti.judgeLightnings(player) > 0 then return end
    if room:askToSkillInvoke(player, { skill_name = "1999-zaodong", prompt = "#1999-zaodong-use" }) then
      room:useCard({ from = player, tos = { player }, card = Fk:getCardById(id, true) })
    end
  end,
})

-- 共享判定结算（真实各自结算）
zaodong:addEffect(fk.FinishJudge, {
  global = true,
  mute = true,
  no_indicate = true,
  can_trigger = function(self, event, target, player, data)
    return zaodongOK(player)
      and data.reason == "lightning"
      and type(target:getMark("xingti_shared")) == "table"
  end,
  on_use = function(self, event, target, player, data)
    Xingti.settleShared(player.room, target, data:matchPattern())
  end,
})

return zaodong
