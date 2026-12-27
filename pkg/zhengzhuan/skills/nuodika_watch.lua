-- 诺谛卡 · 隐藏锁定技能：后台“失去牌计数（静默） + 阈值触发（手动询问） + 阳护盾 + 状态初始化”
-- 关键：mute / no_indicate 必须写在【效果 spec（第 2 参数）】里（fk_ex.lua:38-39 才读取），
--       触发时不弹技能名/不播音效/不画指示线，纯后台计数。
-- 技能名以 # 开头，配合 Player:getSkillNameList 过滤，不出现在技能栏。
-- 通过生祭的 add_skills 获得本技能。

local nuodika_watch = fk.CreateSkill {
  name = "#1999-nuodika_watch",
  tags = { Skill.Compulsory },
}

-- 失去牌：静默累加两个计数并刷新显示，然后交给 Nuodika.offer 判断阈值
nuodika_watch:addEffect(fk.AfterCardsMove, {
  global = true,
  mute = true,
  no_indicate = true,
  can_trigger = function(self, event, target, player, data)
    return player:hasSkill("1999-shengji")
      and Nuodika.countLostCards(data, player) > 0
  end,
  on_use = function(self, event, target, player, data)
    local lost = Nuodika.countLostCards(data, player)
    if lost <= 0 then return end
    player.room:setPlayerMark(player, Nuodika.COUNT_CARDS,
      player:getMark(Nuodika.COUNT_CARDS) + lost)
    player.room:setPlayerMark(player, Nuodika.COUNT_TIMES,
      player:getMark(Nuodika.COUNT_TIMES) + 1)
    Nuodika.updateProg(player)
    -- 只有在未处于 offer 结算中时才发起触发（offer 内的插入移牌仅计数，由外层循环继续判断）
    if player:getMark(Nuodika.BUSY) == 0 then
      Nuodika.offer(player.room, player, 0)
    end
  end,
})

-- 生祭·阳的护盾：本回合下一次受到的伤害被防止（锁定，静默）
nuodika_watch:addEffect(fk.DamageInflicted, {
  anim_type = "defensive",
  mute = true,
  no_indicate = true,
  can_trigger = function(self, event, target, player, data)
    return target == player and player:hasSkill("1999-shengji") and player:getMark(Nuodika.SHIELD) > 0
  end,
  on_use = function(self, event, target, player, data)
    local room = player.room
    room:setPlayerMark(player, Nuodika.SHIELD, 0)
    data:preventDamage()
  end,
})

-- 回合结束清除未用掉的护盾（本回合有效）
nuodika_watch:addEffect(fk.TurnEnd, {
  global = true,
  mute = true,
  no_indicate = true,
  can_trigger = function(self, event, target, player, data)
    return player:hasSkill("1999-shengji") and player:getMark(Nuodika.SHIELD) > 0
  end,
  on_use = function(self, event, target, player, data)
    player.room:setPlayerMark(player, Nuodika.SHIELD, 0)
  end,
})

-- 开局初始化：生祭为阳，并刷新计数显示
nuodika_watch:addEffect(fk.GameStart, {
  global = true,
  mute = true,
  no_indicate = true,
  can_trigger = function(self, event, target, player, data)
    return player:hasSkill("1999-shengji")
  end,
  on_use = function(self, event, target, player, data)
    Nuodika.setState(player, 0)
    Nuodika.updateProg(player)
  end,
})

-- 体力值变化：实时刷新阈值显示，并重新判定阈值触发（体力下降使 x 变小可能立即达标）
nuodika_watch:addEffect(fk.HpChanged, {
  global = true,
  mute = true,
  no_indicate = true,
  can_trigger = function(self, event, target, player, data)
    return target == player and player:hasSkill("1999-shengji")
  end,
  on_use = function(self, event, target, player, data)
    Nuodika.updateProg(player)
    if player:getMark(Nuodika.BUSY) == 0 then
      Nuodika.offer(player.room, player, 0)
    end
  end,
})

-- 体力上限变化：y 变化，刷新显示并重新判定
nuodika_watch:addEffect(fk.MaxHpChanged, {
  global = true,
  mute = true,
  no_indicate = true,
  can_trigger = function(self, event, target, player, data)
    return target == player and player:hasSkill("1999-shengji")
  end,
  on_use = function(self, event, target, player, data)
    Nuodika.updateProg(player)
    if player:getMark(Nuodika.BUSY) == 0 then
      Nuodika.offer(player.room, player, 0)
    end
  end,
})

return nuodika_watch
