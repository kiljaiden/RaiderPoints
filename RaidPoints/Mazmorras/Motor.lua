if RaidPointsLite.reposo then return end -- RaiderPoints - Mazmorras/Motor.lua (5.0)
-- DungeonPoints (DP): rastrea las mazmorras de 5 jugadores. Detecta cada jefe (muerte o grito de fin),
-- mide el tiempo, cuenta muertes y wipes, y premia la mazmorra completa en una sola visita.
-- Cada jefe puntúa una vez por modo hasta el siguiente reinicio diario. Todo pasa por la bóveda.

RaiderPoints = RaiderPoints or {}
local RP = RaiderPoints

local format, floor, max = string.format, math.floor, math.max

-- datos del personaje (se añaden a los de Core.lua)
RP.CHAR_DEFECTO.dp = 0
RP.CHAR_DEFECTO.premiadoDP = {}   -- [jefeId|modo] o [c|mazmorra|modo] = caducidad
RP.CHAR_DEFECTO.mazmorras = {
    progreso = {},    -- [jefeId] = {N = {k, f, u, m}, H = {...}}
    completas = {},   -- [mazmorra] = {N = n, H = n}
    mejor = {},       -- [mazmorra] = {N = segundos, H = segundos}
    muertes = 0, wipes = 0, jefes = 0,
}
RP.DB_DEFECTO.mazInstancias = {}

local MODOS_DP = {N = "Normal", H = "Heroico"}
RP.MODOS_DP = MODOS_DP

local function DatosM() return RP.char.mazmorras end

-- caducidad del premio: siguiente reinicio diario
local function Caducidad()
    local r = GetQuestResetTime and GetQuestResetTime() or 0
    if not r or r <= 0 or r > 86400 then r = 86400 end
    return time() + r
end

---------------------------------------------------------------------
-- Estado de la visita
---------------------------------------------------------------------
local visita        -- {inst, modo, m, inicio, jefes = {[jefeId] = true}, entrada, completa, salida}
local enc = {}      -- encuentros activos: [jefeId] = {inicio, ultimo, muertos = {}, muerte}
local recientes = {}

function RP:VisitaMazmorra() return visita end

local function ModoInstancia()
    local nombre, tipo, dif = GetInstanceInfo()
    if tipo ~= "party" then return nil end
    return nombre, (dif == 2) and "H" or "N"
end

local function ActualizarZona()
    local nombre, modo = ModoInstancia()
    if nombre then
        if not visita or visita.inst ~= nombre or visita.modo ~= modo
            or (visita.salida and time() - visita.salida > 1800) then
            visita = {inst = nombre, modo = modo, m = RP:MazmorraPorInstancia(nombre), inicio = time(), jefes = {}}
        end
        visita.salida = nil
        RP.enMazmorra = true
    else
        if visita and not visita.salida then visita.salida = time() end
        RP.enMazmorra = false
        wipe(enc)
    end
    pcall(RP.RefrescarUI, RP)
end

---------------------------------------------------------------------
-- Puntos (DP)
---------------------------------------------------------------------
-- Suma (o resta) DP. Nunca baja de 0. Devuelve el cambio real.
function RP:SumarDP(cantidad, tipo, texto, entrada)
    local ch = RP.char
    cantidad = floor(cantidad + 0.5)
    local antes = ch.dp or 0
    local despues = max(0, antes + cantidad)
    local real = despues - antes
    ch.dp = despues
    if entrada then
        RP:AnotarDP(entrada, real)
    else
        RP:AgregarHistorial(0, tipo or "mazmorra", texto, real)
    end
    if real ~= 0 then
        if tipo ~= "silencio" then
            RP:Notificar(format("%+d DP", real), texto or (entrada and entrada.texto) or "", real > 0 and {0.4, 0.8, 1} or {1, 0.35, 0.35})
        end
        local a = RP:RangoDP(antes)
        local d, r = RP:RangoDP(despues)
        if d > a then
            RP:Print(format("¡Nuevo rango de mazmorras: %s%s|r!", RP:ColorHex(r.color), r.nombre))
            RP:Notificar("¡Rango de mazmorras: " .. r.nombre .. "!", format("Has alcanzado %d DP", despues), r.color)
        end
        RP:DifundirEstado()
    end
    RP:RefrescarUI()
    return real
end

local function EntradaVisita()
    if not visita.entrada then
        local m = visita.m
        visita.entrada = RP:AgregarHistorial(0, "mazmorra", format("%s (%s)", m and m.nombre or visita.inst, MODOS_DP[visita.modo]), 0)
    end
    return visita.entrada
end

local function TextoVisita()
    local m = visita.m
    local n = 0
    for _ in pairs(visita.jefes) do n = n + 1 end
    local total = m and m.total[visita.modo] or n
    return format("%s (%s): %d/%d jefes · %s%s", m and m.nombre or visita.inst, MODOS_DP[visita.modo], n, total,
        RP:Duracion(time() - visita.inicio), visita.completa and " · completa" or "")
