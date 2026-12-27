-- SPDX-License-Identifier: GPL-3.0-or-later

local prefix = "packages.Freekill-1999.pkg."

local zhengzhuan = require(prefix .. "zhengzhuan")
local derived = require(prefix .. "1999_derived")

Fk:loadTranslationTable {
  ["Freekill-1999"] = "Freekill-1999",
}

return {
  zhengzhuan,
  derived,
}
