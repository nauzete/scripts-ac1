-- CSP online diagnostic for the automatic flip recovery override.
-- Logs whether the online script runs, whether the CSP call is exposed,
-- and whether an inverted car stays out of the pits for five seconds.

local wasInverted = false
local invertedTime = 0
local loggedFiveSeconds = false
local startupLogged = false
local callStatus = nil
local callErrorLogged = false
local heartbeat = 0

function script.update(dt)
  if not startupLogged then
    ac.log('[FlipGuard] SCRIPT UPDATE is running on this client')
    startupLogged = true
  end

  -- Check and apply the CSP call without letting an unavailable API stop logging.
  if callStatus == nil then
    if type(ac.disableCarRecovery) ~= 'function' then
      callStatus = false
      ac.log('[FlipGuard] ERROR: ac.disableCarRecovery is not exposed to this online script')
    else
      local ok, err = pcall(function()
        ac.disableCarRecovery(true)
      end)
      callStatus = ok
      if ok then
        ac.log('[FlipGuard] ac.disableCarRecovery(true) call succeeded')
      else
        ac.log('[FlipGuard] ERROR calling ac.disableCarRecovery: ' .. tostring(err))
      end
    end
  elseif callStatus then
    local ok, err = pcall(function()
      ac.disableCarRecovery(true)
    end)
    if not ok and not callErrorLogged then
      ac.log('[FlipGuard] ERROR applying recovery override: ' .. tostring(err))
      callErrorLogged = true
      callStatus = false
    end
  end

  heartbeat = heartbeat + dt
  if heartbeat >= 30 then
    ac.log('[FlipGuard] Heartbeat: script.update is still running')
    heartbeat = 0
  end

  local car = ac.getCar(0)
  if not car then return end

  -- car.up is a normalized world-space vector; negative Y means the car is inverted.
  local inverted = car.up.y < -0.45
  local inPits = car.isInPitlane or car.isInPit

  if inverted and not wasInverted then
    invertedTime = 0
    loggedFiveSeconds = false
    ac.log(string.format('[FlipGuard] INVERTED detected (up.y=%.2f)', car.up.y))
  end

  if inverted then
    invertedTime = invertedTime + dt
    if invertedTime >= 5 and not loggedFiveSeconds then
      if inPits then
        ac.log('[FlipGuard] After 5 seconds inverted: client reports car in pits')
      else
        ac.log('[FlipGuard] After 5 seconds inverted: still NOT in pits; no auto-TP observed')
      end
      loggedFiveSeconds = true
    end
  elseif wasInverted then
    if inPits then
      ac.log('[FlipGuard] Inversion ended and client reports car in pits')
    else
      ac.log('[FlipGuard] Inversion ended while client reports car outside pits')
    end
  end

  wasInverted = inverted
end
