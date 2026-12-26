-- SPDX-License-Identifier: GPL-3.0-or-later

local extension = Package:new("zhengzhuan")
extension.extensionName = "Freekill-1999"

extension:loadSkillSkelsByPath("./packages/Freekill-1999/pkg/zhengzhuan/skills")

Fk:loadTranslationTable {
  ["zhengzhuan"] = "正传",
  ["shengluofu"] = "圣洛夫基金会",
}

General:new(extension, "kakaniya", "shengluofu", 4, 4, General.Female):addSkills {
  "toujing",
  "qianshi",
  "yiqing",
}

Fk:loadTranslationTable {
  ["kakaniya"] = "卡卡尼亚",
  ["illustrator:kakaniya"] = "1999",
  ["designer:kakaniya"] = "1999",
  ["~kakaniya"] = "Those who look outside see their dreams.",
}

General:new(extension, "s37", "qun", 3, 3, General.Female):addSkills {
  "s37_zuozheng",
  "s37_kanwu",
}

Fk:loadTranslationTable {
  ["s37"] = "37",
  ["illustrator:s37"] = "1999",
  ["designer:s37"] = "1999",
  ["~s37"] = "A perfect argument!",
}

General:new(extension, "nuodika", "qun", 3, 4, General.Female):addSkills {
  "shengji",
  "xinxue",
}

Fk:loadTranslationTable {
  ["nuodika"] = "诺谛卡",
  ["illustrator:nuodika"] = "1999",
  ["designer:nuodika"] = "1999",
  ["~nuodika"] = "……",
}

return extension
