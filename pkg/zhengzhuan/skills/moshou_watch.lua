-- 墨守 的计数/生效维护（隐藏锁定技，服务器端）
-- 维护每名角色的 moshou_active / moshou_cap / moshou_used 标记；标记会同步到客户端供 prohibitUse 使用。
local moshou_watch = fk.CreateSkill {
  name = "#1999-moshou_watch",
  tags = { Skill.Compulsory },
}

local function findOwner(room)
  for _, p in ipairs(room.alive_players) do
    if p:hasSkill("1999-moshou") then
      return p
    end
  end
  return nil
end

--- 重新计算：谁受墨守限制、其上限是多少
function MoshouRecompute(room)
  local owner = findOwner(room)
  local players = room.alive_players
  local n = #players
  local up, down
  if owner and n >= 2 then
    local idx
    for i, p in ipairs(players) do
      if p == owner then idx = i break end
    end
    if idx then
      up = players[(idx - 2) % n + 1] -- 上家
      down = players[idx % n + 1]     -- 下家
    end
  end
  for _, p in ipairs(players) do
    local active = false
    local cap = 0
    if owner and p ~= owner and up and (p == up or p == down)
      and (owner:getMark("moshou_off") or 0) == 0 and room.current ~= owner then
      active = true
      if room.current == p then
        cap = p.hp                 -- 其回合内：体力值
      else
        cap = p.maxHp - p.hp       -- 其回合外：已损失体力值
      end
    end
    room:setPlayerMark(p, "moshou_active", active and 1 or 0)
    if active then
      room:setPlayerMark(p, "moshou_cap", cap)
    end
  end
end

local function recomputeSpec()
  return {
    global = true,
    mute = true,
    no_indicate = true,
    can_trigger = function(self, event, target, player, data)
      return player:hasSkill("1999-moshou")
    end,
    on_use = function(self, event, target, player, data)
      MoshouRecompute(player.room)
    end,
  }
end

-- 回合开始：清零本回合已用牌数，并重新计算各人是否受限/上限
moshou_watch:addEffect(fk.TurnStart, {
  global = true,
  mute = true,
  no_indicate = true,
  can_trigger = function(self, event, target, player, data)
    return player:hasSkill("1999-moshou")
  end,
  on_use = function(self, event, target, player, data)
    local room = player.room
    for _, p in ipairs(room.alive_players) do
      room:setPlayerMark(p, "moshou_used", 0)
    end
    MoshouRecompute(room)
  end,
})

-- 回合结束：清理缄诗相关标记 + 重新计算墨守
moshou_watch:addEffect(fk.TurnEnd, {
  global = true,
  mute = true,
  no_indicate = true,
  can_trigger = function(self, event, target, player, data)
    return player:hasSkill("1999-moshou")
  end,
  on_use = function(self, event, target, player, data)
    local room = player.room
    room:setPlayerMark(player, "jianshi_used_turn", 0)
    room:setPlayerMark(player, "moshou_off", 0)
    for _, p in ipairs(room.alive_players) do
      if p:getMark("jianshi_ban_name") ~= "" then
        room:setPlayerMark(p, "jianshi_ban_name", 0)
      end
    end
    MoshouRecompute(room)
  end,
})

moshou_watch:addEffect(fk.GameStart, recomputeSpec())
moshou_watch:addEffect(fk.HpChanged, recomputeSpec())
moshou_watch:addEffect(fk.MaxHpChanged, recomputeSpec())

-- 每有一张牌使用完成（含装备），给“当前受墨守限制”的使用者累计 +1
moshou_watch:addEffect(fk.CardUseFinished, {
  global = true,
  mute = true,
  no_indicate = true,
  can_trigger = function(self, event, target, player, data)
    return player:hasSkill("1999-moshou") and data and data.from
  end,
  on_use = function(self, event, target, player, data)
    local from = data.from
    if from and not from.dead and (from:getMark("moshou_active") or 0) > 0 then
      player.room:setPlayerMark(from, "moshou_used", (from:getMark("moshou_used") or 0) + 1)
    end
  end,
})

return moshou_watch
