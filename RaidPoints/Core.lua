if RaidPointsLite.reposo then return end -- RaiderPoints - Core.lua
-- Utilidades, base de datos guardada, puntuación, rangos, progreso e historial.

RaiderPoints = RaiderPoints or {}
local RP = RaiderPoints

local floor, max = math.floor, math.max
local format = string.format

-- Estado en memoria (no se guarda)
RP.encuentro = nil          -- encuentro de jefe en curso
RP.recientes = {}           -- [jefeId] = GetTime() del último enganche
RP.killsRecientes = {}      -- [jefeId|modo] = GetTime() (evita duplicados)
RP.wipesPendientes = {}     -- [jefeId] = temporizador
RP.pendienteBloqueo = {}    -- [jefeId|modo] = {banda, modo}
RP.hermandad = {}           -- [nombre] = datos del roster
RP.bloqueos = {}            -- IDs de banda activos (GetSavedInstanceInfo)
RP.nombresJefe = {}         -- [nombre localizado del NPC] = jefe (aprendido del registro de combate)
RP.gritosRecientes = {}     -- últimos gritos de NPC {texto, remitente, t}
RP.agrupados = {}

---------------------------------------------------------------------
-- Valores por defecto (definidos en un único sitio)
---------------------------------------------------------------------
RP.DB_DEFECTO = {
    version = 3,
    config = {
        tooltip = true,
        minimapa = true,
        avisarChat = true,
        notificaciones = true,
        syncHermandad = true,   -- compartir tus puntos con la hermandad conectada
        syncGlobal = true,      -- compartir tus puntos por el canal oculto "RaiderPoints"
        debug = false,
        ofrecerGuardar = true,  -- 3.2: ofrecer guardar (recargar) tras cada jefe, fuera de combate
    },
    cache = {},             -- [nombre] = {p, c, k, prog, t} datos recibidos de otros jugadores
    instancias = {},        -- [claveBanda] = nombre localizado de la instancia
    gritosAprendidos = {},  -- [jefeId] = {fragmento, ...} gritos de derrota reales de tu servidor
    ui = {pos = nil, minimapAngulo = 200},
}

RP.CHAR_DEFECTO = {
    version = 3,
    puntos = 0,
    stats = {kills = 0, wipes = 0, muertes = 0, minutos = 0},
    progreso = {},          -- [jefeId][modo] = {k = kills, f = primera, u = última, m = mejor tiempo}
    wipesJefe = {},         -- [jefeId] = wipes
    premiado = {},          -- [jefeId|modo] = caducidad (time) del ID en el que ya puntuó
    pendiente = {},         -- 3.2: [jefeId|modo] = modo; kills a la espera del bloqueo real (antes solo en memoria)
    historial = {},         -- {t, p, tipo, texto}
}

RP.MAX_HISTORIAL = 400

---------------------------------------------------------------------
-- Mensajes
---------------------------------------------------------------------
function RP:Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cff33ccffRaiderPoints:|r " .. tostring(msg))
end

function RP:Debug(msg)
    if RP.db and RP.db.config.debug then
        DEFAULT_CHAT_FRAME:AddMessage("|cff888888[RP debug]|r " .. tostring(msg))
    end
end

---------------------------------------------------------------------
-- Temporizadores (3.3.5 no tiene C_Timer)
---------------------------------------------------------------------
local temporizadores = {}
local marcoTiempo = CreateFrame("Frame")
marcoTiempo:SetScript("OnUpdate", function()
    local ahora = GetTime()
    for i = #temporizadores, 1, -1 do
        local t = temporizadores[i]
        if t.cancelado then
            table.remove(temporizadores, i)
        elseif ahora >= t.en then
            if t.cada then
                t.en = ahora + t.cada
            else
                table.remove(temporizadores, i)
            end
            local ok, err = pcall(t.fn)
            if not ok then geterrorhandler()(err) end
        end
    end
end)

