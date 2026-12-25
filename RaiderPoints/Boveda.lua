-- RaiderPoints - Boveda.lua (5.0)
-- Protección de tus datos: nadie puede cambiar tus puntos, tu progreso ni tu historial a mano.
--
--  1. Copia privada: todo lo que cuenta (puntos, estadísticas, progreso, jefes ya puntuados,
--     historial) se copia en una tabla local de este archivo, que /script y otros addons no ven.
--     Cualquier cambio que no venga del propio addon se deshace al momento.
--  2. Llamadas vigiladas: las funciones que dan o quitan puntos solo funcionan si las llama el
--     propio addon (un jefe muerto de verdad, un wipe, el tiempo en banda). Desde /script, macros
--     con /run, WeakAuras u otros addons no hacen nada.
--  3. Historial encadenado: cada entrada lleva una firma que depende de la anterior, y tus puntos
--     son siempre «base + suma del historial». Si alguien edita el archivo guardado con el juego
--     cerrado, al entrar se detecta, se quitan las entradas falsas y los puntos se recalculan.
--  4. Sello: al salir se sella todo; si el sello no cuadra al entrar, el personaje queda marcado
--     «datos alterados» y así lo ven los demás en el ranking. La marca se va sola a los 30 días limpios.
--  5. Red: tus puntos viajan firmados; un mensaje falsificado se descarta.
--
-- Límite honesto: un addon de WoW no puede esconder del todo su clave (el código está en tu disco).
-- La bóveda no hace imposible hacer trampa, pero la hace difícil, visible y fácil de detectar.

RaiderPoints = RaiderPoints or {}
local RP = RaiderPoints

local format, byte, floor = string.format, string.byte, math.floor
local bxor = bit.bxor
local pairs, ipairs, type, tostring, select, unpack = pairs, ipairs, type, tostring, select, unpack

---------------------------------------------------------------------
-- Firma (FNV-1a de 32 bits, dos pasadas con claves distintas)
---------------------------------------------------------------------
local M32 = 4294967296
local function H(s, h)
    for i = 1, #s do
        if h >= 2147483648 then h = h - M32 end
        h = bxor(h, byte(s, i)) % M32
        h = ((h % 256) * 16777216 + h * 403) % M32   -- h * 16777619 sin perder precisión
    end
    return h
end

-- la clave se arma al cargar para no dejarla en un texto a la vista
local K1, K2
do
    local a, b = {}, {}
    local semilla = {82, 80, 53, 46, 66, 111, 118, 101, 100, 97, 87, 71}
    for i, v in ipairs(semilla) do
        a[i] = string.char((v * 7 + i * 13) % 94 + 33)
        b[i] = string.char((v * 11 + i * 5) % 94 + 33)
    end
    K1, K2 = table.concat(a), table.concat(b)
end

local function Firma(texto)
    return format("%08x%08x", H(K1 .. texto, 2166136261), H(texto .. K2, 16777619))
end

local function FirmaEntrada(previa, e)
    return Firma((previa or "0") .. "|" .. tostring(e.t) .. "|" .. tostring(e.p or 0) .. "|" .. tostring(e.tipo) .. "|" .. tostring(e.dp or 0))
end

---------------------------------------------------------------------
-- Estado privado
---------------------------------------------------------------------
local CH                -- tabla real de datos del personaje (la que se guarda)
local copia             -- copia privada de lo que cuenta
local dentro = 0        -- profundidad de llamadas vigiladas
local permitido = true  -- la llamada vigilada en curso viene del propio addon
local sucio = false     -- se está ejecutando un temporizador que pidió alguien de fuera
local abierta = false
local intentos, ultimoAviso = 0, 0
local estado = "ok"     -- ok | reparado | alterado

local claveDe          -- solo mientras se comprueba el archivo de otro personaje
local function Clave()
    if claveDe then return claveDe end
    return (UnitName("player") or "?") .. "-" .. (GetRealmName() or "?")
end

