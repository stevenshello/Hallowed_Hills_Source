local function playerName(src)
  return (src and src > 0 and GetPlayerName(src)) or 'Unknown'
end

local function hasTalent(src)
  if not Config.RequireTalentForTag then return true end
  if not src or src <= 0 then return false end
  local ok, value = pcall(function()
    return exports['HH_talenttree']:HasKillFeed(src)
  end)
  return ok and value == true
end

local function emit(victimSrc, killerSrc, weapon)
  TriggerClientEvent('hh_killfeed:add', -1, {
    killer = playerName(killerSrc),
    victim = playerName(victimSrc),
    weapon = weapon or 'weapon',
    hasTalent = hasTalent(killerSrc),
    talentTag = Config.TalentTag
  })
end

AddEventHandler('baseevents:onPlayerKilled', function(killerId, deathData)
  local victimSrc = source
  local killerSrc = tonumber(killerId)

  local weapon = 'weapon'
  if type(deathData) == 'table' and deathData.weaponhash then
    weapon = ('0x%X'):format(tonumber(deathData.weaponhash) or 0)
  end

  if not killerSrc or killerSrc <= 0 or killerSrc == victimSrc then
    emit(victimSrc, nil, weapon)
    return
  end

  emit(victimSrc, killerSrc, weapon)
end)

AddEventHandler('baseevents:onPlayerDied', function()
  emit(source, nil, 'died')
end)