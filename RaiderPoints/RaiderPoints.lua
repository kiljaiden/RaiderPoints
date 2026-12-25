-- RaiderPoints - RaiderPoints.lua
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
        if ... == "RaiderPoints" then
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

---------------------------------------------------------------------
-- Comandos
---------------------------------------------------------------------
local PESTANAS = {perfil = 1, progreso = 2, mazmorras = 3, dp = 3, ranking = 4, historial = 5, opciones = 6, medallas = 7, cuenta = 8, personajes = 8}

local function Ayuda()
    RP:Print("Comandos:")
    DEFAULT_CHAT_FRAME:AddMessage("  |cff33bfff/rp|r - abrir/cerrar la ventana")
    DEFAULT_CHAT_FRAME:AddMessage("  |cff33bfff/rp perfil|r · |cff33bfffprogreso|r · |cff33bfffmazmorras|r · |cff33bfffranking|r · |cff33bfffhistorial|r · |cff33bfffmedallas|r · |cff33bfffcuenta|r · |cff33bfffopciones|r")
    DEFAULT_CHAT_FRAME:AddMessage("  |cff33bfff/rp boveda|r - estado de la protección de tus datos")
    DEFAULT_CHAT_FRAME:AddMessage("  |cff33bfff/rp ver <jugador>|r - muestra los puntos guardados de un jugador")
    DEFAULT_CHAT_FRAME:AddMessage("  |cff33bfff/rp sync|r - sincronizar con tu grupo/banda , tu hermandad y el canal global")
    DEFAULT_CHAT_FRAME:AddMessage("  |cff33bfff/rp ids|r - tus IDs de banda activos y los jefes derrotados en cada uno")
    DEFAULT_CHAT_FRAME:AddMessage("  |cff33bfff/rp gritos|r - gritos de derrota aprendidos en tu servidor")
    DEFAULT_CHAT_FRAME:AddMessage("  |cff33bfff/rp estado|r - estado del detector de jefes")
    DEFAULT_CHAT_FRAME:AddMessage("  |cff33bfff/rp recuperar|r - pide a tus compañeros los jefes y mazmorras que tu addon no registró")
    DEFAULT_CHAT_FRAME:AddMessage("  |cff33bfff/rp guardar|r - guarda ya tu progreso (recarga) · |cff33bfff/rp guardar auto|r - aviso tras cada jefe")
    DEFAULT_CHAT_FRAME:AddMessage("  |cff33bfff/rp minimapa|r · |cff33bfff/rp debug|r")
end

SLASH_RAIDERPOINTS1 = "/rp"
SLASH_RAIDERPOINTS2 = "/raiderpoints"
SLASH_RAIDERPOINTS3 = "/grp"
SlashCmdList["RAIDERPOINTS"] = function(msg)
    if not RP.db then return end
    local cmd, resto = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
    cmd = (cmd or ""):lower()

    if cmd == "" then
        RP:Alternar()
    elseif PESTANAS[cmd] then
        RP:Alternar(PESTANAS[cmd])
    elseif cmd == "sync" then
        RP:SincronizarTodo()
    elseif cmd == "ver" then
        local nombre = RP:BuscarNombre(resto)
        local datos = nombre and RP.db.cache[nombre]
        if nombre == UnitName("player") then
            datos = {p = RP.char.puntos, prog = RP:ResumenProgreso(), k = RP.char.stats.kills, t = time()}
        end
        if datos then
            local _, r = RP:Rango(datos.p)
            RP:Print(format("%s: %sRP:%d (%s)|r  ·  %s  ·  actualizado hace %s", nombre, RP:ColorHex(r.color), datos.p,
                r.nombre, RP:TextoProgreso(datos.prog, 3) or "sin progreso", RP:Duracion(time() - (datos.t or time()))))
        else
            RP:Print("No hay datos de ese jugador. Pasa el ratón sobre él o únete a su grupo para sincronizar.")
        end
    elseif cmd == "ids" then
        RequestRaidInfo()
        if #RP.bloqueos == 0 then
            RP:Print("No tienes IDs de banda activos.")
        else
            RP:Print("IDs de banda activos:")
            for _, b in ipairs(RP.bloqueos) do
                local nombre = b.banda and b.banda.nombre or b.nombre
                DEFAULT_CHAT_FRAME:AddMessage(format("  |cff33bfff%s|r  %s", nombre, RP:TextoBloqueo(b)))
                local muertos = RP:JefesEnBloqueo(b)
                if #muertos > 0 then
                    local nombres = {}
                    for _, j in ipairs(muertos) do nombres[#nombres + 1] = j.nombre end
                    DEFAULT_CHAT_FRAME:AddMessage("    |cff4de673Derrotados:|r " .. table.concat(nombres, ", "))
                elseif b.banda then
                    DEFAULT_CHAT_FRAME:AddMessage("    |cff8c95a6Sin jefes registrados por el addon en este ID.|r")
                end
            end
        end
    elseif cmd == "gritos" then
        local n = 0
        for idJefe, lista in pairs(RP.db.gritosAprendidos) do
            local jefe = RP.jefePorId[idJefe]
            for _, f in ipairs(lista) do
                n = n + 1
                DEFAULT_CHAT_FRAME:AddMessage(format("  |cff33bfff%s:|r \"%s\"", jefe and jefe.nombre or idJefe, f))
            end
        end
        RP:Print(n > 0 and format("%d gritos aprendidos.", n) or "Aún no se ha aprendido ningún grito.")
    elseif cmd == "estado" then
        RP:Print(RP:TextoEstado())
        local pendientes = 0
        for _ in pairs(RP.wipesPendientes) do pendientes = pendientes + 1 end
        RP:Print(format("Wipes pendientes de confirmar: %d", pendientes))
    elseif cmd == "recuperar" then
        RP:PedirRecuperacion(true)
    elseif cmd == "guardar" then
        if resto:lower() == "auto" then
            RP.db.config.ofrecerGuardar = not RP.db.config.ofrecerGuardar
            RP:Print("Ofrecer guardar tras cada jefe: " .. (RP.db.config.ofrecerGuardar and "activado." or "desactivado."))
        elseif InCombatLockdown() then
            RP:Print("No se puede guardar en combate.")
        else
            ReloadUI()
        end
    elseif cmd == "boveda" or cmd == "bóveda" then
        local ok, rota = RP:ComprobarBoveda()
        RP:Print(RP:TextoBoveda())
        RP:Print(ok and "|cff4de673Comprobación: todo cuadra.|r" or ("|cffff5959Comprobación: no cuadra|r" .. (rota and (" (entrada " .. rota .. ")") or "")))
    elseif cmd == "minimapa" then
        RP.db.config.minimapa = not RP.db.config.minimapa
        RP:VerMinimapa()
    elseif cmd == "debug" then
        RP.db.config.debug = not RP.db.config.debug
        RP:Print("Depuración " .. (RP.db.config.debug and "activada." or "desactivada."))
    else
        Ayuda()
    end
end
