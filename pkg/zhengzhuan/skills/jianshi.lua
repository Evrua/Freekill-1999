-- 十四行诗 · 缄诗（触发技，每回合限一次）
-- 当一名其他角色发动“主技能”时：可终止本次（data.prevented=true），并令其该技能本回合“失效”（invalidity，参考缠怨）；
-- 若在他人回合发动，则令墨守本回合失效；然后本人可选视为使用一张基本牌。
-- 回合结束由隐藏强制技 #1999-moshou_watch 清理相关标记。

local jianshi = fk.CreateSkill {
  name = "1999-jianshi",
}

Fk:loadTranslationTable {
  ["1999-jianshi"] = "缄诗",
  [":1999-jianshi"] = "每回合限一次，当一名其他角色发动技能时，你可以终止其发动的技能并令此技能失效直到本回合结束，然后你可以视为使用一张基本牌。",
  ["#1999-jianshi-use"] = "缄诗：视为使用一张基本牌",
}

-- 技能失效：对任何角色，其身上被标记为“jianshi_ban_name”的技能本回合失效
jianshi:addEffect("invalidity", {
  recheck_invalidity = true,
  invalidity_func = function(self, from, skill)
    local name = from:getMark("jianshi_ban_name")
    return name and name ~= "" and skill.name == name and skill:isPlayerSkill(from)
  end,
})

-- 触发：其他角色发动主技能时
jianshi:addEffect(fk.SkillEffect, {
  can_trigger = function(self, event, target, player, data)
    if not player:hasSkill("1999-jianshi") then return false end
    if (player:getMark("jianshi_used_turn") or 0) > 0 then return false end
    local caster = data.who
    if not caster or caster == player or caster.dead then return false end
    local skill = data.skill
    if not skill or skill.is_delay_effect then return false end
    local skelName = skill:getSkeleton().name
    if not skelName or skelName:startsWith("#") then return false end -- 排除内部子效果/隐藏技
    if skelName == "1999-jianshi" or skelName == "1999-moshou" then return false end
    if not caster:hasSkill(skelName) then return false end -- 必须是该角色拥有的技能
    return true
  end,
  on_use = function(self, event, target, player, data)
    local room = player.room
    local caster = data.who
    local skill = data.skill
    local skelName = skill and skill:getSkeleton().name
    -- 终止本次
    data.prevented = true
    -- 令该角色该技能本回合失效
    room:setPlayerMark(caster, "jianshi_ban_name", skelName or skill.name)
    -- 每回合限一次
    room:setPlayerMark(player, "jianshi_used_turn", 1)
    -- 他人回合发动 → 墨守本回合失效
    if room.current ~= player then
      room:setPlayerMark(player, "moshou_off", 1)
      if MoshouRecompute then MoshouRecompute(room) end
    end
    -- 可选：视为使用一张基本牌
    local names = {}
    for _, name in ipairs(Fk:getAllCardNames("b")) do
      local card = Fk:cloneCard(name)
      if #card:getAvailableTargets(player, { bypass_times = true }) > 0 then
        table.insert(names, name)
      end
    end
    if #names > 0 then
      local use = room:askToUseVirtualCard(player, {
        name = names,
        skill_name = "1999-jianshi",
        prompt = "#1999-jianshi-use",
        cancelable = true,
        skip = true,
        extra_data = { bypass_times = true },
      })
      if use then
        use.extra_data = use.extra_data or {}
        use.extra_data.bypass_times = true
        room:useCard(use)
      end
    end
  end,
})

return jianshi
