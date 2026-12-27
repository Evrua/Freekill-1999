-- 星锑 · 闪耀（1999-shanyao）——非锁定；被动子技能见 shanyao_watch.lua
-- ① “使用【闪电】时可置入其他角色判定区”由隐藏强制子技 #1999-shanyao_watch 实现（自动触发，不询问是否发动）。
-- ② 当你进行【闪电】判定时，可选至多 x 名其他角色共同计入此次判定（x=场上判定区【闪电】数）。

local shanyao = fk.CreateSkill {
  name = "1999-shanyao",
  add_skills = { "#1999-shanyao_watch" },
}

Fk:loadTranslationTable {
  ["1999-shanyao"] = "闪耀",
  [":1999-shanyao"] = "你使用【闪电】时，可以将其置入其他角色的判定区内。当你进行【闪电】判定时，你可以选择至多x名其他角色共同计入此次判定（x为当前场上【闪电】数）。",
  ["#1999-shanyao-pick"] = "闪耀：选择至多x名其他角色共同计入此次【闪电】判定",
}

-- ② 自己进行【闪电】判定时（含被狂欢计入共同判定时），选至多 x 名其他角色共同计入
-- x = 场上判定区【闪电】数 + 正在判定的这张闪电
local function shanyaoIsInShared(target, player)
  if target == player then return true end
  local shared = target:getMark("xingti_shared")
  return type(shared) == "table" and table.contains(shared, player.id)
end

shanyao:addEffect(fk.StartJudge, {
  can_trigger = function(self, event, target, player, data)
    return player:hasSkill("1999-shanyao") and data.reason == "lightning"
      and shanyaoIsInShared(target, player)
  end,
  on_use = function(self, event, target, player, data)
    local room = player.room
    local x = Xingti.countJudgeLightning(room) + 1 -- +1：正在判定的这张闪电
    local exclude = { [player.id] = true }
    if target ~= player then exclude[target.id] = true end
    local others = table.filter(room.alive_players, function(p) return not exclude[p.id] end)
    if #others == 0 then return end
    local tos = room:askToChoosePlayers(player, {
      min_num = 0, max_num = math.min(x, #others), targets = others,
      skill_name = "1999-shanyao", prompt = "#1999-shanyao-pick", cancelable = true,
    })
    if tos and #tos > 0 then
      local add = {}
      for _, p in ipairs(tos) do table.insert(add, p.id) end
      if target == player then
        room:setPlayerMark(player, "xingti_shared", add)
      else
        local cur = target:getMark("xingti_shared")
        if type(cur) == "table" then
          for _, id in ipairs(add) do table.insertIfNeed(cur, id) end
          room:setPlayerMark(target, "xingti_shared", cur)
        end
      end
    end
  end,
})

return shanyao
