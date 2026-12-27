-- SPDX-License-Identifier: GPL-3.0-or-later

local extension = Package:new("zhengzhuan")
extension.extensionName = "Freekill-1999"

extension:loadSkillSkelsByPath("./packages/Freekill-1999/pkg/zhengzhuan/skills")

Fk:loadTranslationTable {
  ["zhengzhuan"] = "正传",
  ["shengluofu"] = "圣洛夫基金会",
}

General:new(extension, "kakaniya", "shengluofu", 4, 4, General.Female):addSkills {
  "1999-toujing",
  "1999-qianshi",
  "1999-yiqing",
}

Fk:loadTranslationTable {
  ["kakaniya"] = "卡卡尼亚",
  ["illustrator:kakaniya"] = "1999",
  ["designer:kakaniya"] = "1999",
  ["~kakaniya"] = "Those who look outside see their dreams.",
}

General:new(extension, "s37", "qun", 3, 3, General.Female):addSkills {
  "1999-zuozheng",
  "1999-kanwu",
}

Fk:loadTranslationTable {
  ["s37"] = "37",
  ["illustrator:s37"] = "1999",
  ["designer:s37"] = "1999",
  ["~s37"] = "A perfect argument!",
}

General:new(extension, "nuodika", "qun", 3, 4, General.Female):addSkills {
  "1999-shengji",
  "1999-xinxue",
}

Fk:loadTranslationTable {
  ["nuodika"] = "诺谛卡",
  ["illustrator:nuodika"] = "1999",
  ["designer:nuodika"] = "1999",
  ["~nuodika"] = "……",
}

General:new(extension, "shisihangshi", "shengluofu", 3, 3, General.Female):addSkills {
  "1999-jianshi",
  "1999-moshou",
}

Fk:loadTranslationTable {
  ["shisihangshi"] = "十四行诗",
  ["illustrator:shisihangshi"] = "1999",
  ["designer:shisihangshi"] = "1999",
  ["~shisihangshi"] = "……",
}

General:new(extension, "xingti", "qun", 3, 3, General.Female):addSkills {
  "1999-zaodong",
  "1999-kuanghuan",
  "1999-shanyao",
}

Fk:loadTranslationTable {
  ["xingti"] = "星锑",
  ["illustrator:xingti"] = "1999",
  ["designer:xingti"] = "1999",
  ["~xingti"] = "……",
}

return extension
