-- RaiderPoints - Sync.lua
-- Sincronización entre jugadores (sin administradores): cada jugador guarda sus propios datos
-- y los comparte al unirse a un grupo/banda, al cambiar su puntuación, con la hermandad
-- al conectarse, y cuando otro jugador lo consulta desde el tooltip.

RaiderPoints = RaiderPoints or {}
local RP = RaiderPoints

local format = string.format

---------------------------------------------------------------------
-- Envío
---------------------------------------------------------------------
function RP:Enviar(msg, canal, destino)
    if #msg > 240 then msg = msg:sub(1, 240) end
    SendAddonMessage(RP.PREFIJO, msg, canal, destino)
end

function RP:CanalGrupo()
    if GetNumRaidMembers() > 0 then return "RAID" end
    if GetNumPartyMembers() > 0 then return "PARTY" end
    return nil
end

-- S~protocolo~puntos~clase~kills~progreso
function RP:MensajeEstado()
    local _, clase = UnitClass("player")
    return format("S~%s~%d~%s~%d~%s", RP.PROTOCOLO, RP.char.puntos, clase or "",
        RP.char.stats.kills or 0, RP:ResumenProgreso())
end

-- Difunde tu estado al grupo y a la hermandad (agrupado para no saturar los canales).
function RP:DifundirEstado(inmediato)
    if RP:CanalGrupo() then
        RP:Agrupar("estado", inmediato and 1 or 10, function()
            local canal = RP:CanalGrupo()
            if canal then RP:Enviar(RP:MensajeEstado(), canal) end
        end)
    end
    RP:DifundirHermandad(inmediato)
    if RP.DifundirCanal then RP:DifundirCanal(inmediato) end
end

---------------------------------------------------------------------
-- Hermandad: cada jugador comparte su estado con toda la hermandad conectada
---------------------------------------------------------------------
function RP:SyncHermandadActiva()
    return RP.db and RP.db.config.syncHermandad and IsInGuild()
end

-- Los cambios de puntos se envían a la hermandad como mucho una vez cada 2 minutos.
function RP:DifundirHermandad(inmediato)
    if not RP:SyncHermandadActiva() then return end
    RP:Agrupar("estadoHermandad", inmediato and 2 or 120, function()
        if RP:SyncHermandadActiva() then RP:Enviar(RP:MensajeEstado(), "GUILD") end
    end)
end

-- Al conectarte: anuncias tu estado y pides el de los demás (responden por susurro).
function RP:SincronizarHermandad()
    if not RP:SyncHermandadActiva() then return false end
    RP:Enviar("G~" .. RP.PROTOCOLO, "GUILD")
    RP:DifundirHermandad(true)
    return true
end

