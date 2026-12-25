if RaidPointsLite.reposo then return end -- RaiderPoints - RaiderPoints.lua
-- Arranque: registro de eventos y comandos.

RaiderPoints = RaiderPoints or {}
local RP = RaiderPoints

local format = string.format

local eventos = CreateFrame("Frame")
eventos:RegisterEvent("ADDON_LOADED")
eventos:RegisterEvent("PLAYER_LOGIN")
eventos:RegisterEvent("PLAYER_ENTERING_WORLD")
eventos:RegisterEvent("ZONE_CHANGED_NEW_AREA")
eventos:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
eventos:RegisterEvent("CHAT_MSG_MONSTER_YELL")
eventos:RegisterEvent("CHAT_MSG_MONSTER_SAY")
eventos:RegisterEvent("UPDATE_INSTANCE_INFO")
eventos:RegisterEvent("CHAT_MSG_ADDON")
eventos:RegisterEvent("GUILD_ROSTER_UPDATE")
eventos:RegisterEvent("PLAYER_GUILD_UPDATE")
eventos:RegisterEvent("RAID_ROSTER_UPDATE")
eventos:RegisterEvent("PARTY_MEMBERS_CHANGED")
eventos:RegisterEvent("PLAYER_LOGOUT")

local function AlIniciarSesion()
    RP.miGUID = UnitGUID("player")
    RP:CrearBotonMinimapa()
    GameTooltip:HookScript("OnTooltipSetUnit", function(tt) RP:TooltipUnidad(tt) end)
    RP:Cada(0.5, function() RP:RevisarEncuentro() end)
    RP:Cada(60, function() RP:TickTiempo() end)
    if IsInGuild() then GuildRoster() end
    RequestRaidInfo()
    RP.tipoGrupo = RP:CanalGrupo()
    -- Si ya estás en grupo (p. ej. tras /reload), sincronizar
    RP:After(3, function() RP:SincronizarGrupo() end)
    -- Sincronización global por el canal oculto
    RP:IniciarCanal()
    -- Sincronizar con la hermandad conectada (un poco después, cuando ya cargó la hermandad)
    RP:After(12, function()
        if not RP.hermandadSincronizada and RP:SincronizarHermandad() then RP.hermandadSincronizada = true end
    end)
    RP:Print(format("v%s cargado. Escribe |cff33bfff/rp|r para abrir.", RP.VERSION))
    RP:Print("Creado por |cffffd100Don Arequipa - Líder de la Comunidad Wargames|r")
end

eventos:SetScript("OnEvent", function(_, evento, ...)
    if evento == "ADDON_LOADED" then
        if ... == "RaidPoints" then
            RP:IniciarBD()
            RP:ConstruirIndices()
        end
        return
    end
    if not RP.db then return end

    if evento == "COMBAT_LOG_EVENT_UNFILTERED" then
        RP:EventoCombate(...)
    elseif evento == "PLAYER_LOGIN" then
        AlIniciarSesion()
    elseif evento == "PLAYER_ENTERING_WORLD" or evento == "ZONE_CHANGED_NEW_AREA" then
        RP.miGUID = UnitGUID("player")
        RP:ActualizarZona()
        RequestRaidInfo()
    elseif evento == "CHAT_MSG_MONSTER_YELL" or evento == "CHAT_MSG_MONSTER_SAY" then
        local msg, remitente = ...
        RP:Grito(msg, remitente)
    elseif evento == "UPDATE_INSTANCE_INFO" then
        RP:ActualizarBloqueos()
    elseif evento == "CHAT_MSG_ADDON" then
        RP:MensajeAddon(...)
    elseif evento == "GUILD_ROSTER_UPDATE" then
        RP:Agrupar("hermandad", 2, function() RP:ActualizarHermandad() end)
    elseif evento == "PLAYER_GUILD_UPDATE" then
        -- Te uniste a una hermandad (o no estaba cargada al entrar): sincronizar una vez
        if not RP.hermandadSincronizada and RP.miGUID and IsInGuild() then
            RP:Agrupar("entrarHermandad", 5, function()
                if not RP.hermandadSincronizada and RP:SincronizarHermandad() then
                    RP.hermandadSincronizada = true
                    GuildRoster()
                end
            end)
        elseif not IsInGuild() then
            RP.hermandadSincronizada = nil
        end
    elseif evento == "RAID_ROSTER_UPDATE" or evento == "PARTY_MEMBERS_CHANGED" then
        RP:CambioGrupo()
    elseif evento == "PLAYER_LOGOUT" then
        RP:CerrarSesion()
    end
end)