end

---------------------------------------------------------------------
-- Jefes
---------------------------------------------------------------------
local function Completa(m, modo)
    local hechos, azar = 0, 0
    for _, j in ipairs(m.jefes) do
        if visita.jefes[j.id] then
            if j.azar then azar = azar + 1
            elseif not (j.heroico and modo == "N") then hechos = hechos + 1 end
        end
    end
    if m.aleatorios then hechos = hechos + math.min(azar, m.aleatorios) end
    return hechos >= m.total[modo]
end

function RP:CompletarMazmorra(m, modo)
    local d = DatosM()
    local duracion = time() - visita.inicio
    d.completas[m.clave] = d.completas[m.clave] or {}
    d.completas[m.clave][modo] = (d.completas[m.clave][modo] or 0) + 1
    d.mejor[m.clave] = d.mejor[m.clave] or {}
    local antes = d.mejor[m.clave][modo]
    local record = duracion > 60 and (not antes or duracion < antes)
    if record then d.mejor[m.clave][modo] = duracion end
    visita.completa = true
    RP:AnotarTestigos("c|" .. m.clave .. "|" .. modo)

    local clave = "c|" .. m.clave .. "|" .. modo
    local ch = RP.char
    local bloqueo = ch.premiadoDP[clave]
    local entrada = EntradaVisita()
    if not bloqueo or time() >= bloqueo then
        ch.premiadoDP[clave] = Caducidad()
        local bono = m.base * RP.REGLAS_DP.completa * (modo == "H" and RP.REGLAS_DP.heroico or 1)
        local real = RP:SumarDP(bono, "mazmorra", nil, entrada)
        RP:Print(format("|cff66ccff%s completa|r en %s%s: |cff00ff00+%d DP|r", m.nombre, RP:Duracion(duracion),
            record and " (|cffffd100¡récord!|r)" or "", real))
    else
        RP:Print(format("%s completa en %s%s. El bono de mazmorra completa ya lo cobraste hoy.", m.nombre,
            RP:Duracion(duracion), record and " (|cffffd100¡récord!|r)" or ""))
    end
    entrada.texto = TextoVisita()
end

function RP:RegistrarJefeMazmorra(j, fuente, duracion)
    if recientes[j.id] and GetTime() - recientes[j.id] < 120 then return end
    recientes[j.id] = GetTime()
    local nombreInst, modo = ModoInstancia()
    if not nombreInst then return end
    if not visita or visita.inst ~= nombreInst then ActualizarZona() end
    local m = j.maz
    if not visita.m then visita.m = m end
    RP.db.mazInstancias[m.clave] = nombreInst
    visita.jefes[j.id] = true
    enc[j.id] = nil

    local d = DatosM()
    local pr = d.progreso[j.id]
    if not pr then pr = {}; d.progreso[j.id] = pr end
    local p = pr[modo]
    local primera = (p == nil)
    if not p then p = {k = 0, f = time()}; pr[modo] = p end
    p.k = p.k + 1
    p.u = time()
    if duracion and duracion > 5 and (not p.m or duracion < p.m) then p.m = floor(duracion) end
    d.jefes = (d.jefes or 0) + 1
    RP:AnotarTestigos(j.id .. "|" .. modo)

    local ch = RP.char
    local clave = j.id .. "|" .. modo
    local entrada = EntradaVisita()
    local bloqueo = ch.premiadoDP[clave]
    if bloqueo and time() < bloqueo then
        if RP.db.config.avisarChat then
            RP:Print(format("%s derrotado. Ya cobraste sus DP hoy (vuelve tras el reinicio diario).", j.nombre))
        end
    else
        ch.premiadoDP[clave] = Caducidad()
        local puntos = RP:PuntosJefeMazmorra(j, modo)
        if primera then puntos = puntos * (1 + RP.REGLAS_DP.primeraVez) end
        local real = RP:SumarDP(puntos, "mazmorra", nil, entrada)
        if RP.db.config.avisarChat then
            RP:Print(format("|cff00ff00+%d DP|r por %s (%s)%s%s", real, j.nombre, MODOS_DP[modo],
                primera and " [primera vez]" or "", duracion and (" · " .. RP:Duracion(duracion)) or ""))
        end
    end
    entrada.texto = TextoVisita()
    if not visita.completa and Completa(m, modo) then RP:CompletarMazmorra(m, modo) end
    RP:Debug(format("Jefe de mazmorra: %s (%s) vía %s", j.nombre, modo, tostring(fuente)))
    pcall(RP.RefrescarUI, RP)
end

function RP:MuerteMazmorra(j)
    local d = DatosM()
    d.muertes = (d.muertes or 0) + 1
    local real = RP:SumarDP(-RP.REGLAS_DP.muerte, "mazmorra", "Muerte en " .. j.nombre)
    if RP.db.config.avisarChat and real ~= 0 then RP:Print(format("|cffff4040%d DP|r por morir en %s.", real, j.nombre)) end