---------------------------------------------------------------------
-- ¿Quién llama? Mira la pila de llamadas
---------------------------------------------------------------------
-- Vale si el primer código que llama (saltando este archivo, funciones de C y, si se pide,
-- Core.lua) es un archivo de RaiderPoints, y si en la pila no hay código escrito a mano
-- (/script, /run, loadstring). Los scripts de los XML de Blizzard salen como [string "*:..."]: valen.
local function LlamadaPropia(saltarCore)
    local pila = debugstack(2, 24, 0)
    if not pila then return true end
    for linea in pila:gmatch("[^\n]+") do
        local s = linea:find('[string "', 1, true)
        if s and linea:sub(s + 9, s + 10) ~= "*:" then return false end
    end
    for linea in pila:gmatch("[^\n]+") do
        local carpeta, archivo = linea:match("([^\\/:%s%.]+)[\\/]([^\\/:]+%.lua):%d")
        if archivo then
            if archivo == "Boveda.lua" and carpeta == "RaiderPoints" then
                -- sigue
            elseif saltarCore and archivo == "Core.lua" and carpeta == "RaiderPoints" then
                -- sigue
            else
                -- cualquier archivo del addon, también los de sus subcarpetas (Mazmorras, UI)
                return linea:find("AddOns[\\/]RaiderPoints[\\/]") ~= nil
            end
        elseif linea:find('[string "*:', 1, true) then
            return false      -- un script de XML ajeno llamando directamente
        end
    end
    return true
end

---------------------------------------------------------------------
-- Copia privada
---------------------------------------------------------------------
local function CopiaTabla(t)
    if type(t) ~= "table" then return t end
    local c = {}
    for k, v in pairs(t) do c[k] = CopiaTabla(v) end
    return c
end

local function Iguales(a, b)
    if type(a) ~= "table" or type(b) ~= "table" then return a == b end
    for k, v in pairs(a) do if not Iguales(v, b[k]) then return false end end
    for k in pairs(b) do if a[k] == nil then return false end end
    return true
end

local ESCALARES = {"puntos", "base", "dp", "dbase", "ancla", "baseFirma", "alterado", "registroDesde"}
local TABLAS = {"stats", "progreso", "premiado", "wipesJefe", "mazmorras", "premiadoDP", "registro"}

local function Foto()
    CH = RP.char
    local c = {hist = {}}
    for _, k in ipairs(ESCALARES) do c[k] = CH[k] end
    for _, k in ipairs(TABLAS) do c[k] = CopiaTabla(CH[k]) end
    for i, e in ipairs(CH.historial) do c.hist[i] = {ref = e, t = e.t, p = e.p, dp = e.dp, tipo = e.tipo, h = e.h, texto = e.texto} end
    copia = c
end

local function Distinto()
    if not copia or not CH then return false end
    if RP.char ~= CH or RaiderPointsCharDB ~= CH then return true end
    for _, k in ipairs(ESCALARES) do if CH[k] ~= copia[k] then return true end end
    for _, k in ipairs(TABLAS) do if not Iguales(CH[k], copia[k]) then return true end end
    local h = CH.historial
    if type(h) ~= "table" or #h ~= #copia.hist then return true end
    for i, c in ipairs(copia.hist) do
        local e = h[i]
        if e ~= c.ref or e.t ~= c.t or e.p ~= c.p or e.dp ~= c.dp or e.tipo ~= c.tipo or e.h ~= c.h then return true end
    end
    return false
end

local function Revertir()
    if not copia then return end
    RP.char = CH
    RaiderPointsCharDB = CH
    RP.pendienteBloqueo = CH.pendiente
    for _, k in ipairs(ESCALARES) do CH[k] = copia[k] end
    for _, k in ipairs(TABLAS) do
        if type(CH[k]) ~= "table" then CH[k] = {} end
        wipe(CH[k])
        for kk, v in pairs(CopiaTabla(copia[k])) do CH[k][kk] = v end
    end
    if type(CH.historial) ~= "table" then CH.historial = {} end
    wipe(CH.historial)
    for i, c in ipairs(copia.hist) do
        local e = c.ref
        e.t, e.p, e.dp, e.tipo, e.h = c.t, c.p, c.dp, c.tipo, c.h
        if e.texto == nil then e.texto = c.texto end
        CH.historial[i] = e
    end
    intentos = intentos + 1
    if GetTime() - ultimoAviso > 5 then
        ultimoAviso = GetTime()
        RP:Print("|cffff5959Se deshizo un cambio no autorizado en tus datos.|r Solo el addon puede cambiar tus puntos.")
    end
    pcall(RP.RefrescarUI, RP)
