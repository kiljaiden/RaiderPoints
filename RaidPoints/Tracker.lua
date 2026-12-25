if RaidPointsLite.reposo then return end -- RaiderPoints - Tracker.lua
-- Detección automática de jefes, wipes, muertes, tiempo en banda y bloqueos de ID.

RaiderPoints = RaiderPoints or {}
local RP = RaiderPoints

local floor = math.floor
local format = string.format

---------------------------------------------------------------------
-- GUID -> ID de NPC (formato 3.3.5: 0xF130XXXXXX......)
---------------------------------------------------------------------
local cacheGUID, tamCacheGUID = {}, 0

function RP:NpcID(guid)
    if not guid then return nil end
    local v = cacheGUID[guid]
    if v ~= nil then return v or nil end
    local tipo = guid:sub(3, 5):upper()
    local id = false
    if tipo == "F13" or tipo == "F15" then   -- criatura o vehículo
        id = tonumber(guid:sub(7, 12), 16) or false
    end
    tamCacheGUID = tamCacheGUID + 1
    if tamCacheGUID > 2000 then wipe(cacheGUID); tamCacheGUID = 0 end
    cacheGUID[guid] = id
    return id or nil
end

---------------------------------------------------------------------
-- Zona
---------------------------------------------------------------------
function RP:ActualizarZona()
    local enInst, tipo = IsInInstance()
    local nombre = GetInstanceInfo()
    local antes = RP.enBanda
    RP.enBanda = (enInst and tipo == "raid") and true or false
    if RP.sesion and (not RP.enBanda or RP.sesion.instancia ~= nombre) then
        RP:CerrarSesion()
    end
    if not RP.enBanda then RP.encuentro = nil end
    if RP.enBanda ~= antes then
        RP:Debug(RP.enBanda and ("Entraste en la banda: " .. tostring(nombre)) or "Saliste de la banda.")
        if RP.enBanda then RP:After(10, function() RP:PedirRecuperacion() end) end
    end
    RP:RefrescarUI()
end

---------------------------------------------------------------------
-- Estado del grupo
---------------------------------------------------------------------
function RP:GrupoEnCombate()
    if UnitAffectingCombat("player") then return true end
    local n = GetNumRaidMembers()
    if n > 0 then
        for i = 1, n do
            if UnitAffectingCombat("raid" .. i) then return true end
        end
    else
        for i = 1, GetNumPartyMembers() do
            if UnitAffectingCombat("party" .. i) then return true end
        end
    end
    return false
end

function RP:ProporcionMuertos()
    local total, muertos = 0, 0
    local n = GetNumRaidMembers()
    if n > 0 then
        for i = 1, n do
            local u = "raid" .. i
            if UnitIsConnected(u) then
                total = total + 1
                if UnitIsDeadOrGhost(u) then muertos = muertos + 1 end
            end
        end
    else
        total = 1
        if UnitIsDeadOrGhost("player") then muertos = 1 end
        for i = 1, GetNumPartyMembers() do
            local u = "party" .. i
            if UnitIsConnected(u) then
                total = total + 1
                if UnitIsDeadOrGhost(u) then muertos = muertos + 1 end
            end
        end
    end
    if total == 0 then return 0 end
    return muertos / total
end

---------------------------------------------------------------------
-- Encuentros
---------------------------------------------------------------------
function RP:Enganchar(jefe)
    local ahora = GetTime()
    local e = RP.encuentro
    if e then
        if e.jefe == jefe then
            e.ultimoEvento = ahora
            return e
        end
        -- Otro encuentro sigue activo: no lo sustituimos
        if e.enCombate and ahora - e.ultimoEvento < 15 then return e end
    end
    e = {
        jefe = jefe, inicio = ahora, ultimoEvento = ahora, ultimoCombate = ahora,
        enCombate = false, muertos = {}, cuenta = 0, vidaMin = {}, atacable = {},
        dragonesVistos = {}, dragonesMuertos = {},
    }
    RP.encuentro = e
    RP.recientes[jefe.id] = ahora
    RP:Debug("Encuentro detectado: " .. jefe.nombre)
    return e