function RP:After(seg, fn)
    local t = {en = GetTime() + seg, fn = fn}
    temporizadores[#temporizadores + 1] = t
    return t
end

function RP:Cada(seg, fn)
    local t = {en = GetTime() + seg, cada = seg, fn = fn}
    temporizadores[#temporizadores + 1] = t
    return t
end

function RP:Cancelar(t)
    if t then t.cancelado = true end
end

-- Agrupa llamadas seguidas: fn se ejecuta una sola vez, 'seg' segundos después de la primera.
function RP:Agrupar(nombre, seg, fn)
    if RP.agrupados[nombre] then return end
    RP.agrupados[nombre] = RP:After(seg, function()
        RP.agrupados[nombre] = nil
        fn()
    end)
end

---------------------------------------------------------------------
-- Tablas y base de datos
---------------------------------------------------------------------
function RP:Copiar(t)
    if type(t) ~= "table" then return t end
    local c = {}
    for k, v in pairs(t) do c[k] = RP:Copiar(v) end
    return c
end

function RP:AplicarDefectos(destino, defecto)
    for k, v in pairs(defecto) do
        if destino[k] == nil then
            destino[k] = RP:Copiar(v)
        elseif type(v) == "table" and type(destino[k]) == "table" and v[1] == nil then
            RP:AplicarDefectos(destino[k], v)
        end
    end
end

function RP:IniciarBD()
    if type(RaidPointsLiteDB) ~= "table" then RaidPointsLiteDB = {} end
    if type(RaidPointsLiteCharDB) ~= "table" then RaidPointsLiteCharDB = {} end
    RP:AplicarDefectos(RaidPointsLiteDB, RP.DB_DEFECTO)
    RP:AplicarDefectos(RaidPointsLiteCharDB, RP.CHAR_DEFECTO)
    RP.db = RaidPointsLiteDB
    RP.char = RaidPointsLiteCharDB
    RP.pendienteBloqueo = RP.char.pendiente   -- 3.2: sobrevive a /reload y a un cierre del juego

    local ahora = time()
    local limite = ahora - 60 * 86400
    for nombre, d in pairs(RP.db.cache) do
        if type(d) ~= "table" or (d.t or 0) < limite then RP.db.cache[nombre] = nil end
    end
    RP.char.testigos = nil                    -- hasta la 6.0; ahora es RP.char.registro (Recuperar.lua)
    RP:LimpiarRegistro(RP.char)
    for clave, caduca in pairs(RP.char.premiado) do
        if type(caduca) ~= "number" or caduca <= ahora then RP.char.premiado[clave] = nil end
    end
end

---------------------------------------------------------------------
-- Formato
---------------------------------------------------------------------
function RP:ColorHex(c)
    return format("|cff%02x%02x%02x", floor(c[1] * 255), floor(c[2] * 255), floor(c[3] * 255))
end

function RP:ColorClase(clase)
    local c = clase and RAID_CLASS_COLORS[clase]
    if c then
        return format("|cff%02x%02x%02x", floor(c.r * 255), floor(c.g * 255), floor(c.b * 255))
    end
    return "|cffffffff"
end

function RP:Duracion(seg)
    seg = floor(seg or 0)
    local h = floor(seg / 3600)
    local m = floor((seg % 3600) / 60)
    local s = seg % 60
    if h > 0 then return format("%dh %02dm", h, m) end
    if m > 0 then return format("%dm %02ds", m, s) end
    return format("%ds", s)
end

function RP:TiempoRestante(seg)
    seg = max(0, floor(seg or 0))
    local d = floor(seg / 86400)
    local h = floor((seg % 86400) / 3600)
    local m = floor((seg % 3600) / 60)
    if d > 0 then return format("%dd %dh", d, h) end
    if h > 0 then return format("%dh %02dm", h, m) end
    return format("%dm", m)
end

---------------------------------------------------------------------
-- Rangos
---------------------------------------------------------------------
function RP:Rango(puntos)
    puntos = puntos or 0
    local idx = 1
    for i, r in ipairs(RP.RANGOS) do
        if puntos >= r.min then idx = i end
    end
    return idx, RP.RANGOS[idx], RP.RANGOS[idx + 1]
end

function RP:TextoPuntos(puntos)
    local _, r = RP:Rango(puntos)
    return RP:ColorHex(r.color) .. puntos .. "|r"
end

---------------------------------------------------------------------
-- Historial y puntos
---------------------------------------------------------------------
function RP:AgregarHistorial(puntos, tipo, texto)
    local h = RP.char.historial
    local entrada = {t = time(), p = puntos, tipo = tipo, texto = texto}
    h[#h + 1] = entrada
    while #h > RP.MAX_HISTORIAL do table.remove(h, 1) end
    RP:RefrescarUI()
    return entrada
end

function RP:QuitarHistorial(entrada)
    local h = RP.char.historial
    for i = #h, 1, -1 do
        if h[i] == entrada then table.remove(h, i) return end
    end
end

-- Suma (o resta) puntos. La puntuación nunca baja de 0. Devuelve el cambio real.
-- Si se pasa 'entrada', se acumula en esa entrada del historial en lugar de crear otra.
function RP:SumarPuntos(cantidad, tipo, texto, entrada)
    cantidad = floor(cantidad + 0.5)
    local antes = RP.char.puntos
    local despues = max(0, antes + cantidad)
    local real = despues - antes
    RP.char.puntos = despues

    if entrada then
        entrada.p = (entrada.p or 0) + real
    elseif tipo then
        RP:AgregarHistorial(real, tipo, texto)
    end

    if real ~= 0 then
        if tipo and tipo ~= "tiempo" then
            RP:Notificar(format("%+d RP", real), texto or "", real > 0 and {0.3, 0.9, 0.45} or {1, 0.35, 0.35})
        end
        local idxAntes = RP:Rango(antes)
        local idxDespues, rango = RP:Rango(despues)
        if idxDespues > idxAntes then
            RP:Print(format("¡Has subido a rango %s%s|r!", RP:ColorHex(rango.color), rango.nombre))
            RP:Notificar("¡Nuevo rango: " .. rango.nombre .. "!", format("Has alcanzado %d RP", despues), rango.color)
        elseif idxDespues < idxAntes then
            RP:Print(format("Has bajado a rango %s%s|r.", RP:ColorHex(rango.color), rango.nombre))
        end
        RP:DifundirEstado()
    end
    RP:RefrescarUI()
    return real
end

---------------------------------------------------------------------
-- Progreso
---------------------------------------------------------------------
function RP:PuntosJefe(jefe, modo)
    return (jefe.banda.base or 10) * (jefe.peso or 1) * (RP.REGLAS.multModo[modo] or 1)
end

function RP:ConteoBanda(banda, modo)
    local n = 0
    for _, jefe in ipairs(banda.jefes) do
        local p = RP.char.progreso[jefe.id]
        if p and p[modo] then n = n + 1 end
    end
    return n, #banda.jefes
end

-- Modo más representativo de una banda: jefes matados × multiplicador del modo.
function RP:MejorModo(banda)
    local mejor, mejorN, mejorValor
    for _, modo in ipairs(banda.modos) do
        local n = RP:ConteoBanda(banda, modo)
        local valor = n * (RP.REGLAS.multModo[modo] or 1)
        if n > 0 and (not mejorValor or valor > mejorValor) then
            mejor, mejorN, mejorValor = modo, n, valor
        end
    end
    return mejor, mejorN or 0, #banda.jefes
end

-- Resumen compacto para la red: "icc:12:25H,toc:5:25H" (3 bandas más altas con progreso)
function RP:ResumenProgreso()
    local bandas = {}
    for _, b in ipairs(RP.BANDAS) do bandas[#bandas + 1] = b end
    table.sort(bandas, function(a, b) return a.orden > b.orden end)
    local partes = {}
    for _, banda in ipairs(bandas) do
        local modo, n = RP:MejorModo(banda)
        if modo then
            partes[#partes + 1] = banda.clave .. ":" .. n .. ":" .. modo
            if #partes >= 3 then break end
        end
    end
    return table.concat(partes, ",")
end

-- Convierte el resumen compacto en texto legible: "ICC 12/12 25H  PdC 5/5 25H"
function RP:TextoProgreso(resumen, maximo)
    if not resumen or resumen == "" then return nil end
    local trozos = {}
    for clave, n, modo in resumen:gmatch("(%w+):(%d+):(%w+)") do
        local banda = RP.bandaPorClave[clave]
        if banda then
            trozos[#trozos + 1] = format("%s %s/%d %s", banda.corto, n, #banda.jefes, modo)
            if maximo and #trozos >= maximo then break end
        end
    end
    if #trozos == 0 then return nil end
    return table.concat(trozos, "  ")
end

---------------------------------------------------------------------
-- Instancia y modo actual
---------------------------------------------------------------------
-- Devuelve "10N"/"25N"/"10H"/"25H" y el nombre de la instancia, o nil si no estás en una banda.
function RP:ModoActual()
    local nombre, tipo, dif, _, maxJug, difDinamica, esDinamica = GetInstanceInfo()
    if tipo ~= "raid" then return nil end
    local tam
    if dif == 1 or dif == 3 then
        tam = 10
    elseif dif == 2 or dif == 4 then
        tam = 25
    else
        tam = (maxJug == 25) and 25 or 10
    end
    local heroico = (dif == 3 or dif == 4) or (esDinamica and difDinamica == 1)
    return tam .. (heroico and "H" or "N"), nombre
end

-- Ajusta el modo a los que admite la banda (p. ej. Ulduar no tiene heroico).
function RP:ModoParaBanda(banda, modo)
    if not modo then return nil end
    if banda.modosSet[modo] then return modo end
    return (RP.MODOS[modo].tam == 25) and "25N" or "10N"
end

-- Busca un nombre (sin distinguir mayúsculas) en la banda y en la hermandad.
function RP:BuscarNombre(texto)
    if not texto or texto == "" then return nil end
    local buscado = texto:lower()
    for i = 1, GetNumRaidMembers() do
        local nm = GetRaidRosterInfo(i)
        if nm and nm:lower() == buscado then return nm end
    end
    for nm in pairs(RP.hermandad) do
        if nm:lower() == buscado then return nm end
    end
    for nm in pairs(RP.db.cache) do
        if nm:lower() == buscado then return nm end
    end
    return nil
end

---------------------------------------------------------------------
-- Confirmaciones
---------------------------------------------------------------------
StaticPopupDialogs["RAIDERPOINTS_CONFIRMAR"] = {
    text = "%s",
    button1 = "Aceptar",
    button2 = "Cancelar",
    OnAccept = function(self, data)
        if type(data) == "function" then data() end
    end,
    timeout = 0,
    whileDead = 1,
    hideOnEscape = 1,
    showAlert = 1,
}

function RP:Confirmar(texto, fn)
    StaticPopup_Show("RAIDERPOINTS_CONFIRMAR", texto, nil, fn)
end

-- La interfaz (UI.lua) sustituye estas funciones.
function RP:RefrescarUI() end
function RP:Notificar() end