end

---------------------------------------------------------------------
-- Envoltorios
---------------------------------------------------------------------
local function Empaquetar(...) return {n = select("#", ...), ...} end

local function Ejecutar(confiable, fn, ...)
    if dentro == 0 then
        if Distinto() then Revertir() end
        permitido = confiable
    end
    dentro = dentro + 1
    local r = Empaquetar(pcall(fn, ...))
    dentro = dentro - 1
    if dentro == 0 and Distinto() then
        if permitido and not sucio then Foto() else Revertir() end
    end
    if not r[1] then error(r[2], 0) end
    return unpack(r, 2, r.n)
end

local function Vigilar(nombre)
    local original = RP[nombre]
    if type(original) ~= "function" then return end
    RP[nombre] = function(...)
        local confiable = (dentro > 0) and permitido or (dentro == 0 and LlamadaPropia(false))
        if dentro == 0 and not confiable then
            if Distinto() then Revertir() end
            intentos = intentos + 1
            if GetTime() - ultimoAviso > 5 then
                ultimoAviso = GetTime()
                RP:Print("|cffff5959Bloqueado:|r tus puntos solo los puede cambiar el propio addon.")
            end
            return 0
        end
        return Ejecutar(confiable, original, ...)
    end
end

-- Temporizadores: un temporizador hereda la confianza de quien lo pidió.
local function VigilarTemporizador(nombre)
    local original = RP[nombre]
    RP[nombre] = function(self, seg, fn, ...)
        local confiable
        if dentro > 0 then confiable = permitido and not sucio else confiable = LlamadaPropia(true) end
        return original(self, seg, function()
            local antes = sucio
            if not confiable then sucio = true end
            local ok, err = pcall(Ejecutar, confiable, fn)
            sucio = antes
            if not ok then error(err, 0) end
        end, ...)
    end
end

---------------------------------------------------------------------
-- Historial firmado (sustituye a los de Core.lua)
---------------------------------------------------------------------
local function Refirmar(desde)
    local h = CH.historial
    local previa = desde > 1 and h[desde - 1].h or CH.ancla
    for i = desde, #h do
        h[i].h = FirmaEntrada(previa, h[i])
        previa = h[i].h
    end
end

local function FirmaBase()
    return Firma("base|" .. tostring(CH.base) .. "|" .. tostring(CH.dbase) .. "|" .. tostring(CH.ancla) .. "|" .. Clave())
end