end

function RP:VidaMinima(e)
    local minimo
    for _, v in pairs(e.vidaMin) do
        if not minimo or v < minimo then minimo = v end
    end
    return minimo
end

-- Bando de la banda en un encuentro de faccion (3.1.1, servidores crossfaction):
--   1) la nave o el comandante que es atacable es el enemigo (lo decide el juego segun el bando de la instancia)
--   2) si aun no se ha visto: la faccion del lider de banda (y si no, la tuya)
local function FaccionLider()
    local n = GetNumRaidMembers()
    for i = 1, n do
        local _, rank = GetRaidRosterInfo(i)
        if rank == 2 then return UnitFactionGroup("raid" .. i) end
    end
    return UnitFactionGroup("player")
end

function RP:NaveEnemigaDe(jefe, e)
    if e and e.naveEnemiga then return e.naveEnemiga end
    local lista = (FaccionLider() == "Horde") and jefe.horda or jefe.alianza
    return lista and lista[1]
end

function RP:EsNaveEnemiga(jefe, npc, e)
    return npc ~= nil and npc == RP:NaveEnemigaDe(jefe, e or RP.encuentro)
end

-- Eventos del registro de combate (3.3.5: sin hideCaster)
function RP:EventoCombate(_, sub, srcGUID, srcName, _, dstGUID, dstName)
    if not RP.enBanda then return end

    if sub == "UNIT_DIED" or sub == "UNIT_DESTROYED" then
        if dstGUID == RP.miGUID then
            RP:MuerteJugador()
            return
        end
        local npc = RP:NpcID(dstGUID)
        local info = npc and RP.porNPC[npc]
        if info then RP:NPCMuerto(npc, info, dstGUID) end
        return
    end
    if sub == "PARTY_KILL" or sub == "SPELL_AURA_REMOVED" then return end

    local npc = RP:NpcID(dstGUID)
    local info = npc and RP.porNPC[npc]
    local nombreNPC = dstName
    if not info then
        npc = RP:NpcID(srcGUID)
        info = npc and RP.porNPC[npc]
        nombreNPC = srcName
    end
    if not info then return end
    -- Nombre localizado del NPC (sirve para reconocer quién grita)
    if nombreNPC and info.rol ~= "dragon" then RP.nombresJefe[nombreNPC] = info.jefe end

    if info.rol == "dragon" then
        local e = RP.encuentro
        if e and e.jefe == info.jefe then
            e.dragonesVistos[npc] = true
            e.ultimoEvento = GetTime()
        end
        return
    end
    RP:Enganchar(info.jefe)
end

function RP:NPCMuerto(npc, info, guid)
    local jefe = info.jefe
    if info.rol == "dragon" then
        local e = RP.encuentro
        if e and e.jefe == jefe then e.dragonesMuertos[npc] = true end
        return
    end
    if info.rol ~= "jefe" then return end

    local tipo = jefe.tipo
    if tipo == "todos" or tipo == "cantidad" then
        local e = RP:Enganchar(jefe)
        if e.jefe ~= jefe then return end
        if tipo == "todos" then
            e.muertos[npc] = true
            for _, id in ipairs(jefe.ids) do
                if not e.muertos[id] then return end
            end
        else
            if e.muertos[guid] then return end
            e.muertos[guid] = true
            e.cuenta = e.cuenta + 1
            local modo = RP:ModoActual()
            local tam = modo and RP.MODOS[modo].tam or 10
            if e.cuenta < (jefe.cantidad[tam] or 6) then return end
        end
        RP:RegistrarKill(jefe, "muerte")
    elseif tipo == "faccion" then
        local e = RP.encuentro
        if RP:EsNaveEnemiga(jefe, npc, e and e.jefe == jefe and e or nil) then RP:RegistrarKill(jefe, "muerte") end
    elseif tipo == "rendicion" or tipo == "sanar" then
        -- Estos jefes no mueren al ser derrotados (si Valithria muere, la banda pierde).
        return
    else
        RP:RegistrarKill(jefe, "muerte")
    end
