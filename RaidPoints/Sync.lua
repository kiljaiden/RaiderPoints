if RaidPointsLite.reposo then return end -- RaiderPoints - Sync.lua
-- Sincronización entre jugadores (sin administradores): cada jugador guarda sus propios datos
-- y los de su cuenta, y los comparte solos. Cuándo y por dónde se envía está en Cuenta.lua.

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
    if select(2, IsInInstance()) == "pvp" then return "BATTLEGROUND" end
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

---------------------------------------------------------------------
-- Hermandad: cada jugador comparte su estado con toda la hermandad conectada
---------------------------------------------------------------------
function RP:SyncHermandadActiva()
    return RP.db and RP.db.config.syncHermandad and IsInGuild()
end

function RP:EnviarKill(jefe, modo)
    if GetNumRaidMembers() == 0 then return end
    RP:Enviar(format("K~%s~%s", jefe.id, modo), "RAID")
end

---------------------------------------------------------------------
-- Recepción
---------------------------------------------------------------------
-- Nunca se responde por susurro: se contesta por la misma ruta, y así se enteran todos los que tienen el addon.
function RP:MensajeAddon(prefijo, msg, canal, remitente)
    if prefijo ~= RP.PREFIJO or not msg or not remitente then return end
    if remitente == UnitName("player") then return end
    local tipo, a, b, c, d, e, f, g, h = strsplit("~", msg)
    local ruta = RP:RutaDe(canal)

    if tipo == "S" then
        RP:RecibirEstado(remitente, b, c, d, e, f, g, h)
    elseif tipo == "A" then
        RP:RecibirFichas(b, c, ruta)
    elseif tipo == "N" then
        RP:RecibirConocidos(remitente, b, ruta)
    elseif tipo == "H" or tipo == "G" then
        -- saludo de las versiones anteriores a la 6.2
        if ruta then RP:Presentarse(ruta, false, true) end
    elseif tipo == "K" then
        RP:RecibirKill(remitente, a, b)
    elseif tipo == "Q2" then
        if ruta then RP:ResponderRecuperacion(remitente, b == "1", c, ruta) end
    elseif tipo == "J2" then
        RP:RecibirRecuperado(remitente, b, c)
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
    c.de = nil               -- lo dice él mismo, ya no es un dato pasado por otro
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
        RP:After(1, function() RP:SincronizarGrupo() end)
        RP:After(10, function() RP:PedirRecuperacion() end)
    elseif RP.tipoGrupo and not tipoGrupo then
        -- al dejar el grupo: por si tu addon se perdió algún jefe de la salida
        RP:After(660, function() RP:PedirRecuperacion() end)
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
    end
    if not puntos then return end

    -- Formato: RP:520 (Plata), con el color del rango
    local _, rango = RP:Rango(puntos)
    tt:AddLine(format("%sRP:%d (%s)|r", RP:ColorHex(rango.color), puntos, rango.nombre))
    local top = RP:PuestoMundial(nombre)
    if top then tt:AddLine("Insignia " .. RP:TextoInsignia(top) .. " |cffaaaaaadel ranking mundial|r") end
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
-- porDP = true: ordena por DungeonPoints en lugar de RaiderPoints
function RP:DatosRanking(filtro, soloConectados, busqueda, porDP)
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
        local dp
        if nombre == yo then dp = RP.char.dp or 0 else local c = RP.db.cache[nombre]; dp = c and c.dp end
        filas[#filas + 1] = {nombre = nombre, clase = clase, online = online, p = p, prog = prog, k = k,
            dp = dp, v = RP.VerificacionDe and RP:VerificacionDe(nombre)}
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

    local campo = porDP and "dp" or "p"
    table.sort(filas, function(a, b)
        local pa, pb = a[campo] or -1, b[campo] or -1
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
            local top = RP:PuestoMundial(f.nombre)
            lineas[#lineas + 1] = format("%d. %s%s - %d pts (%s)%s", f.pos, f.nombre, top and (" [TOP " .. top .. "]") or "", f.p, rango.nombre,
                prog and (" - " .. prog) or "")
        end
    end
    return table.concat(lineas, "\n")
end

---------------------------------------------------------------------
-- 3.2: insignias TOP 1 - TOP 10 del ranking mundial
-- Mundial = todos los jugadores que conoce tu addon (hermandad, banda y canal global).
---------------------------------------------------------------------
local topCache, topCuando = {}, 0

function RP:TopMundial()
    if GetTime() - topCuando < 15 then return topCache end
    topCuando = GetTime()
    local filas = RP:DatosRanking("todos")
    local nuevo = {}
    for _, f in ipairs(filas) do
        if f.p and f.p > 0 and f.pos <= RP.TOP_MUNDIAL then nuevo[f.nombre] = f.pos end
    end
    topCache = nuevo
    -- Aviso al entrar en el top o subir dentro de él
    local yo = UnitName("player")
    local mio = nuevo[yo]
    local antes = RP.char.mejorTop
    if mio and (not antes or mio < antes) then
        RP.char.mejorTop = mio
        RP:After(0.1, function()
            RP:Print(format("¡Insignia %s del ranking mundial!", RP:TextoInsignia(mio)))
            RP:Notificar("Insignia TOP " .. mio, "Ranking mundial de RaiderPoints", RP:ColorTop(mio))
        end)
    end
    return topCache
end

function RP:PuestoMundial(nombre)
    return RP:TopMundial()[nombre]
end

function RP:ColorTop(pos)
    return RP.COLOR_TOP[pos] or RP.COLOR_TOP.otros
end

-- "TOP 3" con su color (y una estrella en el podio)
function RP:TextoInsignia(pos)
    if not pos then return "" end
    local estrella = pos <= 3 and "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_1:12:12:0:0|t" or ""
    return estrella .. RP:ColorHex(RP:ColorTop(pos)) .. "TOP " .. pos .. "|r"
end