function RP:AgregarHistorial(puntos, tipo, texto, dp)
    local h = CH.historial
    local e = {t = time(), p = puntos, tipo = tipo, texto = texto, dp = (dp and dp ~= 0) and dp or nil}
    if tipo == "mazmorra" and not e.dp then e.dp = 0 end
    e.h = FirmaEntrada(h[#h] and h[#h].h or CH.ancla, e)
    h[#h + 1] = e
    while #h > RP.MAX_HISTORIAL do
        local quitada = table.remove(h, 1)
        CH.base = (CH.base or 0) + (quitada.p or 0)
        CH.dbase = (CH.dbase or 0) + (quitada.dp or 0)
        CH.ancla = quitada.h
    end
    CH.baseFirma = FirmaBase()
    RP:RefrescarUI()
    return e
end

function RP:QuitarHistorial(entrada)
    local h = CH.historial
    for i = #h, 1, -1 do
        if h[i] == entrada then
            table.remove(h, i)
            CH.base = (CH.base or 0) + (entrada.p or 0)
            CH.dbase = (CH.dbase or 0) + (entrada.dp or 0)
            CH.baseFirma = FirmaBase()
            Refirmar(i)
            return
        end
    end
end

-- DP acumulados en una entrada que ya existe (la visita a una mazmorra)
function RP:AnotarDP(entrada, real)
    entrada.dp = (entrada.dp or 0) + real
    for i, e in ipairs(CH.historial) do
        if e == entrada then Refirmar(i) return end
    end
    -- la entrada ya salió del historial: sus DP pasan a la base
    CH.dbase = (CH.dbase or 0) + real
    CH.baseFirma = FirmaBase()
end

local sumarOriginal = RP.SumarPuntos
function RP:SumarPuntos(cantidad, tipo, texto, entrada)
    if not tipo and not entrada then tipo, texto = "ajuste", texto or "Ajuste" end
    local real = sumarOriginal(self, cantidad, tipo, texto, entrada)
    if entrada then
        for i, e in ipairs(CH.historial) do
            if e == entrada then Refirmar(i) break end
        end
    end
    return real
end

---------------------------------------------------------------------
-- Sello del archivo guardado
---------------------------------------------------------------------
local function Ordenado(t, prof)
    if type(t) ~= "table" then return tostring(t) end
    if prof > 6 then return "" end
    local claves = {}
    for k in pairs(t) do claves[#claves + 1] = tostring(k) end
    table.sort(claves)
    local partes = {}
    for _, k in ipairs(claves) do
        local v = t[k]
        if v == nil then v = t[tonumber(k)] end
        partes[#partes + 1] = k .. "=" .. Ordenado(v, prof + 1)
    end
    return "{" .. table.concat(partes, ",") .. "}"
end

local function Sello(ch)
    local h = ch.historial
    return Firma(table.concat({
        Clave(), tostring(ch.puntos), tostring(ch.base), tostring(ch.dp), tostring(ch.dbase), tostring(ch.ancla), tostring(#h),
        tostring(h[#h] and h[#h].h), tostring(ch.alterado),
        Ordenado(ch.stats, 1), Ordenado(ch.progreso, 1), Ordenado(ch.premiado, 1), Ordenado(ch.wipesJefe, 1),
        Ordenado(ch.mazmorras, 1), Ordenado(ch.premiadoDP, 1),
    }, "#"))
end

-- el registro de compañeros (Recuperar.lua) lleva su propio sello: así no invalida el de versiones anteriores
local function SelloRegistro(ch)
    local t = {Clave(), tostring(ch.registroDesde)}
    for _, e in ipairs(ch.registro or {}) do t[#t + 1] = tostring(e.c) .. tostring(e.t) .. tostring(e.h) end
    return Firma(table.concat(t, "#"))
end

local function SumaHistorial(ch, campo)
    campo = campo or "p"
    local s = 0
    for _, e in ipairs(ch.historial) do s = s + (tonumber(e[campo]) or 0) end
    return s
end

local function Registro()
    RP.db.boveda = RP.db.boveda or {}
    return RP.db.boveda
end

-- Al cargar: comprueba el sello, repara lo que se pueda y deja la bóveda lista.
-- Comprueba el archivo tal como llegó del disco, antes de que Core.lua limpie lo caducado.
local function Comprobar(ch)
    if type(ch) ~= "table" or not ch.sello then return nil end
    local antes = CH
    CH = ch
    local ok, r = pcall(function()
        local h, previa, rota = ch.historial or {}, ch.ancla or "0", nil
        for i, e in ipairs(h) do
            if type(e) ~= "table" or e.h ~= FirmaEntrada(previa, e) then rota = i break end
            previa = e.h
        end
        return {rota = rota, baseOk = ch.baseFirma == FirmaBase(), selloOk = ch.sello == Sello(ch),
            registroOk = ch.registro == nil and ch.selloRegistro == nil or ch.selloRegistro == SelloRegistro(ch)}
    end)
    CH = antes
    return ok and r or {baseOk = false, selloOk = false}
end

-- Archivo de otro personaje de este ordenador (Cuentas.lua): devuelve su ficha si su sello cuadra.
-- Sin sello es anterior a la 5.0: no se firma hasta entrar con él, porque cualquiera podría escribir uno inventado en
-- Cuentas.lua. Mientras tanto se comparte como «conocido, sin verificar» y con los límites de los conocidos.
function RP:FichaDeArchivo(nombre, reino, ch, hora, tuvoBoveda)
    if type(ch) ~= "table" or type(ch.stats) ~= "table" or type(ch.progreso) ~= "table" then return nil end
    claveDe = nombre .. "-" .. reino
    local r = Comprobar(ch)
    claveDe = nil
    if r and (r.rota or not r.baseOk or not r.selloOk) or not r and tuvoBoveda then return nil end
    local antes = RP.char
    RP.char = ch
    local ok, prog = pcall(RP.ResumenProgreso, RP)
    RP.char = antes
    return {nombre = nombre, reino = reino, p = tonumber(ch.puntos) or 0, dp = tonumber(ch.dp) or 0, k = tonumber(ch.stats.kills) or 0,
        prog = ok and prog or "", alt = ch.alterado and true or nil, t = hora, minutos = ch.stats.minutos}, r and r.registroOk, r ~= nil
end

-- PUENTE LITE: con las dos versiones activadas, la Lite descansa y aquí se comparten los puntos entre ambas
local function DeLaLite(previa)
    local L, mio = RaidPointsLiteCharDB, RaiderPointsCharDB
    if type(RaidPointsLite) ~= "table" or type(L) ~= "table" then return previa end
    local r = Comprobar(L)
    if not r or r.rota or not r.baseOk or not r.selloOk then return previa end
    if type(mio) ~= "table" then mio = {} end
    if (tonumber(L.guardado) or 0) <= (tonumber(mio.guardado) or 0) then return previa end
    local h, lh = type(mio.historial) == "table" and mio.historial or {}, L.historial or {}
    local vacio = #h == 0 and (mio.puntos or 0) == 0 and (mio.dp or 0) == 0 and ((mio.stats or {}).kills or 0) == 0
    local sigue = vacio and not mio.alterado
    -- solo se cogen si continúan lo de aquí: la última entrada firmada de este historial tiene que estar en el suyo
    local n = #h
    for i = 1, n > 0 and #lh or 0 do
        local e, u = lh[i], h[n]
        local antesE, antesU = i > 1 and lh[i - 1].h or L.ancla, n > 1 and h[n - 1].h or mio.ancla
        if e.h == u.h or e.t == u.t and e.tipo == u.tipo and antesE == antesU then sigue = true end
    end
    if sigue then
        local mas = (L.puntos or 0) - (mio.puntos or 0) + (L.dp or 0) - (mio.dp or 0)
        RaiderPointsCharDB = L
        if mas > 0 then RP:After(5, function() RP:Print(format("Recogidos %d puntos que hiciste con la versión Lite.", mas)) end) end
        return r
    end
    if n > 0 and #lh > 0 and lh[#lh].h ~= h[n].h then
        RP:After(5, function() RP:Print("La versión Lite tiene otro historial distinto de este personaje: se queda el de aquí.") end)
    end
    return previa
end
local function CopiaLite()
    if type(RaidPointsLite) == "table" then RaidPointsLiteCharDB, RaidPointsLiteDB = CH, RP.db end
end
-- FIN PUENTE

local function Abrir(previa)
    CH = RP.char
    local ch = CH
    if type(ch.historial) ~= "table" then ch.historial = {} end
    local reg = Registro()
    local vacio = (ch.puntos or 0) == 0 and #ch.historial == 0 and (ch.stats.kills or 0) == 0

    if not ch.sello then
        if not vacio and reg[Clave()] then
            -- ya tenía bóveda y alguien quitó el sello
            ch.alterado = ch.alterado or time()
            estado = "alterado"
        end
        ch.ancla = ch.ancla or "0"
        ch.base = (ch.puntos or 0) - SumaHistorial(ch)
        if ch.base < 0 then ch.base = 0 end
        ch.dbase = (ch.dp or 0) - SumaHistorial(ch, "dp")
        if ch.dbase < 0 then ch.dbase = 0 end
        CH = ch
        Refirmar(1)
        ch.baseFirma = FirmaBase()
        if not vacio and estado ~= "alterado" then
            RP:After(4, function() RP:Print("Bóveda creada: desde ahora tus puntos, progreso e historial están protegidos.") end)
        end
    else
        local r = previa or Comprobar(ch)
        local h, rota, baseOk, selloOk = ch.historial, r.rota, r.baseOk, r.selloOk
        if rota or not baseOk or not selloOk then
            local quitadas = 0
            if rota then
                for i = #h, rota, -1 do table.remove(h, i); quitadas = quitadas + 1 end
            end
            if not baseOk then ch.base = 0; ch.dbase = 0; ch.baseFirma = FirmaBase() end
            local correcto = (ch.base or 0) + SumaHistorial(ch)
            if correcto < 0 then correcto = 0 end
            local antes = ch.puntos
            ch.puntos = correcto
            ch.dp = math.max(0, (ch.dbase or 0) + SumaHistorial(ch, "dp"))
            ch.alterado = time()
            estado = "alterado"
            RP:After(4, function()
                RP:Print("|cffff5959Tus datos guardados fueron modificados fuera del juego.|r")
                RP:Print(format("Puntos recalculados desde el historial firmado: %d → %d RP%s.", antes or 0, correcto,
                    quitadas > 0 and format(" (%d entradas falsas quitadas)", quitadas) or ""))
                RP:Print("Tu ficha queda marcada como «datos alterados» durante 30 días.")
            end)
        end
    end
    -- Registro de compañeros: si alguien lo recortó para cobrar dos veces, se empieza uno nuevo desde hoy
    if previa and previa.registroOk == false or not previa and #(ch.registro or {}) > 0 then ch.registro, ch.registroDesde = {}, time() end
    if not ch.registroDesde then ch.registroDesde = ((ch.mazmorras and ch.mazmorras.jefes) or 0) > 0 and time() or 0 end
    -- ya no se pueden borrar los datos: la marca caduca a los 30 días sin más cambios
    if ch.alterado and estado ~= "alterado" and time() - ch.alterado > 30 * 86400 then ch.alterado = nil end
    if ch.alterado then estado = "alterado" end
    reg[Clave()] = true
    ch.sello, ch.selloRegistro = Sello(ch), SelloRegistro(ch)
    abierta = true
    Foto()
end

local function Cerrar()
    if not CH then return end
    if Distinto() then Revertir() end
    RaiderPointsCharDB = CH
    CH.guardado = time()
    CH.sello, CH.selloRegistro = Sello(CH), SelloRegistro(CH)
    CopiaLite()
end

---------------------------------------------------------------------
-- Enganches con el resto del addon
---------------------------------------------------------------------
local iniciarOriginal = RP.IniciarBD
function RP:IniciarBD(...)
    if abierta then return end           -- solo una vez por sesión
    local previa = DeLaLite(Comprobar(RaiderPointsCharDB))
    iniciarOriginal(self, ...)
    Abrir(previa)
end

local cerrarSesionOriginal = RP.CerrarSesion
function RP:CerrarSesion(...)
    cerrarSesionOriginal(self, ...)
end

-- funciones que cambian tus datos: solo el addon puede usarlas
for _, nombre in ipairs({
    "SumarPuntos", "AgregarHistorial", "QuitarHistorial", "RegistrarKill", "PuntuarKill",
    "AnotarTestigos", "AplicarRecuperados", "GuardarFicha", "RecibirKill", "MuerteJugador", "ProgramarWipe", "ActualizarBloqueos", "TickTiempo",
    "CerrarSesion",
    "SumarDP", "AnotarDP", "RegistrarJefeMazmorra", "MuerteMazmorra", "WipeMazmorra", "CompletarMazmorra",
}) do Vigilar(nombre) end
VigilarTemporizador("After")
VigilarTemporizador("Cada")

-- vigilancia continua y sello al salir
local vigia = CreateFrame("Frame")
local acumulado = 0
vigia:SetScript("OnUpdate", function(_, dt)
    acumulado = acumulado + dt
    if acumulado < 1 then return end
    acumulado = 0
    if abierta and dentro == 0 and Distinto() then Revertir() end
end)
vigia:RegisterEvent("PLAYER_LOGOUT")
vigia:SetScript("OnEvent", function()
    if not abierta then return end
    pcall(RP.CerrarSesion, RP)
    pcall(RP.GuardarFicha, RP)     -- la ficha de este personaje queda en la cuenta para los demás
    Cerrar()
end)

---------------------------------------------------------------------
-- Red: tu estado viaja firmado
---------------------------------------------------------------------
local function FirmaRed(nombre, puntos, kills, prog, alt, dp)
    return Firma("red|" .. tostring(nombre) .. "|" .. tostring(puntos) .. "|" .. tostring(kills) .. "|" .. tostring(prog or "")
        .. "|" .. tostring(alt) .. "|" .. tostring(dp or 0)):sub(1, 12)
end

-- Firma de los testimonios de Recuperar.lua. Solo la puede pedir el propio addon.
function RP:SelloTestigo(texto)
    if sucio or (dentro > 0 and not permitido) or not LlamadaPropia(false) then return nil end
    return Firma("testigo|" .. texto)
end

local mensajeOriginal = RP.MensajeEstado
function RP:MensajeEstado()
    if abierta and dentro == 0 and Distinto() then Revertir() end
    local base = mensajeOriginal(self)
    local alt = CH and CH.alterado and "1" or "0"
    local prog = RP:ResumenProgreso()
    local dp = CH.dp or 0
    return base .. "~" .. FirmaRed(UnitName("player"), CH.puntos, CH.stats.kills or 0, prog, alt, dp) .. "~" .. alt .. "~" .. dp
end

local recibirOriginal = RP.RecibirEstado
function RP:RecibirEstado(nombre, puntos, clase, kills, prog, firma, alt, dp)
    local c = RP.db.cache[nombre]
    if firma and firma ~= "" then
        local p, k, d = tonumber(puntos), tonumber(kills) or 0, tonumber(dp) or 0
        if not p or firma ~= FirmaRed(nombre, floor(p), k, prog or "", alt == "1" and "1" or "0", floor(d)) then
            -- mensaje falsificado: no se acepta
            if c then c.v = "falso" end
            return
        end
        recibirOriginal(self, nombre, puntos, clase, kills, prog)
        c = RP.db.cache[nombre]
        if c then c.v = (alt == "1") and "alterado" or "ok"; c.dp = d end
    else
        recibirOriginal(self, nombre, puntos, clase, kills, prog)
        c = RP.db.cache[nombre]
        if c then c.v, c.f = nil, nil end   -- versión antigua: sin sello
    end
end

---------------------------------------------------------------------
-- Consulta (interfaz y /rp boveda)
---------------------------------------------------------------------
-- estado: "ok", "alterado"; intentos bloqueados en esta sesión; fecha de la marca
function RP:EstadoBoveda()
    return estado, intentos, CH and CH.alterado, CH and #CH.historial or 0
end

-- Verificación de otro jugador: "ok", "alterado", "falso" o nil (sin sello: versión antigua)
function RP:VerificacionDe(nombre)
    if nombre == UnitName("player") then return estado == "alterado" and "alterado" or "ok" end
    local c = RP.db and RP.db.cache[nombre]
    return c and c.v
end

-- Comprueba ahora mismo la cadena del historial (sin tocar nada)
function RP:ComprobarBoveda()
    if not CH then return false end
    local previa = CH.ancla or "0"
    for i, e in ipairs(CH.historial) do
        if e.h ~= FirmaEntrada(previa, e) then return false, i end
        previa = e.h
    end
    local cuadra = (CH.base or 0) + SumaHistorial(CH) == CH.puntos
        and (CH.dbase or 0) + SumaHistorial(CH, "dp") == (CH.dp or 0)
    return cuadra and not Distinto(), nil
end

-- Explicación para el tooltip del sello
function RP:TextoBoveda()
    local e, n, alt, entradas = RP:EstadoBoveda()
    local t = format("Historial firmado: %d entradas. Cambios bloqueados en esta sesión: %d.\n\n", entradas, n)
    if e == "alterado" then
        t = t .. "|cffff5959Tus datos guardados se modificaron fuera del juego" ..
            (alt and (" (" .. date("%d/%m/%Y", alt) .. ")") or "") .. ".|r Los puntos se recalcularon con el historial firmado " ..
            "y los demás te ven marcado. La marca se quita sola a los 30 días.\n\n"
    else
        t = t .. "|cff4de673Todo en orden.|r\n\n"
    end
    return t .. "Solo el addon puede cambiar tus RP y DP: /script, macros, otros addons o editar el archivo guardado no sirven."
end