end

-- Revisa los objetivos de la banda para conocer la vida del jefe y detectar
-- rendiciones (pasa a no atacable), Valithria al 100% o la nave enemiga destruida.
local UNIDADES_FIJAS = {"target", "focus", "mouseover", "boss1", "boss2", "boss3", "boss4"}

function RP:EscanearUnidades(e)
    local jefe = e.jefe
    local tipo = jefe.tipo

    local function revisar(u)
        local guid = UnitGUID(u)
        if not guid then return false end
        local npc = RP:NpcID(guid)
        -- (3.1.1) comandante enemigo atacable -> su nave es la enemiga
        if tipo == "faccion" and npc and jefe.comandantes and jefe.comandantes[npc] and not e.naveEnemiga then
            if UnitCanAttack("player", u) then
                e.naveEnemiga = jefe.comandantes[npc]
                RP:Debug("Nave enemiga (por comandante): " .. tostring(e.naveEnemiga))
            end
            return false
        end
        if not npc or not jefe.idsSet[npc] then return false end
        local maxVida = UnitHealthMax(u)
        if not maxVida or maxVida <= 0 then return false end
        local vida = UnitHealth(u) / maxVida

        if tipo == "faccion" then
            if not e.naveEnemiga and UnitCanAttack("player", u) then
                e.naveEnemiga = npc
                RP:Debug("Nave enemiga (atacable): " .. tostring(npc))
            end
            if RP:EsNaveEnemiga(jefe, npc, e) then
                if not e.vidaMin[npc] or vida < e.vidaMin[npc] then e.vidaMin[npc] = vida end
                if vida <= 0.01 then RP:RegistrarKill(jefe, "nave", e) return true end
            end
            return false
        end

        if not e.vidaMin[npc] or vida < e.vidaMin[npc] then e.vidaMin[npc] = vida end

        if tipo == "rendicion" then
            if UnitCanAttack("player", u) then
                e.atacable[npc] = true
            elseif e.atacable[npc] and not UnitIsDead(u) then
                RP:RegistrarKill(jefe, "rendicion", e)
                return true
            end
        elseif tipo == "sanar" then
            if vida < 0.9 then e.vistoBajo = true end
            if e.vistoBajo and vida >= 0.995 then
                RP:RegistrarKill(jefe, "sanar", e)
                return true
            end
        end
        return false
    end

    for _, u in ipairs(UNIDADES_FIJAS) do
        if revisar(u) then return end
    end
    local n = GetNumRaidMembers()
    if n > 0 then
        for i = 1, n do
            if revisar("raid" .. i .. "target") then return end
        end
    else
        for i = 1, GetNumPartyMembers() do
            if revisar("party" .. i .. "target") then return end
        end
    end
end

-- Se ejecuta cada 0,5 s
function RP:RevisarEncuentro()
    local e = RP.encuentro
    if not e then return end
    local ahora = GetTime()
    if RP:GrupoEnCombate() then
        e.enCombate = true
        e.ultimoCombate = ahora
    end
    if e.enCombate then
        RP:EscanearUnidades(e)
        if RP.encuentro ~= e then return end
    end
    if ahora - e.ultimoCombate >= 5 then
        RP:FinSinKill(e)
    end
end

function RP:FinSinKill(e)
    if RP.encuentro == e then RP.encuentro = nil end
    if not e.enCombate then return end
    local jefe = e.jefe
    local muertos = RP:ProporcionMuertos()
    local vidaMin = RP:VidaMinima(e)

    -- Jefes que se rinden / nave enemiga: si la mayoría sigue viva y su vida llegó casi a 0, es victoria.
    if (jefe.tipo == "rendicion" or jefe.tipo == "faccion") and muertos < 0.5
        and vidaMin and vidaMin <= RP.REGLAS.vidaRendicion then
        RP:RegistrarKill(jefe, "heuristica", e)
        return
    end

    if muertos >= 0.5 then
        RP:ProgramarWipe(jefe, e)
    else
        RP:Debug("Encuentro reiniciado sin wipe: " .. jefe.nombre)
    end
