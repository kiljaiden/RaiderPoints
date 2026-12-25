-- RaiderPoints Lite - si el RaiderPoints completo está activado, la Lite se queda en reposo: solo guarda una copia
-- de tus puntos para cuando quieras usarla sola. Creado por Don Arequipa - Líder de la Comunidad Wargames.
local nombre, _, _, activado, _, motivo = GetAddOnInfo("RaiderPoints")
RaidPointsLite = { reposo = nombre and activado and activado ~= 0 and motivo ~= "MISSING" and motivo ~= "DISABLED" and true or false }