-- Botón / comando de sincronizar: grupo y hermandad. Avisa en el chat de con quién.
function RP:SincronizarTodo()
    local destinos = {}
    if RP:CanalGrupo() then
        RP:SincronizarGrupo()
        destinos[#destinos + 1] = "tu grupo"
    end
    if RP:SincronizarHermandad() then
        destinos[#destinos + 1] = "tu hermandad"
    end
    if RP:CanalGlobalActivo() then
        if GetChannelName(RP.CANAL) > 0 then
            RP:DifundirCanal(true)
        else
            RP:UnirseCanal()   -- al entrar ya anuncia tu estado
        end
        destinos[#destinos + 1] = "el canal global"
    end
    if IsInGuild() then GuildRoster() end
    if #destinos > 0 then
        RP:Print("Sincronizando con " .. table.concat(destinos, ", ") .. "...")
    else
        RP:Print("No estás en un grupo y la sincronización con la hermandad y la global están desactivadas (/rp opciones).")
    end
end

-- Al unirse a un grupo: saluda (los demás responden con su estado) y comparte el tuyo.
function RP:SincronizarGrupo()
    local canal = RP:CanalGrupo()
    if not canal then return end
    RP:Enviar("H~" .. RP.PROTOCOLO, canal)
    RP:DifundirEstado(true)
end

function RP:EnviarKill(jefe, modo)
    if GetNumRaidMembers() == 0 then return end
    RP:Enviar(format("K~%s~%s", jefe.id, modo), "RAID")
end

---------------------------------------------------------------------
-- Recepción
---------------------------------------------------------------------
local ultimaRespuesta = {}

function RP:MensajeAddon(prefijo, msg, canal, remitente)
    if prefijo ~= RP.PREFIJO or not msg or not remitente then return end
    if remitente == UnitName("player") then return end
    local tipo, a, b, c, d, e = strsplit("~", msg)

    if tipo == "S" then
        RP:RecibirEstado(remitente, b, c, d, e)
    elseif tipo == "H" or tipo == "R" or tipo == "G" then
        -- G = saludo a la hermandad: solo se responde si tenemos la sincronización activada
        if tipo == "G" and not RP:SyncHermandadActiva() then return end
        -- Responder con nuestro estado por susurro (una vez cada 30 s por jugador)
        local t = ultimaRespuesta[remitente]
        if t and GetTime() - t < 30 then return end
        ultimaRespuesta[remitente] = GetTime()
        -- En la hermandad responden muchos a la vez: repartimos las respuestas en 10 s
        local espera = (tipo == "G") and (1 + math.random() * 9) or (0.5 + math.random() * 2.5)
        RP:After(espera, function()
            RP:Enviar(RP:MensajeEstado(), "WHISPER", remitente)
        end)
    elseif tipo == "K" then
        RP:RecibirKill(remitente, a, b)
    end
end

function RP:RecibirEstado(nombre, puntos, clase, kills, prog)
    puntos = tonumber(puntos)
    if not puntos then return end
    local c = RP.db.cache[nombre] or {}
    c.p = puntos
    if clase and clase ~= "" then c.c = clase end
    c.k = tonumber(kills) or c.k
    c.prog = prog or ""
    c.t = time()
    RP.db.cache[nombre] = c

    -- Si estamos viendo el tooltip de ese jugador, lo refrescamos
    if GameTooltip:IsShown() and UnitExists("mouseover") and UnitName("mouseover") == nombre then
        GameTooltip:SetUnit("mouseover")
    end
    RP:RefrescarUI()
end

---------------------------------------------------------------------
-- Cambios de grupo
---------------------------------------------------------------------
function RP:CambioGrupo()
    local tipoGrupo = RP:CanalGrupo()
    if tipoGrupo and tipoGrupo ~= RP.tipoGrupo then
        -- Te uniste a un grupo o el grupo pasó a banda: sincronizar
        RP:After(3, function() RP:SincronizarGrupo() end)
    end
    RP.tipoGrupo = tipoGrupo
    RP:RefrescarUI()
end

---------------------------------------------------------------------
-- Hermandad (solo para el filtro del ranking)
---------------------------------------------------------------------
function RP:ActualizarHermandad()
    local nuevo = {}
    if IsInGuild() then
        local n = GetNumGuildMembers(true) or 0
        for i = 1, n do
            local nombre, _, _, _, _, _, _, _, online, _, clase = GetGuildRosterInfo(i)
            if nombre then
                nuevo[nombre] = {online = online and true or false, clase = clase}
            end
        end
    end
    RP.hermandad = nuevo
    RP:RefrescarUI()
end

---------------------------------------------------------------------
-- Tooltip de jugadores (dentro o fuera de banda)
---------------------------------------------------------------------
local pedidos = {}

function RP:TooltipUnidad(tt)
    if not RP.db or not RP.db.config.tooltip then return end
    local _, unidad = tt:GetUnit()
    if not unidad or not UnitIsPlayer(unidad) then return end
    local nombre, reino = UnitName(unidad)
    if not nombre or (reino and reino ~= "") then return end

    local puntos, prog, kills, edad
    if UnitIsUnit(unidad, "player") then
        puntos, prog, kills = RP.char.puntos, RP:ResumenProgreso(), RP.char.stats.kills
    else
        local c = RP.db.cache[nombre]
        if c then puntos, prog, kills, edad = c.p, c.prog, c.k, time() - (c.t or 0) end
        -- Pedir datos frescos si no hay o tienen más de 10 minutos
        -- (3.1.1) servidor crossfaction: se puede susurrar a la otra faccion, asi que se pide a todos
        if (not c or edad > 600) and UnitIsConnected(unidad) then
            local t = pedidos[nombre]
            if not t or GetTime() - t > 120 then
                pedidos[nombre] = GetTime()
                RP:Enviar("R~" .. RP.PROTOCOLO, "WHISPER", nombre)
            end
        end
    end
    if not puntos then return end

    -- Formato: RP:520 (Plata), con el color del rango
    local _, rango = RP:Rango(puntos)
    tt:AddLine(format("%sRP:%d (%s)|r", RP:ColorHex(rango.color), puntos, rango.nombre))
    local textoProg = RP:TextoProgreso(prog, 2)
    if textoProg then tt:AddLine(textoProg, 0.85, 0.85, 0.85) end
    if kills then
        local extra = ""
        if edad and edad > 3600 then extra = format("  |cff888888(hace %s)|r", RP:Duracion(edad)) end
        tt:AddLine(format("Jefes eliminados: %d%s", kills, extra), 0.7, 0.7, 0.7)
    end
    tt:Show()
end

---------------------------------------------------------------------
-- Ranking
---------------------------------------------------------------------
-- filtro: "banda" | "hermandad" | "todos"
function RP:DatosRanking(filtro, soloConectados, busqueda)
    local yo = UnitName("player")
    local _, miClase = UnitClass("player")
    local filas, vistos = {}, {}

    local function agregar(nombre, clase, online)
        if not nombre or vistos[nombre] then return end
        vistos[nombre] = true
        local p, prog, k
        if nombre == yo then
            p, prog, k, clase, online = RP.char.puntos, RP:ResumenProgreso(), RP.char.stats.kills, miClase, true
        else
            local c = RP.db.cache[nombre]
            if c then p, prog, k = c.p, c.prog, c.k; clase = clase or c.c end
        end
        if soloConectados and not online then return end
        filas[#filas + 1] = {nombre = nombre, clase = clase, online = online, p = p, prog = prog, k = k}
    end

    if filtro == "banda" then
        local n = GetNumRaidMembers()
        if n > 0 then
            for i = 1, n do
                local nombre, _, _, _, _, clase, _, online = GetRaidRosterInfo(i)
                agregar(nombre, clase, online)
            end
        else
            agregar(yo, miClase, true)
            for i = 1, GetNumPartyMembers() do
                local u = "party" .. i
                local _, cl = UnitClass(u)
                agregar(UnitName(u), cl, UnitIsConnected(u))
            end
        end
    elseif filtro == "hermandad" then
        agregar(yo, miClase, true)
        for nombre, m in pairs(RP.hermandad) do
            if RP.db.cache[nombre] then agregar(nombre, m.clase, m.online) end
        end
    else
        agregar(yo, miClase, true)
        for nombre, c in pairs(RP.db.cache) do
            local m = RP.hermandad[nombre]
            agregar(nombre, c.c, m and m.online)
        end
    end

    table.sort(filas, function(a, b)
        local pa, pb = a.p or -1, b.p or -1
        if pa ~= pb then return pa > pb end
        return a.nombre < b.nombre
    end)
    for i, f in ipairs(filas) do f.pos = i end

    if busqueda and busqueda ~= "" then
        local filtradas = {}
        local buscado = busqueda:lower()
        for _, f in ipairs(filas) do
            if f.nombre:lower():find(buscado, 1, true) then filtradas[#filtradas + 1] = f end
        end
        filas = filtradas
    end
    return filas
end

function RP:TextoExportar(filas, titulo)
    local lineas = {format("Ranking RaiderPoints - %s - %s", titulo, date("%d/%m/%Y"))}
    for _, f in ipairs(filas) do
        if f.p then
            local _, rango = RP:Rango(f.p)
            local prog = RP:TextoProgreso(f.prog, 1)
            lineas[#lineas + 1] = format("%d. %s - %d pts (%s)%s", f.pos, f.nombre, f.p, rango.nombre,
                prog and (" - " .. prog) or "")
        end
    end
    return table.concat(lineas, "\n")
end