end

---------------------------------------------------------------------
-- Wipes y muertes
---------------------------------------------------------------------
function RP:ProgramarWipe(jefe, e)
    RP:CancelarWipe(jefe)
    local duracion = (e.ultimoCombate or GetTime()) - e.inicio
    RP:Debug(format("Posible wipe en %s; se confirma en %ds.", jefe.nombre, RP.REGLAS.esperaWipe))
    RP.wipesPendientes[jefe.id] = RP:After(RP.REGLAS.esperaWipe, function()
        RP.wipesPendientes[jefe.id] = nil
        if jefe.ignorarMuertesBajo and (RP:VidaMinima(e) or 1) <= jefe.ignorarMuertesBajo then return end
        local ch = RP.char
        ch.stats.wipes = ch.stats.wipes + 1
        ch.wipesJefe[jefe.id] = (ch.wipesJefe[jefe.id] or 0) + 1
        local real = RP:SumarPuntos(-RP.REGLAS.wipe, "wipe", format("Wipe en %s (%s)", jefe.nombre, RP:Duracion(duracion)))
        if RP.db.config.avisarChat then
            RP:Print(format("|cffff4040%d|r por wipe en %s.", real, jefe.nombre))
        end
    end)
end

function RP:CancelarWipe(jefe)
    local t = RP.wipesPendientes[jefe.id]
    if t then
        RP:Cancelar(t)
        RP.wipesPendientes[jefe.id] = nil
    end
end

function RP:MuerteJugador()
    local e = RP.encuentro
    if not e or e.muerteContada then return end
    -- Esperamos 1 s para descartar Fingir muerte
    RP:After(1, function()
        if e.muerteContada or not UnitIsDeadOrGhost("player") then return end
        e.muerteContada = true
        local jefe = e.jefe
        if jefe.ignorarMuertesBajo and (RP:VidaMinima(e) or 1) <= jefe.ignorarMuertesBajo then return end
        RP.char.stats.muertes = RP.char.stats.muertes + 1
        local real = RP:SumarPuntos(-RP.REGLAS.muerte, "muerte", "Muerte en " .. jefe.nombre)
        if RP.db.config.avisarChat and real ~= 0 then
            RP:Print(format("|cffff4040%d|r por morir en %s.", real, jefe.nombre))
        end
    end)
end

---------------------------------------------------------------------
-- Registro de kills
---------------------------------------------------------------------
-- fuente: "muerte", "rendicion", "sanar", "nave", "heuristica", "grito", "red", "manual"
function RP:RegistrarKill(jefe, fuente, e)
    local banda = jefe.banda
    local modo = RP:ModoParaBanda(banda, RP:ModoActual())
    if not modo then return end

    local clave = jefe.id .. "|" .. modo
    local ahoraG = GetTime()
    local previo = RP.killsRecientes[clave]
    if previo and ahoraG - previo < 600 then return end
    RP.killsRecientes[clave] = ahoraG
    RP:CancelarWipe(jefe)

    e = e or RP.encuentro
    if e and e.jefe ~= jefe then e = nil end
    if RP.encuentro and RP.encuentro.jefe == jefe then RP.encuentro = nil end

    local duracion = e and (ahoraG - e.inicio) or nil
    local dragones
    if e and jefe.dragones then
        dragones = 0
        for id in pairs(e.dragonesVistos) do
            if not e.dragonesMuertos[id] then dragones = dragones + 1 end
        end
    end

    -- Progreso
    local ch = RP.char
    local prog = ch.progreso[jefe.id]
    if not prog then prog = {}; ch.progreso[jefe.id] = prog end
    local p = prog[modo]
    local primera = (p == nil)
    if not p then p = {k = 0, f = time()}; prog[modo] = p end
    p.k = p.k + 1
    p.u = time()
    if duracion and duracion > 10 and (not p.m or duracion < p.m) then p.m = floor(duracion) end
    ch.stats.kills = ch.stats.kills + 1
    RP:AnotarTestigos(clave)

    local nombreInst = GetInstanceInfo()
    if nombreInst then RP.db.instancias[banda.clave] = nombreInst end

    -- 3.2: a partir de aquí el kill ya está anotado. Si algo de lo que sigue (puntos, avisos,
    -- ventana, red) da un error, se informa pero el jefe queda marcado igual.
    local ok, err = pcall(RP.PuntuarKill, RP, jefe, modo, clave, primera, duracion, dragones, fuente)
    if not ok then geterrorhandler()(err) end
    RequestRaidInfo()
    RP:OfrecerGuardar(jefe, modo)
    RP:Debug(format("Kill registrado: %s (%s) vía %s", jefe.nombre, modo, tostring(fuente)))
    pcall(RP.RefrescarUI, RP)