end

function RP:WipeMazmorra(j)
    local d = DatosM()
    d.wipes = (d.wipes or 0) + 1
    local real = RP:SumarDP(-RP.REGLAS_DP.wipe, "mazmorra", "Wipe en " .. j.nombre)
    if RP.db.config.avisarChat and real ~= 0 then RP:Print(format("|cffff4040%d DP|r por wipe en %s.", real, j.nombre)) end
end

---------------------------------------------------------------------
-- Detección
---------------------------------------------------------------------
local function GrupoEnCombate()
    if UnitAffectingCombat("player") then return true end
    for i = 1, GetNumPartyMembers() do
        if UnitAffectingCombat("party" .. i) then return true end
    end
    return false
end

local function Tocar(j)
    local e = enc[j.id]
    if not e then e = {inicio = GetTime(), muertos = {}}; enc[j.id] = e end
    e.ultimo = GetTime()
    return e
end

local revisando = false
local function RevisarFin()
    if revisando then return end
    revisando = true
    local intentos = 0
    local function paso()
        intentos = intentos + 1
        if GrupoEnCombate() and intentos < 40 then RP:After(3, paso) return end
        revisando = false
        for id, e in pairs(enc) do
            local j = RP.mazJefePorId[id]
            if j and e.muerte then RP:WipeMazmorra(j) end
            enc[id] = nil
        end
    end
    RP:After(4, paso)
end

local miGUID
local function EventoCombate(_, sub, srcGUID, _, _, dstGUID)
    local npc = RP:NpcID(dstGUID)
    local j = npc and RP.mazPorNPC[npc]
    if sub == "UNIT_DIED" then
        if j then
            if j.tipo == "grito" then return end
            local e = Tocar(j)
            if j.tipo == "todos" then
                e.muertos[npc] = true
                for _, id in ipairs(j.ids) do if not e.muertos[id] then return end end
            end
            RP:RegistrarJefeMazmorra(j, "muerte", GetTime() - e.inicio)
        elseif dstGUID == miGUID then
            for id, e in pairs(enc) do
                if e.ultimo and GetTime() - e.ultimo < 30 and not e.muerte then
                    e.muerte = true
                    local jj = RP.mazJefePorId[id]
                    RP:After(1, function() if UnitIsDeadOrGhost("player") then RP:MuerteMazmorra(jj) end end)
                end
            end
        end
        return
    end
    if j then Tocar(j) return end
    local s = RP:NpcID(srcGUID)
    local js = s and RP.mazPorNPC[s]
    if js then Tocar(js) end
end

local function Grito(msg)
    if not RP.enMazmorra or not msg then return end
    local texto = msg:lower()
    for _, g in ipairs(RP.mazGritos) do
        if texto:find(g.texto, 1, true) then
            local e = enc[g.jefe.id]
            RP:RegistrarJefeMazmorra(g.jefe, "grito", e and (GetTime() - e.inicio) or nil)
            return
        end
    end
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_ENTERING_WORLD")
f:RegisterEvent("ZONE_CHANGED_NEW_AREA")
f:RegisterEvent("PLAYER_REGEN_ENABLED")
f:RegisterEvent("CHAT_MSG_MONSTER_YELL")
f:RegisterEvent("CHAT_MSG_MONSTER_SAY")
f:SetScript("OnEvent", function(self, evento, ...)
    if not RP.char then return end
    if evento == "COMBAT_LOG_EVENT_UNFILTERED" then
        EventoCombate(...)
    elseif evento == "PLAYER_ENTERING_WORLD" or evento == "ZONE_CHANGED_NEW_AREA" then
        miGUID = UnitGUID("player")
        ActualizarZona()
        if RP.enMazmorra then self:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
        else self:UnregisterEvent("COMBAT_LOG_EVENT_UNFILTERED") end
    elseif evento == "PLAYER_REGEN_ENABLED" then
        if RP.enMazmorra and next(enc) then RevisarFin() end
    else
        Grito(...)
    end
end)

---------------------------------------------------------------------
-- Consultas para la interfaz
---------------------------------------------------------------------
-- jefes distintos derrotados de una mazmorra en un modo
function RP:ConteoMazmorra(m, modo)
    local d = DatosM()
    local n, azar = 0, 0
    for _, j in ipairs(m.jefes) do
        local pr = d.progreso[j.id]
        if pr and pr[modo] then
            if j.azar then azar = azar + 1 elseif not (j.heroico and modo == "N") then n = n + 1 end
        end
    end
    if m.aleatorios then n = n + math.min(azar, m.aleatorios) end
    return n, m.total[modo]
end

function RP:TextoEstadoMazmorra()
    if not visita or visita.salida then return "No estás en una mazmorra." end
    return TextoVisita()
end
