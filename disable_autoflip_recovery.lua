-- Disable automatic car recovery while this CSP online script is active.
-- Logs when the car gets inverted and whether it remains out of the pits.

local wasInverted = false
local invertedTime = 0
local loggedNoTeleport = false
local startupLogged = false
local heartbeat = 0

function script.update(dt)
  local car = ac.getCar(0)
  if not car then return end

  -- Keep applying the CSP recovery override while the session is active.
  ac.disableCarRecovery(true)

  if not startupLogged then
    ac.log('[FlipGuard] Script running; recovery override applied')
    startupLogged = true
  end

  heartbeat = heartbeat + dt
  if heartbeat >= 30 then
    ac.log('[FlipGuard] Heartbeat: script still running')
    heartbeat = 0
  end

  -- car.up is a normalized world-space vector; negative Y means the car is inverted.
  local inverted = car.up.y < -0.45
  local inPits = car.isInPitlane or car.isInPit

  if inverted and not wasInverted then
    invertedTime = 0
    loggedNoTeleport = false
    ac.log(string.format('[FlipGuard] INVERTED detected (up.y=%.2f)', car.up.y))
  end

  if inverted then
    invertedTime = invertedTime + dt
    if invertedTime >= 5 and not loggedNoTeleport then
      if inPits then
        ac.log('[FlipGuard] Car is inverted and in pits after 5 seconds')
      else
        ac.log('[FlipGuard] Car is still inverted and NOT in pits after 5 seconds; no auto-TP observed')
      end
      loggedNoTeleport = true
    end
  elseif wasInverted then
    if inPits then
      ac.log('[FlipGuard] Inversion ended and car is in pits; automatic recovery may have occurred')
    else
      ac.log('[FlipGuard] Inversion ended while car is not in pits')
    end
  end

  wasInverted = inverted
end