end

function RP:PuntuarKill(jefe, modo, clave, primera, duracion, dragones, fuente)
    local ch = RP.char
    local banda = jefe.banda
    -- Puntos: una vez por jefe y modo en cada ID de banda
    local texto = format("%s (%s)", jefe.nombre, modo)
    local ahora = time()
    local bloqueo = ch.premiado[clave]
    if bloqueo and ahora < bloqueo then
        RP:AgregarHistorial(0, "kill", texto .. " - ya puntuado en este ID")
        if RP.db.config.avisarChat then
            RP:Print(format("%s eliminado. Ya obtuviste puntos por este jefe en el ID actual.", texto))
        end
    else
        local puntos = RP:PuntosJefe(jefe, modo)
        local extras = {}
        if primera then
            puntos = puntos * (1 + RP.REGLAS.primeraVez)
            extras[#extras + 1] = "primera vez"
        end
        if dragones and dragones > 0 then
            puntos = puntos * (1 + dragones * RP.REGLAS.porDragon)
            extras[#extras + 1] = dragones .. " dragones"
        end
        if duracion then extras[#extras + 1] = RP:Duracion(duracion) end
        if #extras > 0 then texto = texto .. " [" .. table.concat(extras, ", ") .. "]" end

        ch.premiado[clave] = ahora + 86400   -- provisional; se ajusta con el bloqueo real
        RP.pendienteBloqueo[clave] = modo    -- 3.2: guardado en el personaje

        local real = RP:SumarPuntos(puntos, "kill", texto)
        if RP.db.config.avisarChat then
            RP:Print(format("|cff00ff00+%d|r por %s", real, texto))
        end
    end

    if fuente ~= "red" then
        RP:EnviarKill(jefe, modo)
    end
    -- Si la derrota se detectó sin grito, aprendemos el grito real del jefe
    if fuente ~= "grito" and fuente ~= "red" then
        RP:PrepararAprendizaje(jefe)
    end
end

---------------------------------------------------------------------
-- 3.2: guardar al momento. WoW solo escribe las SavedVariables al salir o al recargar:
-- si el juego se cierra de golpe, se pierde lo de la sesión. Tras cada jefe, ya fuera de
-- combate, se ofrece recargar (un clic: el juego no deja hacerlo solo).
---------------------------------------------------------------------
StaticPopupDialogs["RAIDERPOINTS_GUARDAR"] = {
    text = "|cff33ccffRaiderPoints:|r %s registrado.\n¿Guardar ahora? Recarga la interfaz (unos segundos) y así no se pierde aunque el juego se cierre.",
    button1 = "Guardar",
    button2 = "Ahora no",
    button3 = "No preguntar más",
    OnAccept = function() ReloadUI() end,
    OnAlt = function()
        RP.db.config.ofrecerGuardar = false
        RP:Print("Ya no se ofrecerá guardar tras cada jefe. Usa |cff33bfff/rp guardar|r para guardar o |cff33bfff/rp guardar auto|r para volver a activarlo.")
    end,
    timeout = 60,
    whileDead = 1,
    hideOnEscape = 1,
}

function RP:OfrecerGuardar(jefe, modo)
    if not RP.db.config.ofrecerGuardar then return end
    RP.guardarTexto = format("%s (%s)", jefe.nombre, modo)
    if RP.esperaGuardar then return end
    local intentos = 0
    RP.esperaGuardar = RP:Cada(2, function()
        intentos = intentos + 1
        if intentos > 90 then RP:Cancelar(RP.esperaGuardar); RP.esperaGuardar = nil; return end
        if RP:GrupoEnCombate() or RP.encuentro or InCombatLockdown() then return end
        RP:Cancelar(RP.esperaGuardar); RP.esperaGuardar = nil
        StaticPopup_Show("RAIDERPOINTS_GUARDAR", RP.guardarTexto)
    end)
end

-- Kill recibido de otro miembro de la banda (p. ej. si estabas muerto lejos del jefe).
-- Solo se acepta si estás en la misma instancia y modo, y tu cliente vio ese encuentro
-- en los últimos 15 minutos: nadie puede "regalar" kills.
function RP:RecibirKill(remitente, idJefe, modo)
    local jefe = RP.jefePorId[idJefe or ""]
    if not jefe or not RP.enBanda then return end
    if not (UnitInRaid(remitente) or UnitInParty(remitente)) then return end
    if RP:ModoParaBanda(jefe.banda, RP:ModoActual()) ~= modo then return end
    local visto = RP.recientes[jefe.id]
    if not (visto and GetTime() - visto < 900) then return end
    RP:RegistrarKill(jefe, "red")
end

---------------------------------------------------------------------
-- Gritos: confirmación de victoria y aprendizaje del texto real del servidor
---------------------------------------------------------------------
local function JefeReciente(jefe)
    local visto = RP.recientes[jefe.id]
    return visto and GetTime() - visto < 900
end

-- Guarda el grito de derrota real del jefe (máx. 3 por jefe).
local function AprenderGrito(jefe, msg)
    if not msg or msg == "" then return end
    local fragmento = msg:sub(1, 60):lower()
    local lista = RP.db.gritosAprendidos[jefe.id] or {}
    for _, f in ipairs(lista) do
        if f == fragmento then return end
    end
    if #lista >= 3 then table.remove(lista, 1) end
    lista[#lista + 1] = fragmento
    RP.db.gritosAprendidos[jefe.id] = lista
    RP:Debug(format("Grito de derrota aprendido para %s: \"%s\"", jefe.nombre, fragmento))
end

local function UsaGritos(jefe)
    local t = jefe.tipo
    return jefe.gritos or t == "rendicion" or t == "sanar" or t == "faccion"
end

function RP:Grito(msg, remitente)
    if not RP.enBanda or not msg then return end
    local ahora = GetTime()

    -- Historial corto de gritos (para aprender el grito si la derrota se detecta por otra vía)
    local recientes = RP.gritosRecientes
    recientes[#recientes + 1] = {texto = msg, remitente = remitente, t = ahora}
    if #recientes > 10 then table.remove(recientes, 1) end

    -- Ventana de aprendizaje abierta tras una derrota detectada por estado/vida
    local a = RP.aprendiendo
    if a and ahora < a.hasta and remitente and RP.nombresJefe[remitente] == a.jefe then
        AprenderGrito(a.jefe, msg)
        RP.aprendiendo = nil
        return
    end

    local bajo = msg:lower()
    -- Textos de Data.lua (inglés y español)
    for _, g in ipairs(RP.gritos) do
        if JefeReciente(g.jefe) and bajo:find(g.texto, 1, true) then
            RP:RegistrarKill(g.jefe, "grito")
            return
        end
    end
    -- Textos aprendidos en tu servidor
    for idJefe, lista in pairs(RP.db.gritosAprendidos) do
        local jefe = RP.jefePorId[idJefe]
        if jefe and JefeReciente(jefe) then
            for _, f in ipairs(lista) do
                if bajo:find(f, 1, true) then
                    RP:RegistrarKill(jefe, "grito")
                    return
                end
            end
        end
    end
end

-- Tras detectar una derrota sin grito: aprender un grito del jefe de los últimos 3 s
-- o abrir una ventana de 10 s para el siguiente.
function RP:PrepararAprendizaje(jefe)
    if not UsaGritos(jefe) then return end
    local ahora = GetTime()
    for i = #RP.gritosRecientes, 1, -1 do
        local g = RP.gritosRecientes[i]
        if ahora - g.t > 3 then break end
        if g.remitente and RP.nombresJefe[g.remitente] == jefe then
            AprenderGrito(jefe, g.texto)
            return
        end
    end
    RP.aprendiendo = {jefe = jefe, hasta = ahora + 10}
end

---------------------------------------------------------------------
-- Bloqueos de ID de banda
-- En 3.3.5 GetSavedInstanceInfo da ID, tamaño, dificultad y reinicio (no la lista de jefes):
-- se combina con los kills registrados por el addon para saber qué jefes cayeron en cada ID.
---------------------------------------------------------------------
function RP:ActualizarBloqueos()
    local n = GetNumSavedInstances() or 0
    local ahora = time()
    local lista = {}
    for i = 1, n do
        local nombre, id, reset, dif, bloqueado, extendido, _, _, maxJug = GetSavedInstanceInfo(i)
        if nombre and bloqueado and reset and reset > 0 then
            local banda = RP:BandaPorInstancia(nombre)
            local tam = (maxJug == 10 or maxJug == 25) and maxJug or (((dif == 2 or dif == 4) and 25) or 10)
            if banda then RP.db.instancias[banda.clave] = nombre end
            lista[#lista + 1] = {
                nombre = nombre, id = id, caduca = ahora + reset, tam = tam,
                heroico = (dif == 3 or dif == 4), extendido = extendido and true or false, banda = banda,
            }
        end
    end
    table.sort(lista, function(a, b) return (a.banda and a.banda.orden or 0) > (b.banda and b.banda.orden or 0) end)
    RP.bloqueos = lista

    -- Ajustar la caducidad de los kills puntuados al reinicio real de su ID
    for clave, modo in pairs(RP.pendienteBloqueo) do
        local idJefe = clave:match("^(.-)|")
        local jefe = RP.jefePorId[idJefe or ""]
        if type(modo) ~= "string" or not RP.MODOS[modo] or not jefe then
            RP.pendienteBloqueo[clave] = nil
        else
          local tam = RP.MODOS[modo].tam
          for _, b in ipairs(lista) do
            if b.banda == jefe.banda and b.tam == tam then
                RP.char.premiado[clave] = b.caduca
                RP.pendienteBloqueo[clave] = nil
                break
            end
          end
        end
    end
    RP:RefrescarUI()
end

-- Bloqueos activos de una banda
function RP:BloqueosDeBanda(banda)
    local res = {}
    for _, b in ipairs(RP.bloqueos) do
        if b.banda == banda and b.caduca > time() then res[#res + 1] = b end
    end
    return res
end

local SEMANA = 7 * 86400

-- 3.2: ¿el jefe se mató (en un modo de ese tamaño) dentro de la semana del bloqueo b?
local function MatadoEnBloqueo(jefe, b)
    local pr = RP.char.progreso[jefe.id]
    if not pr then return false end
    for _, modo in ipairs(b.banda.modos) do
        local p = pr[modo]
        if p and p.u and RP.MODOS[modo].tam == b.tam and p.u > b.caduca - SEMANA and p.u <= b.caduca then return true end
        local caduca = RP.char.premiado[jefe.id .. "|" .. modo]
        if caduca and RP.MODOS[modo].tam == b.tam and math.abs(caduca - b.caduca) < 3600 then return true end
    end
    return false
end

function RP:MatadoEnBloqueo(jefe, b) return MatadoEnBloqueo(jefe, b) end

-- Jefes que registraste dentro de un ID concreto (por tamaño y fecha de reinicio)
function RP:JefesEnBloqueo(b)
    local muertos = {}
    if not b.banda then return muertos end
    for _, jefe in ipairs(b.banda.jefes) do
        if MatadoEnBloqueo(jefe, b) then muertos[#muertos + 1] = jefe end
    end
    return muertos
end

-- ¿El jefe ya cayó en tu ID actual de ese modo?
function RP:JefeEnIDActual(jefe, modo)
    local caduca = RP.char.premiado[jefe.id .. "|" .. modo]
    if caduca and caduca > time() then return true end
    -- 3.2: también si cayó durante la semana de un ID activo de ese tamaño
    local p = RP.char.progreso[jefe.id] and RP.char.progreso[jefe.id][modo]
    if not (p and p.u) then return false end
    for _, b in ipairs(RP:BloqueosDeBanda(jefe.banda)) do
        if b.tam == RP.MODOS[modo].tam and p.u > b.caduca - SEMANA then return true end
    end
    return false
end

function RP:TextoBloqueo(b)
    local muertos = RP:JefesEnBloqueo(b)
    local total = b.banda and #b.banda.jefes or 0
    return format("ID %s  ·  %d %s  ·  %d/%d jefes  ·  reinicia en %s%s",
        tostring(b.id), b.tam, b.heroico and "heroico" or "jugadores", #muertos, total,
        RP:TiempoRestante(b.caduca - time()), b.extendido and "  (extendido)" or "")
end

---------------------------------------------------------------------
-- Tiempo en banda (cada 60 s)
---------------------------------------------------------------------
function RP:TickTiempo()
    if not RP.enBanda or GetNumRaidMembers() == 0 or UnitIsAFK("player") then return end
    local nombre = GetInstanceInfo()
    local s = RP.sesion
    if not s then
        s = {instancia = nombre, minutos = 0}
        s.entrada = RP:AgregarHistorial(0, "tiempo", "Tiempo en " .. nombre)
        RP.sesion = s
    end
    s.minutos = s.minutos + 1
    RP.char.stats.minutos = RP.char.stats.minutos + 1
    s.entrada.texto = format("Tiempo en %s (%s)", nombre, RP:Duracion(s.minutos * 60))
    if s.minutos % RP.REGLAS.tiempoMinutos == 0 then
        RP:SumarPuntos(RP.REGLAS.tiempoPuntos, "tiempo", nil, s.entrada)
    else
        RP:RefrescarUI()
    end
end

function RP:CerrarSesion()
    local s = RP.sesion
    RP.sesion = nil
    if s and s.entrada and (s.entrada.p or 0) == 0 then
        RP:QuitarHistorial(s.entrada)
    end
end

---------------------------------------------------------------------
-- Texto de estado (perfil y /rp estado)
---------------------------------------------------------------------
function RP:TextoEstado()
    if not RP.enBanda then
        return "|cff888888Fuera de banda. Los puntos se ganan dentro de las bandas de WotLK.|r"
    end
    local modo, nombre = RP:ModoActual()
    local txt = format("|cff00ff00En banda:|r %s (%s)", nombre or "?", modo or "?")
    local e = RP.encuentro
    if e then
        if e.enCombate then
            txt = txt .. format("   |cffff8800Encuentro:|r %s (%s)", e.jefe.nombre, RP:Duracion(GetTime() - e.inicio))
        else
            txt = txt .. format("   |cffff8800Detectado:|r %s", e.jefe.nombre)
        end
    end
    if RP.sesion then
        txt = txt .. format("   |cff88ccffSesión:|r %s", RP:Duracion(RP.sesion.minutos * 60))
    end
    return txt
end
