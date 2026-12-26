local mod = ...

-- Zone Radar 2.1.2
-- Gen 1 and Gen 3 are handled first and return. Everything below those two
-- blocks is the Gen 2 radar.
if mod.generation == 1 then
  -- Slot odds in percent (grass, caves and Surf share them on Gen 1).
  local ODDS = { 20, 20, 15, 10, 10, 10, 5, 5, 4, 1 }

  local function radarText(game)
    local world = game.overworld
    local mapId = world and world.map and world.map.id
    if not mapId then return "Zone Radar error." end

    -- Gen 1 files encounters under the map first and the terrain second;
    -- Gen 2 does the opposite.
    local place = mapId:gsub("_", " ")
    local surfing = world.player and world.player.surfing
    local data = game.data.encounters and game.data.encounters[mapId]
    local area = data and (surfing and data.water or not surfing and data.grass)
    local slots = area and (area.rate or 0) > 0 and area.slots
    if not slots or #slots == 0 then return place .. "\fNo POKéMON here." end

    -- Slots with the same species and level share a line.
    local rows, seen = {}, {}
    for i, odd in ipairs(ODDS) do
      local slot = slots[i]
      if slot and slot.species then
        local key = slot.species .. ":" .. tostring(slot.level)
        local row = seen[key]
        if not row then
          row = { odd = 0, species = slot.species, level = slot.level or 0 }
          seen[key] = row
          rows[#rows + 1] = row
        end
        row.odd = row.odd + odd
      end
    end

    -- 18 columns per line, so no colon after the odds.
    local pages = { place .. "\f" .. (surfing and "[SURF]" or "[WILD]") }
    if #place <= 18 then pages[1] = place .. "\n" .. (surfing and "[SURF]" or "[WILD]") end
    for i = 1, #rows, 2 do
      local lines = {}
      for j = i, math.min(i + 1, #rows) do
        local row = rows[j]
        local def = game.data.pokemon and game.data.pokemon[row.species]
        lines[#lines + 1] = row.odd .. "% " .. ((def and def.name) or row.species)
          .. " L" .. row.level
      end
      pages[#pages + 1] = table.concat(lines, "\n")
    end
    return table.concat(pages, "\f")
  end

  mod.hooks:wrap("ui.start_menu.items", function(next, game, items)
    local result = next(game, items) or items
    mod.ui.insertBefore(result, "SAVE", {
      label = "RADAR",
      onSelect = function()
        -- The Gen 1 menu has already closed itself here. Popping the stack
        -- again would remove the overworld, not the menu.
        local ok, text = pcall(radarText, game)
        if not ok then
          mod.log:error("radar failed: %s", tostring(text))
          text = "Zone Radar error."
        end
        game.stack:push(require("src.render.TextBox").new(game, text))
      end,
    })
    return result
  end)

  return
end

if mod.generation == 3 then
  -- Slot odds, straight from the cartridge rules.
  local LAND = { 20, 20, 10, 10, 10, 10, 5, 5, 4, 4, 1, 1 }
  local WATER = { 60, 30, 5, 4, 1 } -- Surf and Rock Smash
  local RODS = {
    { item = 262, name = "OLD ROD", first = 1, odds = { 70, 30 } },
    { item = 263, name = "GOOD ROD", first = 3, odds = { 60, 20, 20 } },
    { item = 264, name = "SUPER ROD", first = 6, odds = { 40, 40, 15, 4, 1 } },
  }
  local STEP = { up = { 0, -1 }, down = { 0, 1 }, left = { -1, 0 }, right = { 1, 0 } }
  local ROCK_GFX = { frlg = 96, rse = 86 }

  -- One line per species: its slots are added up, its levels become a range.
  local function linesFor(area, odds, first, session)
    local Pokemon = require("src.core.game3.pokemon")
    local Dex = require("src.core.game3.dex")
    local rows, bySpecies = {}, {}
    for i, odd in ipairs(odds) do
      local slot = area.slots[first + i - 1]
      local species = slot and tonumber(slot.species)
      if species and species > 0 then
        local lo = tonumber(slot.minLevel or slot.level) or 0
        local hi = tonumber(slot.maxLevel or slot.level) or lo
        local row = bySpecies[species]
        if not row then
          row = { species = species, odd = 0, lo = lo, hi = hi, order = i }
          bySpecies[species] = row
          rows[#rows + 1] = row
        end
        row.odd = row.odd + odd
        row.lo, row.hi = math.min(row.lo, lo), math.max(row.hi, hi)
      end
    end
    table.sort(rows, function(a, b)
      if a.odd ~= b.odd then return a.odd > b.odd end
      return a.order < b.order
    end)
    local lines = {}
    for i, row in ipairs(rows) do
      local level = row.lo == row.hi and row.lo or (row.lo .. "-" .. row.hi)
      local own = Dex.isCaught(session.dex, row.species) and " OWN" or ""
      lines[i] = row.odd .. "%: " .. Pokemon.name(row.species) .. " L" .. level .. own
    end
    return lines
  end

  local function hasSlots(area)
    return type(area) == "table" and type(area.slots) == "table" and #area.slots > 0
  end

  -- What the player is doing decides what is scanned, in this order: surfing
  -- (or diving), facing a smashable rock, facing water with a rod in the bag,
  -- otherwise grass/cave.
  local function scan(session, mapId)
    local Encounters = require("src.core.game3.encounters")
    local Player = require("src.core.game3.player")
    local data = Encounters.tableFor(mapId)
    if not data then return {} end

    if Player.surfing or Player.underwater then
      if not hasSlots(data.water) then return {} end
      return { { name = Player.underwater and "DIVE" or "SURF",
        lines = linesFor(data.water, WATER, 1, session) } }
    end

    local d = STEP[Player.facing] or STEP.down
    local x, y = Player.cellX + d[1], Player.cellY + d[2]

    if hasSlots(data.rocks) then
      local object = require("src.core.game3.objects").at(x, y)
      local family = require("src.core.game3.profile").family(session)
      if object and (object.gfx or object.graphicsId) == ROCK_GFX[family] then
        return { { name = "ROCK SMASH", lines = linesFor(data.rocks, WATER, 1, session) } }
      end
    end

    if hasSlots(data.fishing) and require("src.core.game3.item_use").canFish() then
      local Bag = require("src.core.game3.bag")
      local groups = {}
      for _, rod in ipairs(RODS) do
        if Bag.has(session.bag, rod.item, 1) then
          groups[#groups + 1] = { name = rod.name,
            lines = linesFor(data.fishing, rod.odds, rod.first, session) }
        end
      end
      if #groups > 0 then return groups end
    end

    local land = data.land or data.grass
    if not hasSlots(land) then return {} end
    return { { name = "WILD", lines = linesFor(land, LAND, 1, session) } }
  end

  local function radarText(session)
    local map = require("src.core.game3.map")
    local mapId = map.current or session.map
    local ok, place = pcall(require("src.ui.game3.save_menu").locationName, session)
    if not ok or type(place) ~= "string" or place == "" then place = tostring(mapId) end

    local pages = {}
    for _, group in ipairs(scan(session, mapId)) do
      if #group.lines > 0 then
        pages[#pages + 1] = place .. "\n(" .. group.name .. ")"
        for i = 1, #group.lines, 2 do
          pages[#pages + 1] = group.lines[i]
            .. (group.lines[i + 1] and ("\n" .. group.lines[i + 1]) or "")
        end
      end
    end
    if #pages == 0 then return place .. "\nNo POKéMON here." end
    return table.concat(pages, "\f")
  end

  mod.exports.radarText = radarText

  mod.hooks:wrap("ui.start_menu.items", function(next, game, items)
    local result = next(game, items) or items
    local at = #result + 1
    for i, item in ipairs(result) do
      if item.id == "save" then at = i break end
    end
    table.insert(result, at, {
      id = "zone_radar",
      label = "RADAR",
      onSelect = function(liveGame, session)
        -- Another mod's menu entry can make the engine call this one with no
        -- arguments, so the running game is asked directly.
        session = session or require("src.core.game3.runtime").getSession()
        local text
        local ok, err = pcall(function() text = radarText(session) end)
        if not ok then
          mod.log:error("radar failed: %s", tostring(err))
          text = "Zone Radar error."
        end
        require("src.ui.game3.start_menu").close(true)
        require("src.ui.game3.hud").openMessage(liveGame or game, text)
      end,
    })
    return result
  end)

  return
end


mod.hooks:wrap("ui.start_menu.items", function(next, game, items)
  local result = next(game, items) or items

  mod.ui.insertBefore(result, "SAVE", {
    label = "RADAR",
    onSelect = function()
      -- Close the pause menu
      if game.stack then game.stack:pop() end
      
      -- Load the native TextBox
      local ok_tb, TextBox = pcall(require, "src.render.TextBox")
      if not ok_tb or not TextBox then return end

      -- Safety check: if we are not in Gen 2, warn and exit
      if not game.world then
        game.stack:push(TextBox.new(game, "Zone Radar\nGen 2 Only."))
        return
      end
      
      -- Map ID
      local mapId = game.world.map and game.world.map.id or "UNKNOWN"
      local targetId = mapId:gsub(" ", "_")
      
      -- Surf check (Gen 2)
      local isSurfing = false
      if game.world.player and game.world.player.spriteDef then
        local spriteId = game.world.player.spriteDef.id
        if spriteId == "SPRITE_SURF" or spriteId == "SPRITE_SURF_PIKA" then
          isSurfing = true
        end
      end
      
      -- Fetch encounter data
      local scanType = isSurfing and "water" or "grass"
      local ok, encounterReg = pcall(function() return mod.content.encounters:get(scanType) end)
      
      if not ok or not encounterReg then
        game.stack:push(TextBox.new(game, "Registry error."))
        return
      end

      local encounterData = encounterReg[targetId] or encounterReg[mapId]
      local baseSlots = encounterData and (encounterData.slots or encounterData)

      if not baseSlots then
        game.stack:push(TextBox.new(game, mapId .. "\nNo POKéMON here."))
        return
      end

      -- Parse data and percentages based on time of day
      local slots
      local percs
      local header = mapId

      if isSurfing then
        slots = baseSlots
        header = header .. " - [SURF]\f"
        percs = {"60%", "30%", "10%"} 
      else
        local daytime = "DAY"
        if game.world.timeOfDay then
          if type(game.world.timeOfDay) == "function" then
            daytime = game.world:timeOfDay()
          else
            daytime = game.world.timeOfDay
          end
        end
        
        -- Normalize time strings
        if daytime == "DARK" then daytime = "NITE" end
        if type(daytime) ~= "string" then daytime = "DAY" end
        
        slots = baseSlots[daytime] or baseSlots.DAY
        header = header .. " - [" .. daytime .. "]\f"
        percs = {"30%", "30%", "20%", "10%", "5%", "4%", "1%"} 
      end

      if not slots or #slots == 0 then
        game.stack:push(TextBox.new(game, mapId .. "\nData format error."))
        return
      end

      -- Safe pagination for GameBoy hardware (max 2 lines)
      local text = header
      for i, slot in ipairs(slots) do
        local perc = percs[i] or "?%"
        local spec = slot.species or "Empty"
        local lvl = slot.level or 0
        
        text = text .. perc .. ": " .. spec .. " L" .. lvl
        
        if i < #slots then
          if i % 2 == 0 then
            text = text .. "\f" -- New page
          else
            text = text .. "\n" -- New line
          end
        end
      end

      -- Print to screen
      game.stack:push(TextBox.new(game, text))
    end,
  })

  return result
end)