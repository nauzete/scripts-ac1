-- Disable Assetto Corsa's automatic recovery while this CSP online script is active.
-- The driver can still use the game's manual "Teleport to pits" command.

function script.update(dt)
  ac.disableCarRecovery(true)
end
