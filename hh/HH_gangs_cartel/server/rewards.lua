Rewards = {}
Rewards.__index = Rewards

local QBCore = exports['qb-core']:GetCoreObject()

local function weightedChoice(tbl)
  local total = 0
  for _, e in ipairs(tbl) do total = total + (e.weight or 1) end
  local roll = math.random() * total
  for _, e in ipairs(tbl) do
    roll = roll - (e.weight or 1)
    if roll <= 0 then return e end
  end
  return tbl[#tbl]
end

function Rewards:giveMissionRewards(gangId)
  GangDB:addCash(gangId, Config.TruckMissionRewardCash)
  for _, pid in ipairs(GetPlayers()) do
    local src = tonumber(pid)
    local g = GangDB:getSelfGang(src)
    if g and g.id == tostring(gangId) then
      local Player = QBCore.Functions.GetPlayer(src)
      if Player then
        local count = math.random(2,4)
        for i=1,count do
          local choice = weightedChoice(Config.WeaponLoot)
          if choice and choice.name then
            Player.Functions.AddItem(choice.name, 1)
            if QBCore.Shared and QBCore.Shared.Items and QBCore.Shared.Items[choice.name] then
              TriggerClientEvent('inventory:client:ItemBox', src, QBCore.Shared.Items[choice.name], 'add')
            end
          end
        end
      end
    end
  end
end
