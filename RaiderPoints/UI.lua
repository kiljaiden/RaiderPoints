-- RaiderPoints - UI.lua
-- Interfaz moderna (modo oscuro, diseño plano, acento cian) igual para todos los jugadores.

RaiderPoints = RaiderPoints or {}
local RP = RaiderPoints

local floor, min, max, abs = math.floor, math.min, math.max, math.abs
local format = string.format

local LOGO    = "Interface\\AddOns\\RaiderPoints\\Logo"
local BLANCO  = "Interface\\Buttons\\WHITE8X8"
local FUENTE  = "Fonts\\FRIZQT__.TTF"
local FUENTE2 = "Fonts\\ARIALN.TTF"

-- Paleta
local C = {
    fondo  = {0.055, 0.063, 0.082, 0.97},
    panel  = {0.090, 0.102, 0.130, 1},
    panel2 = {0.125, 0.140, 0.175, 1},
    hundido = {0.040, 0.045, 0.060, 1},
    borde  = {0.200, 0.220, 0.270, 1},
    acento = {0.20, 0.75, 1.00},
    texto  = {0.92, 0.94, 0.97},
    tenue  = {0.55, 0.58, 0.65},
    verde  = {0.30, 0.90, 0.45},
    rojo   = {1.00, 0.35, 0.35},
    naranja = {1.00, 0.60, 0.20},
    oro    = {1.00, 0.82, 0.20},
    plata  = {0.80, 0.82, 0.88},
    bronce = {0.85, 0.55, 0.30},
}

---------------------------------------------------------------------
-- Componentes base
---------------------------------------------------------------------
local function Plano(f, fondo, borde)
    f:SetBackdrop({bgFile = BLANCO, edgeFile = BLANCO, edgeSize = 1,
        insets = {left = 1, right = 1, top = 1, bottom = 1}})
    f:SetBackdropColor(unpack(fondo or C.panel))
    f:SetBackdropBorderColor(unpack(borde or C.borde))
end

local function Marco(padre, ancho, alto, fondo, borde)
    local f = CreateFrame("Frame", nil, padre)
    if ancho then f:SetSize(ancho, alto) end
    Plano(f, fondo, borde)
    return f
end

local function Texto(padre, tam, color, fuente, flags)
    local t = padre:CreateFontString(nil, "OVERLAY")
    t:SetFont(fuente or FUENTE, tam or 12, flags or "")
    t:SetShadowOffset(1, -1)
    t:SetShadowColor(0, 0, 0, 0.8)
    local c = color or C.texto
    t:SetTextColor(c[1], c[2], c[3])
    t:SetJustifyH("LEFT")
    return t
end

local function Textura(padre, capa, color)
    local t = padre:CreateTexture(nil, capa or "ARTWORK")
    t:SetTexture(BLANCO)
    if color then t:SetVertexColor(color[1], color[2], color[3], color[4] or 1) end
    return t
end

local function Oscurecer(c, f)
    return {c[1] * f, c[2] * f, c[3] * f, 1}
end

local function Boton(padre, texto, ancho, alto, fn, estilo)
    local b = CreateFrame("Button", nil, padre)
    b:SetSize(ancho, alto or 24)
    local base, hover = C.panel2, {0.17, 0.19, 0.24, 1}
    if estilo == "acento" then
        base, hover = {0.07, 0.30, 0.42, 1}, {0.10, 0.42, 0.58, 1}
    elseif estilo == "peligro" then
        base, hover = {0.32, 0.09, 0.11, 1}, {0.50, 0.13, 0.15, 1}
    end
    b.base, b.hover = base, hover
    Plano(b, base, C.borde)
    b.texto = Texto(b, 11, C.texto)
    b.texto:SetPoint("CENTER")
    b.texto:SetText(texto)
    b:SetScript("OnEnter", function(self)
        self:SetBackdropColor(unpack(self.hover))
        self:SetBackdropBorderColor(unpack(C.acento))
        if self.ayuda then
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(self.ayuda, 1, 1, 1, 1, true)
            GameTooltip:Show()
        end
    end)
    b:SetScript("OnLeave", function(self)
        self:SetBackdropColor(unpack(self.base))
        self:SetBackdropBorderColor(unpack(C.borde))
        GameTooltip:Hide()
    end)
    b:SetScript("OnMouseDown", function(self) self.texto:SetPoint("CENTER", 1, -1) end)
    b:SetScript("OnMouseUp", function(self) self.texto:SetPoint("CENTER", 0, 0) end)
    if fn then b:SetScript("OnClick", fn) end
    return b
end

-- Interruptor tipo "switch"
local function Interruptor(padre, titulo, descripcion, obtener, fijar)
    local f = CreateFrame("Button", nil, padre)
    f:SetSize(290, 42)
    local pista = Marco(f, 34, 16, C.panel2, C.borde)
    pista:SetPoint("TOPLEFT", 0, -4)
    local bola = Textura(pista, "OVERLAY", C.texto)
    bola:SetSize(12, 12)
    local t = Texto(f, 12, C.texto)
    t:SetPoint("TOPLEFT", 46, -4)
    t:SetText(titulo)
    local d = Texto(f, 10, C.tenue, FUENTE2)
    d:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -3)
    d:SetWidth(240)
    d:SetText(descripcion)
    function f:Actualizar()
        local activo = obtener()
        bola:ClearAllPoints()
        if activo then
            bola:SetPoint("RIGHT", pista, "RIGHT", -2, 0)
            pista:SetBackdropColor(unpack(Oscurecer(C.acento, 0.65)))
            pista:SetBackdropBorderColor(unpack(C.acento))
        else
            bola:SetPoint("LEFT", pista, "LEFT", 2, 0)
            pista:SetBackdropColor(unpack(C.panel2))
            pista:SetBackdropBorderColor(unpack(C.borde))
        end
    end
    f:SetScript("OnClick", function(self)
        fijar(not obtener())
        self:Actualizar()
    end)
    f:Actualizar()
    return f
end

-- Barra de progreso con animación suave y brillo
local function Barra(padre, ancho, alto)
    local fondo = Marco(padre, ancho, alto, C.hundido, C.borde)
    local barra = CreateFrame("StatusBar", nil, fondo)
    barra:SetPoint("TOPLEFT", 1, -1)
    barra:SetPoint("BOTTOMRIGHT", -1, 1)
    barra:SetStatusBarTexture(BLANCO)
    barra:SetMinMaxValues(0, 1)
    barra:SetValue(0)
    local tex = barra:GetStatusBarTexture()
    local brillo = Textura(barra, "OVERLAY")
    brillo:SetPoint("TOPLEFT", tex, "TOPLEFT")
    brillo:SetPoint("BOTTOMRIGHT", tex, "RIGHT")
    brillo:SetGradientAlpha("VERTICAL", 1, 1, 1, 0, 1, 1, 1, 0.30)
    fondo.objetivo, fondo.actual = 0, 0
    barra:SetScript("OnUpdate", function(self, dt)
        if fondo.actual ~= fondo.objetivo then
            local d = fondo.objetivo - fondo.actual
            if abs(d) < 0.002 then
                fondo.actual = fondo.objetivo
            else
                fondo.actual = fondo.actual + d * min(1, dt * 5)
            end
            self:SetValue(fondo.actual)
        end
    end)
    function fondo:Fijar(valor, color)
        self.objetivo = max(0, min(1, valor or 0))
        if color then barra:SetStatusBarColor(color[1], color[2], color[3]) end
    end
    fondo.barra = barra
    return fondo
end

-- Mini barra (pistas de progreso por modo)
local function MiniBarra(padre, ancho, alto)
    local pista = Textura(padre, "ARTWORK", {1, 1, 1, 0.07})
    pista:SetSize(ancho, alto)
    local relleno = Textura(padre, "OVERLAY")
    relleno:SetHeight(alto)
    relleno:SetPoint("LEFT", pista, "LEFT")
    local m = {pista = pista, relleno = relleno}
    function m:Fijar(valor, color)
        if valor <= 0 then
            relleno:Hide()
        else
            relleno:SetWidth(max(1, ancho * min(1, valor)))
            relleno:SetVertexColor(color[1], color[2], color[3], 1)
            relleno:Show()
        end
    end
    return m
end

-- Campo de texto con marcador
local function Campo(padre, ancho, marcador)
    local e = CreateFrame("EditBox", nil, padre)
    e:SetSize(ancho, 24)
    Plano(e, C.hundido, C.borde)
    e:SetFont(FUENTE2, 12, "")
    e:SetTextColor(unpack(C.texto))
    e:SetTextInsets(8, 8, 0, 0)
    e:SetAutoFocus(false)
    e:SetMaxLetters(24)
    e.marcador = Texto(e, 11, C.tenue, FUENTE2)
    e.marcador:SetPoint("LEFT", 8, 0)
    e.marcador:SetText(marcador or "")
    e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    e:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    e:SetScript("OnEditFocusGained", function(self) self:SetBackdropBorderColor(unpack(C.acento)) end)
    e:SetScript("OnEditFocusLost", function(self) self:SetBackdropBorderColor(unpack(C.borde)) end)
    return e
end

-- Control segmentado (opciones excluyentes)
local function Segmentado(padre, opciones, ancho, alCambiar)
    local f = Marco(padre, #opciones * ancho + 2, 26, C.hundido, C.borde)
    f.botones = {}
    for i, op in ipairs(opciones) do
        local b = CreateFrame("Button", nil, f)
        b:SetSize(ancho, 24)
        b:SetPoint("LEFT", 1 + (i - 1) * ancho, 0)
        b.fondo = Textura(b, "BACKGROUND", Oscurecer(C.acento, 0.45))
        b.fondo:SetAllPoints()
        b.texto = Texto(b, 11, C.tenue)
        b.texto:SetPoint("CENTER")
        b.texto:SetText(op.texto)
        b:SetScript("OnClick", function() f:Seleccionar(op.valor, true) end)
        b.valor = op.valor
        f.botones[i] = b
    end
    function f:Seleccionar(valor, notificar)
        self.valor = valor
        for _, b in ipairs(self.botones) do
            if b.valor == valor then
                b.fondo:Show()
                b.texto:SetTextColor(unpack(C.texto))
            else
                b.fondo:Hide()
                b.texto:SetTextColor(unpack(C.tenue))
            end
        end
        if notificar and alCambiar then alCambiar(valor) end
    end
    return f
end

-- Lista con filas reutilizadas, rueda del ratón y barra de desplazamiento fina
local function Lista(padre, ancho, numFilas, altoFila, crearFila, pintarFila)
    local lista = CreateFrame("Frame", nil, padre)
    lista:SetSize(ancho, numFilas * altoFila)
    lista.datos, lista.filas, lista.offset = {}, {}, 0

    local function rueda(_, delta) lista:Desplazar(-delta * 3) end
    lista:EnableMouseWheel(true)
    lista:SetScript("OnMouseWheel", rueda)

    for i = 1, numFilas do
        local fila = CreateFrame("Button", nil, lista)
        fila:SetSize(ancho - 10, altoFila - 2)
        fila:SetPoint("TOPLEFT", 0, -(i - 1) * altoFila)
        fila.fondo = Textura(fila, "BACKGROUND", {1, 1, 1, (i % 2 == 0) and 0.025 or 0})
        fila.fondo:SetAllPoints()
        local hl = Textura(fila, "HIGHLIGHT", {C.acento[1], C.acento[2], C.acento[3], 0.10})
        hl:SetAllPoints()
        fila:EnableMouseWheel(true)
        fila:SetScript("OnMouseWheel", rueda)
        crearFila(fila, i)
        lista.filas[i] = fila
    end

    local pista = Textura(lista, "ARTWORK", {1, 1, 1, 0.05})
    pista:SetWidth(4)
    pista:SetPoint("TOPRIGHT")
    pista:SetPoint("BOTTOMRIGHT")
    local pulgar = Textura(lista, "OVERLAY", {C.acento[1], C.acento[2], C.acento[3], 0.75})
    pulgar:SetWidth(4)

    function lista:Desplazar(n)
        local maxOff = max(0, #self.datos - numFilas)
        self.offset = max(0, min(maxOff, self.offset + n))
        self:Refrescar()
    end
    function lista:Fijar(datos)
        self.datos = datos or {}
        local maxOff = max(0, #self.datos - numFilas)
        if self.offset > maxOff then self.offset = maxOff end
        self:Refrescar()
    end
    function lista:Refrescar()
        local total = #self.datos
        for i = 1, numFilas do
            local fila = self.filas[i]
            local d = self.datos[i + self.offset]
            if d then
                fila.dato = d
                pintarFila(fila, d, i + self.offset)
                fila:Show()
            else
                fila.dato = nil
                fila:Hide()
            end
        end
        if total > numFilas then
            local alto = numFilas * altoFila
            local h = max(20, alto * numFilas / total)
            local pos = (alto - h) * self.offset / (total - numFilas)
            pulgar:SetHeight(h)
            pulgar:ClearAllPoints()
            pulgar:SetPoint("TOPRIGHT", 0, -pos)
            pulgar:Show()
            pista:Show()
        else
            pulgar:Hide()
            pista:Hide()
        end
    end
    return lista
end

local function Tarjeta(padre, ancho, alto, titulo)
    local f = Marco(padre, ancho, alto, C.panel, C.borde)
    if titulo then
        f.titulo = Texto(f, 12, C.texto)
        f.titulo:SetPoint("TOPLEFT", 12, -10)
        f.titulo:SetText(titulo)
    end
    return f
end

local function ColorModo(n, total)
    if n >= total then return C.verde end
    if n > 0 then return C.oro end
    return C.tenue
end

---------------------------------------------------------------------
-- Pestaña 1: Perfil
---------------------------------------------------------------------
local function CrearPerfil(p)
    -- Tarjeta principal
    local hero = Tarjeta(p, 648, 132)
    hero:SetPoint("TOPLEFT")
    local resplandor = Textura(hero, "BORDER")
    resplandor:SetPoint("TOPLEFT", 1, -1)
    resplandor:SetPoint("BOTTOMLEFT", 1, 1)
    resplandor:SetWidth(320)
    p.resplandor = resplandor

    local emblema = Marco(hero, 106, 106, {0, 0, 0, 0.35}, C.borde)
    emblema:SetPoint("TOPLEFT", 13, -13)
    local logo = emblema:CreateTexture(nil, "ARTWORK")
    logo:SetSize(96, 96)
    logo:SetPoint("CENTER")
    logo:SetTexture(LOGO)
    p.emblema = emblema

    p.nombre = Texto(hero, 13, C.tenue)
    p.nombre:SetPoint("TOPLEFT", 136, -14)
    p.puntos = Texto(hero, 34, C.texto)
    p.puntos:SetPoint("TOPLEFT", 134, -30)
    p.etiquetaRP = Texto(hero, 14, C.tenue)
    p.etiquetaRP:SetPoint("BOTTOMLEFT", p.puntos, "BOTTOMRIGHT", 6, 4)
    p.etiquetaRP:SetText("RP")
    p.rango = Texto(hero, 16, C.texto)
    p.rango:SetPoint("BOTTOMLEFT", p.etiquetaRP, "BOTTOMRIGHT", 14, 0)

    p.siguiente = Texto(hero, 10, C.tenue, FUENTE2)
    p.siguiente:SetPoint("TOPLEFT", 136, -72)
    p.porcentaje = Texto(hero, 10, C.texto, FUENTE2)
    p.porcentaje:SetPoint("TOPRIGHT", -14, -72)
    p.porcentaje:SetJustifyH("RIGHT")
    p.barra = Barra(hero, 498, 10)
    p.barra:SetPoint("TOPLEFT", 136, -86)

    -- Escalera de rangos (Bronce -> Gran Maestro)
    p.escalera = {}
    for i, r in ipairs(RP.RANGOS) do
        local pill = Marco(hero, 67, 18, C.panel2, C.borde)
        pill:SetPoint("TOPLEFT", 136 + (i - 1) * 71, -104)
        pill.texto = Texto(pill, 9, C.tenue)
        pill.texto:SetPoint("CENTER")
        pill.texto:SetText(r.nombre)
        pill:EnableMouse(true)
        pill:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine(r.nombre, r.color[1], r.color[2], r.color[3])
            local sig = RP.RANGOS[i + 1]
            GameTooltip:AddLine(sig and format("%d - %d RP", r.min, sig.min - 1) or format("%d+ RP", r.min), 1, 1, 1)
            GameTooltip:Show()
        end)
        pill:SetScript("OnLeave", function() GameTooltip:Hide() end)
        p.escalera[i] = pill
    end

    -- Tarjetas de estadísticas
    local stats = {
        {clave = "kills",   titulo = "Jefes eliminados", color = C.acento},
        {clave = "wipes",   titulo = "Wipes",            color = C.rojo},
        {clave = "muertes", titulo = "Muertes en jefes", color = C.naranja},
        {clave = "minutos", titulo = "Tiempo en banda",  color = C.verde},
    }
    p.stats = {}
    for i, s in ipairs(stats) do
        local t = Tarjeta(p, 154, 56)
        t:SetPoint("TOPLEFT", (i - 1) * 164.67, -142)
        local linea = Textura(t, "ARTWORK", s.color)
        linea:SetWidth(3)
        linea:SetPoint("TOPLEFT", 1, -1)
        linea:SetPoint("BOTTOMLEFT", 1, 1)
        t.valor = Texto(t, 20, C.texto)
        t.valor:SetPoint("TOPLEFT", 14, -9)
        t.etiqueta = Texto(t, 10, C.tenue, FUENTE2)
        t.etiqueta:SetPoint("TOPLEFT", t.valor, "BOTTOMLEFT", 0, -3)
        t.etiqueta:SetText(s.titulo)
        t.clave = s.clave
        p.stats[i] = t
    end

    -- Estado en vivo
    local estado = Marco(p, 648, 26, C.hundido, C.borde)
    estado:SetPoint("TOPLEFT", 0, -208)
    p.estado = Texto(estado, 11, C.texto, FUENTE2)
    p.estado:SetPoint("LEFT", 10, 0)
    p.estado:SetPoint("RIGHT", -10, 0)

    -- Progreso por banda
    local prog = Tarjeta(p, 648, 192, "Progreso de bandas")
    prog:SetPoint("TOPLEFT", 0, -242)
    local xModos = {250, 345, 440, 535}
    for c, modo in ipairs(RP.ORDEN_MODOS) do
        local h = Texto(prog, 10, C.tenue)
        h:SetPoint("TOPLEFT", xModos[c], -12)
        h:SetText(RP.MODOS[modo].nombre)
    end
    p.filasBanda = {}
    for i, banda in ipairs(RP.BANDAS) do
        local y = -32 - (i - 1) * 17
        local nombre = Texto(prog, 11, C.texto, FUENTE2)
        nombre:SetPoint("TOPLEFT", 12, y)
        nombre:SetText(banda.nombre)
        local celdas = {}
        for c in ipairs(RP.ORDEN_MODOS) do
            local cnt = Texto(prog, 10, C.tenue, FUENTE2)
            cnt:SetPoint("TOPLEFT", xModos[c], y)
            cnt:SetWidth(34)
            cnt:SetJustifyH("RIGHT")
            local mini = MiniBarra(prog, 50, 5)
            mini.pista:SetPoint("TOPLEFT", xModos[c] + 40, y - 4)
            celdas[c] = {texto = cnt, barra = mini}
        end
        p.filasBanda[i] = celdas
    end

    function p:Refrescar()
        local ch = RP.char
        local nombreJ = UnitName("player")
        local claseLoc, clase = UnitClass("player")
        self.nombre:SetText(RP:ColorClase(clase) .. nombreJ .. "|r  ·  " .. (claseLoc or ""))
        local pts = ch.puntos
        local idx, r, sig = RP:Rango(pts)
        self.puntos:SetText(pts)
        self.puntos:SetTextColor(r.color[1], r.color[2], r.color[3])
        self.rango:SetText(r.nombre)
        self.rango:SetTextColor(r.color[1], r.color[2], r.color[3])
        self.emblema:SetBackdropBorderColor(r.color[1], r.color[2], r.color[3], 1)
        self.resplandor:SetGradientAlpha("HORIZONTAL", r.color[1], r.color[2], r.color[3], 0.16,
            r.color[1], r.color[2], r.color[3], 0)
        if sig then
            local avance = (pts - r.min) / (sig.min - r.min)
            self.barra:Fijar(avance, r.color)
            self.siguiente:SetText(format("Siguiente rango: %s%s|r  ·  faltan %d RP", RP:ColorHex(sig.color), sig.nombre, sig.min - pts))
            self.porcentaje:SetText(format("%d / %d RP  (%d%%)", pts, sig.min, floor(avance * 100)))
        else
            self.barra:Fijar(1, r.color)
            self.siguiente:SetText("Rango máximo alcanzado")
            self.porcentaje:SetText(format("%d RP", pts))
        end
        for i, pill in ipairs(self.escalera) do
            local rc = RP.RANGOS[i].color
            if i < idx then
                pill:SetBackdropColor(rc[1] * 0.25, rc[2] * 0.25, rc[3] * 0.25, 1)
                pill:SetBackdropBorderColor(rc[1] * 0.6, rc[2] * 0.6, rc[3] * 0.6, 1)
                pill.texto:SetTextColor(rc[1], rc[2], rc[3])
            elseif i == idx then
                pill:SetBackdropColor(rc[1] * 0.55, rc[2] * 0.55, rc[3] * 0.55, 1)
                pill:SetBackdropBorderColor(rc[1], rc[2], rc[3], 1)
                pill.texto:SetTextColor(1, 1, 1)
            else
                pill:SetBackdropColor(unpack(C.panel2))
                pill:SetBackdropBorderColor(unpack(C.borde))
                pill.texto:SetTextColor(unpack(C.tenue))
            end
        end
        for _, t in ipairs(self.stats) do
            if t.clave == "minutos" then
                t.valor:SetText(RP:Duracion((ch.stats.minutos or 0) * 60))
            else
                t.valor:SetText(ch.stats[t.clave] or 0)
            end
        end
        for i, banda in ipairs(RP.BANDAS) do
            for c, modo in ipairs(RP.ORDEN_MODOS) do
                local celda = self.filasBanda[i][c]
                if banda.modosSet[modo] then
                    local n, total = RP:ConteoBanda(banda, modo)
                    local col = ColorModo(n, total)
                    celda.texto:SetText(format("%d/%d", n, total))
                    celda.texto:SetTextColor(col[1], col[2], col[3])
                    celda.barra:Fijar(n / total, col)
                    celda.barra.pista:Show()
                else
                    celda.texto:SetText("")
                    celda.barra:Fijar(0)
                    celda.barra.pista:Hide()
                end
            end
        end
        self.estado:SetText(RP:TextoEstado())
    end
end

---------------------------------------------------------------------
-- Pestaña 2: Progreso
---------------------------------------------------------------------
local function TooltipJefe(owner, jefe)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:AddLine(jefe.nombre, C.acento[1], C.acento[2], C.acento[3])
    GameTooltip:AddLine(jefe.banda.nombre, 0.6, 0.6, 0.6)
    local pr = RP.char.progreso[jefe.id] or {}
    local ahora = time()
    for _, modo in ipairs(jefe.banda.modos) do
        local d = pr[modo]
        local valor = floor(RP:PuntosJefe(jefe, modo) + 0.5)
        GameTooltip:AddLine(" ")
        if d then
            GameTooltip:AddDoubleLine(RP.MODOS[modo].nombre, format("%d kills  ·  %d RP", d.k, valor), 0.3, 0.9, 0.45, 1, 1, 1)
            GameTooltip:AddDoubleLine("  Primera vez", date("%d/%m/%Y", d.f), 0.6, 0.6, 0.6, 0.8, 0.8, 0.8)
            if d.m then GameTooltip:AddDoubleLine("  Mejor tiempo", RP:Duracion(d.m), 0.6, 0.6, 0.6, 0.8, 0.8, 0.8) end
        else
            GameTooltip:AddDoubleLine(RP.MODOS[modo].nombre, format("sin matar  ·  %d RP (+%d%% 1ª vez)", valor, RP.REGLAS.primeraVez * 100),
                0.55, 0.58, 0.65, 0.8, 0.8, 0.8)
        end
        local bloqueo = RP.char.premiado[jefe.id .. "|" .. modo]
        if bloqueo and bloqueo > ahora then
            GameTooltip:AddLine("  Ya puntuado en este ID hasta " .. date("%d/%m %H:%M", bloqueo), 1, 0.6, 0.2)
        end
    end
    local w = RP.char.wipesJefe[jefe.id]
    if w then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Wipes: " .. w, 1, 0.35, 0.35)
    end
    local detecciones = {
        todos = "Se detecta al matar a todos los objetivos.",
        cantidad = "Se detecta al matar a todos los campeones.",
        faccion = "Se detecta al destruir la nave enemiga.",
        rendicion = "El jefe se rinde: se detecta por su cambio de estado o su grito.",
        sanar = "Se detecta al sanar a Valithria al 100%.",
    }
    local det = detecciones[jefe.tipo or ""]
    if det then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(det, 0.4, 0.75, 1, true)
    end
    GameTooltip:Show()
end

local function CrearProgreso(p)
    p.seleccion = 8
    p.tarjetas = {}
    for i, banda in ipairs(RP.BANDAS) do
        local b = CreateFrame("Button", nil, p)
        b:SetSize(190, 44)
        b:SetPoint("TOPLEFT", 0, -(i - 1) * 48)
        Plano(b, C.panel, C.borde)
        b.marca = Textura(b, "ARTWORK", C.acento)
        b.marca:SetWidth(3)
        b.marca:SetPoint("TOPLEFT", 1, -1)
        b.marca:SetPoint("BOTTOMLEFT", 1, 1)
        b.nombre = Texto(b, 11, C.texto)
        b.nombre:SetPoint("TOPLEFT", 12, -8)
        b.nombre:SetWidth(170)
        b.nombre:SetText(banda.nombre)
        b.info = Texto(b, 10, C.tenue, FUENTE2)
        b.info:SetPoint("TOPLEFT", b.nombre, "BOTTOMLEFT", 0, -4)
        local hl = Textura(b, "HIGHLIGHT", {1, 1, 1, 0.04})
        hl:SetAllPoints()
        b:SetScript("OnClick", function() p.seleccion = i; p:Refrescar() end)
        p.tarjetas[i] = b
    end

    local derecha = CreateFrame("Frame", nil, p)
    derecha:SetPoint("TOPLEFT", 202, 0)
    derecha:SetPoint("BOTTOMRIGHT")

    local cab = Tarjeta(derecha, 446, 80)
    cab:SetPoint("TOPLEFT")
    p.idTexto = Texto(cab, 10, C.acento, FUENTE2)
    p.idTexto:SetPoint("BOTTOMLEFT", 14, 9)
    p.idTexto:SetWidth(420)
    cab:EnableMouse(true)
    cab:SetScript("OnEnter", function(self)
        local banda = RP.BANDAS[p.seleccion]
        local bloqueos = RP:BloqueosDeBanda(banda)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:AddLine("IDs de banda activos", C.acento[1], C.acento[2], C.acento[3])
        if #bloqueos == 0 then
            GameTooltip:AddLine("No tienes ID activo en esta banda.", 0.7, 0.7, 0.7)
        end
        for _, b in ipairs(bloqueos) do
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(RP:TextoBloqueo(b), 1, 1, 1)
            for _, jefe in ipairs(RP:JefesEnBloqueo(b)) do
                GameTooltip:AddLine("   " .. jefe.nombre, 0.3, 0.9, 0.45)
            end
        end
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("En 3.3.5 el ID no indica qué jefes cayeron: se muestran los que registró el addon.", 0.55, 0.58, 0.65, true)
        GameTooltip:Show()
    end)
    cab:SetScript("OnLeave", function() GameTooltip:Hide() end)
    p.titulo = Texto(cab, 17, C.texto)
    p.titulo:SetPoint("TOPLEFT", 14, -12)
    p.sub = Texto(cab, 10, C.tenue, FUENTE2)
    p.sub:SetPoint("TOPLEFT", p.titulo, "BOTTOMLEFT", 0, -5)
    p.completo = Texto(cab, 22, C.verde)
    p.completo:SetPoint("TOPRIGHT", -14, -10)
    p.completo:SetJustifyH("RIGHT")
    p.completoSub = Texto(cab, 9, C.tenue, FUENTE2)
    p.completoSub:SetPoint("TOPRIGHT", p.completo, "BOTTOMRIGHT", 0, -2)
    p.completoSub:SetJustifyH("RIGHT")

    local xModos = {214, 270, 326, 382}
    p.cabModos = {}
    for c, modo in ipairs(RP.ORDEN_MODOS) do
        local h = Texto(derecha, 10, C.tenue)
        h:SetPoint("TOPLEFT", xModos[c], -90)
        h:SetWidth(52)
        h:SetJustifyH("CENTER")
        h:SetText(modo)
        p.cabModos[c] = h
    end
    local hJefe = Texto(derecha, 10, C.tenue)
    hJefe:SetPoint("TOPLEFT", 10, -90)
    hJefe:SetText("Jefe")

    p.filas = {}
    for i = 1, 15 do
        local fila = CreateFrame("Button", nil, derecha)
        fila:SetSize(446, 21)
        fila:SetPoint("TOPLEFT", 0, -106 - (i - 1) * 21)
        local fondo = Textura(fila, "BACKGROUND", {1, 1, 1, (i % 2 == 0) and 0.025 or 0})
        fondo:SetAllPoints()
        local hl = Textura(fila, "HIGHLIGHT", {C.acento[1], C.acento[2], C.acento[3], 0.10})
        hl:SetAllPoints()
        fila.nombre = Texto(fila, 11, C.texto, FUENTE2)
        fila.nombre:SetPoint("LEFT", 10, 0)
        fila.nombre:SetWidth(196)
        fila.celdas = {}
        for c = 1, 4 do
            local pill = Marco(fila, 48, 16, C.hundido, C.borde)
            pill:SetPoint("LEFT", xModos[c] + 2, 0)
            pill.texto = Texto(pill, 10, C.tenue, FUENTE2)
            pill.texto:SetPoint("CENTER")
            pill.texto:SetJustifyH("CENTER")
            fila.celdas[c] = pill
        end
        fila:SetScript("OnEnter", function(self) if self.jefe then TooltipJefe(self, self.jefe) end end)
        fila:SetScript("OnLeave", function() GameTooltip:Hide() end)
        p.filas[i] = fila
    end

    function p:Refrescar()
        for i, b in ipairs(self.tarjetas) do
            local banda = RP.BANDAS[i]
            local modo, n, total = RP:MejorModo(banda)
            b.info:SetText(modo and format("%d/%d  ·  mejor %s", n, total, modo) or format("0/%d  ·  sin progreso", total))
            if i == self.seleccion then
                b:SetBackdropColor(unpack(C.panel2))
                b:SetBackdropBorderColor(unpack(C.acento))
                b.marca:Show()
            else
                b:SetBackdropColor(unpack(C.panel))
                b:SetBackdropBorderColor(unpack(C.borde))
                b.marca:Hide()
            end
        end

        local banda = RP.BANDAS[self.seleccion]
        self.titulo:SetText(banda.nombre)
        self.sub:SetText(format("%d jefes  ·  %d RP base por jefe  ·  modos: %s", #banda.jefes, banda.base, table.concat(banda.modos, ", ")))
        local modo, n, total = RP:MejorModo(banda)
        local pct = floor((n / total) * 100)
        self.completo:SetText(pct .. "%")
        local col = ColorModo(n, total)
        self.completo:SetTextColor(col[1], col[2], col[3])
        self.completoSub:SetText(modo and ("completado en " .. modo) or "sin progreso")

        local bloqueos = RP:BloqueosDeBanda(banda)
        if #bloqueos > 0 then
            local partes = {}
            for _, b in ipairs(bloqueos) do
                partes[#partes + 1] = format("%d%s: %d/%d · %s", b.tam, b.heroico and "H" or "",
                    #RP:JefesEnBloqueo(b), #banda.jefes, RP:TiempoRestante(b.caduca - time()))
            end
            self.idTexto:SetText("ID activo  ·  " .. table.concat(partes, "   |   "))
            self.idTexto:SetTextColor(C.acento[1], C.acento[2], C.acento[3])
        else
            self.idTexto:SetText("Sin ID activo en esta banda")
            self.idTexto:SetTextColor(C.tenue[1], C.tenue[2], C.tenue[3])
        end

        for c, m in ipairs(RP.ORDEN_MODOS) do
            local disponible = banda.modosSet[m]
            local cc = disponible and C.tenue or {0.3, 0.32, 0.36}
            self.cabModos[c]:SetTextColor(cc[1], cc[2], cc[3])
        end

        for i, fila in ipairs(self.filas) do
            local jefe = banda.jefes[i]
            if jefe then
                fila.jefe = jefe
                local sufijo = ""
                if (jefe.peso or 1) >= 2 then sufijo = "  |cffff9933final|r" elseif (jefe.peso or 1) < 1 then sufijo = "  |cff888888menor|r" end
                fila.nombre:SetText(jefe.nombre .. sufijo)
                local pr = RP.char.progreso[jefe.id]
                for c, m in ipairs(RP.ORDEN_MODOS) do
                    local pill = fila.celdas[c]
                    if not banda.modosSet[m] then
                        pill:SetBackdropColor(0, 0, 0, 0)
                        pill:SetBackdropBorderColor(0, 0, 0, 0)
                        pill.texto:SetText("·")
                        pill.texto:SetTextColor(0.3, 0.32, 0.36)
                    elseif pr and pr[m] then
                        pill:SetBackdropColor(0.10, 0.32, 0.16, 1)
                        -- Borde cian = ya derrotado en tu ID actual de ese modo
                        local b = RP:JefeEnIDActual(jefe, m) and C.acento or C.verde
                        pill:SetBackdropBorderColor(b[1], b[2], b[3], 1)
                        pill.texto:SetText("x" .. pr[m].k)
                        pill.texto:SetTextColor(1, 1, 1)
                    else
                        pill:SetBackdropColor(unpack(C.hundido))
                        pill:SetBackdropBorderColor(unpack(C.borde))
                        pill.texto:SetText("—")
                        pill.texto:SetTextColor(unpack(C.tenue))
                    end
                end
                fila:Show()
            else
                fila.jefe = nil
                fila:Hide()
            end
        end
    end
end

---------------------------------------------------------------------
-- Pestaña 3: Ranking
---------------------------------------------------------------------
local function CrearRanking(p)
    p.filtro = "banda"
    p.soloConectados = false

    p.segmento = Segmentado(p, {
        {texto = "Banda", valor = "banda"},
        {texto = "Hermandad", valor = "hermandad"},
        {texto = "Todos", valor = "todos"},
    }, 82, function(v) p.filtro = v; p.lista.offset = 0; p:Refrescar() end)
    p.segmento:SetPoint("TOPLEFT")

    local conectados = CreateFrame("Button", nil, p)
    conectados:SetSize(110, 26)
    conectados:SetPoint("TOPLEFT", 262, 0)
    local caja = Marco(conectados, 14, 14, C.hundido, C.borde)
    caja:SetPoint("LEFT")
    local marca = Textura(caja, "OVERLAY", C.acento)
    marca:SetPoint("TOPLEFT", 3, -3)
    marca:SetPoint("BOTTOMRIGHT", -3, 3)
    marca:Hide()
    local tc = Texto(conectados, 11, C.texto)
    tc:SetPoint("LEFT", 20, 0)
    tc:SetText("Conectados")
    conectados:SetScript("OnClick", function()
        p.soloConectados = not p.soloConectados
        if p.soloConectados then marca:Show() else marca:Hide() end
        p:Refrescar()
    end)

    p.busqueda = Campo(p, 128, "Buscar jugador...")
    p.busqueda:SetPoint("TOPLEFT", 372, -1)
    p.busqueda:SetScript("OnTextChanged", function(self)
        if self:GetText() == "" then self.marcador:Show() else self.marcador:Hide() end
        p.lista.offset = 0
        p:Refrescar()
    end)

    local sync = Boton(p, "Sincronizar", 80, 26, function()
        RP:SincronizarTodo()
    end, "acento")
    sync:SetPoint("TOPLEFT", 506, 0)
    sync.ayuda = "Pide los datos actualizados a tu grupo o banda y a tu hermandad conectada."

    local exportar = Boton(p, "Exportar", 58, 26, function()
        local titulos = {banda = "Banda", hermandad = "Hermandad", todos = "Todos"}
        RP:MostrarExportar(RP:TextoExportar(p.datos or {}, titulos[p.filtro]))
    end)
    exportar:SetPoint("TOPLEFT", 590, 0)
    exportar.ayuda = "Copia el ranking como texto (por ejemplo para Discord)."

    -- Encabezados
    local cols = {{"#", 8}, {"Jugador", 52}, {"RP", 262}, {"Rango", 336}, {"Progreso", 450}}
    for _, c in ipairs(cols) do
        local h = Texto(p, 10, C.tenue)
        h:SetPoint("TOPLEFT", c[2], -38)
        h:SetText(c[1])
    end
    local sep = Textura(p, "ARTWORK", C.borde)
    sep:SetHeight(1)
    sep:SetPoint("TOPLEFT", 0, -52)
    sep:SetPoint("TOPRIGHT", 0, -52)

    p.lista = Lista(p, 648, 14, 26, function(fila)
        fila.pos = Texto(fila, 13, C.tenue)
        fila.pos:SetPoint("LEFT", 6, 0)
        fila.pos:SetWidth(32)
        fila.punto = Textura(fila, "ARTWORK")
        fila.punto:SetSize(6, 6)
        fila.punto:SetPoint("LEFT", 42, 0)
        fila.nombre = Texto(fila, 12, C.texto)
        fila.nombre:SetPoint("LEFT", 54, 0)
        fila.nombre:SetWidth(200)
        fila.rp = Texto(fila, 13, C.texto)
        fila.rp:SetPoint("LEFT", 262, 0)
        fila.pill = Marco(fila, 96, 18, C.panel2, C.borde)
        fila.pill:SetPoint("LEFT", 334, 0)
        fila.pill.texto = Texto(fila.pill, 10, C.texto)
        fila.pill.texto:SetPoint("CENTER")
        fila.prog = Texto(fila, 10, C.tenue, FUENTE2)
        fila.prog:SetPoint("LEFT", 450, 0)
        fila.prog:SetWidth(186)
    end, function(fila, d)
        local medallas = {C.oro, C.plata, C.bronce}
        local mc = d.p and medallas[d.pos]
        fila.pos:SetText(d.p and ("#" .. d.pos) or "-")
        if mc then fila.pos:SetTextColor(mc[1], mc[2], mc[3]) else fila.pos:SetTextColor(unpack(C.tenue)) end
        if d.online then fila.punto:SetVertexColor(C.verde[1], C.verde[2], C.verde[3], 1) else fila.punto:SetVertexColor(0.35, 0.37, 0.42, 1) end
        fila.nombre:SetText(RP:ColorClase(d.clase) .. d.nombre .. "|r")
        if d.nombre == UnitName("player") then
            fila.fondo:SetVertexColor(C.acento[1], C.acento[2], C.acento[3], 0.12)
        else
            fila.fondo:SetVertexColor(1, 1, 1, 0)
        end
        if d.p then
            local _, r = RP:Rango(d.p)
            fila.rp:SetText(d.p)
            fila.rp:SetTextColor(r.color[1], r.color[2], r.color[3])
            fila.pill:SetBackdropColor(r.color[1] * 0.3, r.color[2] * 0.3, r.color[3] * 0.3, 1)
            fila.pill:SetBackdropBorderColor(r.color[1], r.color[2], r.color[3], 1)
            fila.pill.texto:SetText(r.nombre)
            fila.pill:Show()
            fila.prog:SetText(RP:TextoProgreso(d.prog, 2) or "sin progreso")
        else
            fila.rp:SetText("?")
            fila.rp:SetTextColor(unpack(C.tenue))
            fila.pill:Hide()
            fila.prog:SetText("sin RaiderPoints o sin sincronizar")
        end
    end)
    p.lista:SetPoint("TOPLEFT", 0, -56)

    p.pie = Texto(p, 11, C.tenue, FUENTE2)
    p.pie:SetPoint("BOTTOMLEFT", 2, 0)

    function p:Refrescar()
        if not self.segmento.valor then self.segmento:Seleccionar(self.filtro) end
        local datos = RP:DatosRanking(self.filtro, self.soloConectados, self.busqueda:GetText())
        self.datos = datos
        self.lista:Fijar(datos)
        local yo, conDatos, miPos = UnitName("player"), 0, nil
        for _, d in ipairs(datos) do
            if d.p then conDatos = conDatos + 1 end
            if d.nombre == yo then miPos = d.pos end
        end
        local textoPos = miPos and format("Tu posición: |cff33bfff#%d|r", miPos) or "No apareces en este filtro"
        self.pie:SetText(format("%s   ·   %d jugadores con datos", textoPos, conDatos))
    end
end

---------------------------------------------------------------------
-- Pestaña 4: Historial
---------------------------------------------------------------------
local function CrearHistorial(p)
    local titulo = Texto(p, 14, C.texto)
    titulo:SetPoint("TOPLEFT", 2, -2)
    titulo:SetText("Historial de puntos")
    p.resumen = Texto(p, 11, C.tenue, FUENTE2)
    p.resumen:SetPoint("TOPRIGHT", -2, -4)
    p.resumen:SetJustifyH("RIGHT")

    local iconos = {kill = "Jefe", wipe = "Wipe", muerte = "Muerte", tiempo = "Tiempo"}
    p.lista = Lista(p, 648, 16, 25, function(fila)
        fila.franja = Textura(fila, "ARTWORK")
        fila.franja:SetWidth(3)
        fila.franja:SetPoint("TOPLEFT")
        fila.franja:SetPoint("BOTTOMLEFT")
        fila.fecha = Texto(fila, 10, C.tenue, FUENTE2)
        fila.fecha:SetPoint("LEFT", 12, 0)
        fila.badge = Marco(fila, 52, 17, C.panel2, C.borde)
        fila.badge:SetPoint("LEFT", 96, 0)
        fila.badge.texto = Texto(fila.badge, 11, C.texto)
        fila.badge.texto:SetPoint("CENTER")
        fila.tipo = Texto(fila, 10, C.tenue)
        fila.tipo:SetPoint("LEFT", 158, 0)
        fila.tipo:SetWidth(52)
        fila.texto = Texto(fila, 11, C.texto, FUENTE2)
        fila.texto:SetPoint("LEFT", 214, 0)
        fila.texto:SetWidth(420)
        fila:SetScript("OnEnter", function(self)
            if not self.dato then return end
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine(self.dato.texto or "", 1, 1, 1, true)
            GameTooltip:AddLine(date("%d/%m/%Y %H:%M", self.dato.t), 0.6, 0.6, 0.6)
            GameTooltip:Show()
        end)
        fila:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end, function(fila, d)
        local p_ = d.p or 0
        local col = (p_ > 0) and C.verde or ((p_ < 0) and C.rojo or C.tenue)
        fila.franja:SetVertexColor(col[1], col[2], col[3], 1)
        fila.fecha:SetText(date("%d/%m  %H:%M", d.t))
        fila.badge.texto:SetText(format("%+d", p_))
        fila.badge.texto:SetTextColor(col[1], col[2], col[3])
        fila.badge:SetBackdropColor(col[1] * 0.18, col[2] * 0.18, col[3] * 0.18, 1)
        fila.badge:SetBackdropBorderColor(col[1] * 0.6, col[2] * 0.6, col[3] * 0.6, 1)
        fila.tipo:SetText(iconos[d.tipo] or "")
        fila.texto:SetText(d.texto or "")
    end)
    p.lista:SetPoint("TOPLEFT", 0, -28)

    function p:Refrescar()
        local h = RP.char.historial
        local datos = {}
        local semana, limite = 0, time() - 7 * 86400
        for i = #h, 1, -1 do
            datos[#datos + 1] = h[i]
            if h[i].t >= limite then semana = semana + (h[i].p or 0) end
        end
        self.lista:Fijar(datos)
        local col = semana >= 0 and "|cff4de673" or "|cffff5959"
        self.resumen:SetText(format("Últimos 7 días: %s%+d RP|r   ·   %d entradas", col, semana, #h))
    end
end

---------------------------------------------------------------------
-- Pestaña 5: Opciones
---------------------------------------------------------------------
local function CrearOpciones(p)
    local pref = Tarjeta(p, 318, 262, "Preferencias")
    pref:SetPoint("TOPLEFT")
    local cfg = function() return RP.db.config end
    local opciones = {
        {"Puntos en el tooltip", "RP, rango y progreso al pasar el ratón.", "tooltip"},
        {"Botón del minimapa", "Clic: abrir · Clic derecho: opciones.", "minimapa", function(v)
            if RP.botonMinimapa then if v then RP.botonMinimapa:Show() else RP.botonMinimapa:Hide() end end
        end},
        {"Notificaciones en pantalla", "Aviso al ganar o perder puntos y subir de rango.", "notificaciones"},
        {"Mensajes en el chat", "Escribe en el chat cada kill, wipe o muerte.", "avisarChat"},
        {"Sincronizar con la hermandad", "Comparte tus puntos con la hermandad conectada.", "syncHermandad", function(v)
            if v then RP:SincronizarHermandad() end
        end},
        {"Sincronización global", "Canal oculto con todos los que usan el addon.", "syncGlobal", function(v)
            if v then RP:UnirseCanal() else RP:SalirCanal() end
        end},
        {"Modo depuración", "Mensajes técnicos del detector de jefes.", "debug"},
    }
    p.interruptores = {}
    for i, op in ipairs(opciones) do
        local sw = Interruptor(pref, op[1], op[2],
            function() return cfg()[op[3]] and true or false end,
            function(v) cfg()[op[3]] = v; if op[4] then op[4](v) end end)
        sw:SetHeight(31)
        sw:SetPoint("TOPLEFT", 14, -32 - (i - 1) * 32)
        p.interruptores[i] = sw
    end

    local reglas = Tarjeta(p, 320, 262, "Reglas de puntuación")
    reglas:SetPoint("TOPRIGHT")
    local R = RP.REGLAS
    local texto = Texto(reglas, 11, C.texto, FUENTE2)
    texto:SetPoint("TOPLEFT", 14, -34)
    texto:SetWidth(292)
    texto:SetSpacing(4)
    texto:SetText(format(
        "|cff33bfffJefes:|r valor base de la banda × peso del jefe × modo.\n" ..
        "   10N x%s  ·  25N x%s  ·  10H x%s  ·  25H x%s\n" ..
        "|cff33bfffPrimera vez:|r +%d%%   |cff33bfffSartharion:|r +%d%% por dragón vivo\n" ..
        "|cff33bfffUna vez por ID:|r cada jefe puntúa una vez por modo en cada ID de banda.\n" ..
        "|cff33bfffTiempo en banda:|r +%d RP cada %d minutos (sin AFK).\n" ..
        "|cffff5959Muerte en un jefe:|r -%d RP   |cffff5959Wipe:|r -%d RP\n\n" ..
        "|cff8c95a6Las reglas son iguales para todos para que las puntuaciones sean comparables.|r",
        R.multModo["10N"], R.multModo["25N"], R.multModo["10H"], R.multModo["25H"],
        R.primeraVez * 100, R.porDragon * 100, R.tiempoPuntos, R.tiempoMinutos, R.muerte, R.wipe))

    local datos = Tarjeta(p, 648, 162, "Tus datos")
    datos:SetPoint("TOPLEFT", 0, -270)
    p.infoDatos = Texto(datos, 11, C.texto, FUENTE2)
    p.infoDatos:SetPoint("TOPLEFT", 14, -34)
    p.infoDatos:SetWidth(400)
    p.infoDatos:SetSpacing(4)
    local nota = Texto(datos, 10, C.tenue, FUENTE2)
    nota:SetPoint("BOTTOMLEFT", 14, 12)
    nota:SetWidth(400)
    nota:SetText("Tus datos se guardan solo en tu personaje y se comparten automáticamente con tu hermandad y el canal global, al unirte a un grupo o banda, o cuando alguien consulta tu tooltip.")

    local sync = Boton(datos, "Sincronizar ahora", 150, 26, function()
        RP:SincronizarTodo()
    end, "acento")
    sync:SetPoint("TOPRIGHT", -14, -34)
    local borrar = Boton(datos, "Borrar mis datos", 150, 26, function()
        RP:Confirmar("¿Borrar TODOS tus datos de RaiderPoints (puntos, progreso e historial) de este personaje?\nNo se puede deshacer.",
            function() RP:BorrarDatos() end)
    end, "peligro")
    borrar:SetPoint("TOPRIGHT", -14, -68)
    local limpiar = Boton(datos, "Vaciar caché de otros", 150, 26, function()
        RP:Confirmar("¿Vaciar los datos guardados de otros jugadores? Se volverán a sincronizar.", function()
            wipe(RP.db.cache)
            RP:RefrescarUI()
        end)
    end)
    limpiar:SetPoint("TOPRIGHT", -14, -102)

    function p:Refrescar()
        for _, sw in ipairs(self.interruptores) do sw:Actualizar() end
        local ch = RP.char
        local jefes, completados = 0, 0
        for _, banda in ipairs(RP.BANDAS) do
            for _, jefe in ipairs(banda.jefes) do
                jefes = jefes + 1
                if ch.progreso[jefe.id] then completados = completados + 1 end
            end
        end
        local otros = 0
        for _ in pairs(RP.db.cache) do otros = otros + 1 end
        self.infoDatos:SetText(format(
            "Puntuación: |cffffffff%d RP|r\nJefes distintos derrotados: |cffffffff%d / %d|r\n" ..
            "Entradas de historial: |cffffffff%d|r\nJugadores conocidos: |cffffffff%d|r",
            ch.puntos, completados, jefes, #ch.historial, otros))
    end
end

---------------------------------------------------------------------
-- Ventana principal
---------------------------------------------------------------------
local NOMBRES_PESTANAS = {"Perfil", "Progreso", "Ranking", "Historial", "Opciones"}

function RP:CrearInterfaz()
    if RP.marco then return end
    local f = CreateFrame("Frame", "RaiderPointsFrame", UIParent)
    RP.marco = f
    f:SetSize(680, 560)
    f:SetFrameStrata("HIGH")
    f:SetToplevel(true)
    Plano(f, C.fondo, {0, 0, 0, 1})
    f:EnableMouse(true)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    local pos = RP.db.ui.pos
    if pos then
        f:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
    else
        f:SetPoint("CENTER")
    end
    f:Hide()
    tinsert(UISpecialFrames, "RaiderPointsFrame")

    -- Brillo superior
    local brillo = Textura(f, "BORDER")
    brillo:SetPoint("TOPLEFT", 1, -1)
    brillo:SetPoint("TOPRIGHT", -1, -1)
    brillo:SetHeight(160)
    brillo:SetGradientAlpha("VERTICAL", C.acento[1], C.acento[2], C.acento[3], 0,
        C.acento[1], C.acento[2], C.acento[3], 0.10)
    local lineaSup = Textura(f, "ARTWORK", C.acento)
    lineaSup:SetHeight(2)
    lineaSup:SetPoint("TOPLEFT", 1, -1)
    lineaSup:SetPoint("TOPRIGHT", -1, -1)

    -- Cabecera (arrastrable)
    local cab = CreateFrame("Frame", nil, f)
    cab:SetPoint("TOPLEFT")
    cab:SetPoint("TOPRIGHT")
    cab:SetHeight(64)
    cab:EnableMouse(true)
    cab:RegisterForDrag("LeftButton")
    cab:SetScript("OnDragStart", function() f:StartMoving() end)
    cab:SetScript("OnDragStop", function()
        f:StopMovingOrSizing()
        local p, _, rp, x, y = f:GetPoint()
        RP.db.ui.pos = {p, rp, x, y}
    end)
    local logo = cab:CreateTexture(nil, "ARTWORK")
    logo:SetSize(44, 44)
    logo:SetPoint("LEFT", 16, 0)
    logo:SetTexture(LOGO)
    local titulo = Texto(cab, 20, C.texto)
    titulo:SetPoint("TOPLEFT", logo, "TOPRIGHT", 12, -3)
    titulo:SetText("Raider|cff33bfffPoints|r")
    local sub = Texto(cab, 11, C.tenue, FUENTE2)
    sub:SetPoint("TOPLEFT", titulo, "BOTTOMLEFT", 0, -4)
    sub:SetText("Puntuación de bandas  ·  WotLK 3.3.5  ·  v" .. RP.VERSION)

    -- Dedicatoria (pie de la ventana)
    local dedicatoria = Texto(f, 10, C.tenue, FUENTE2)
    dedicatoria:SetPoint("BOTTOM", f, "BOTTOM", 0, 4)
    dedicatoria:SetText("Hecho por |cffffd100Don Arequipa - Líder de Comunidad Wargames|r")

    f.cabRango = Texto(cab, 10, C.tenue)
    f.cabRango:SetPoint("TOPRIGHT", -58, -18)
    f.cabRango:SetJustifyH("RIGHT")
    f.cabPuntos = Texto(cab, 18, C.texto)
    f.cabPuntos:SetPoint("TOPRIGHT", f.cabRango, "BOTTOMRIGHT", 0, -2)
    f.cabPuntos:SetJustifyH("RIGHT")

    local cerrar = CreateFrame("Button", nil, cab)
    cerrar:SetSize(28, 28)
    cerrar:SetPoint("RIGHT", -14, 0)
    Plano(cerrar, C.panel2, C.borde)
    local x = Texto(cerrar, 14, C.tenue)
    x:SetPoint("CENTER", 1, 0)
    x:SetText("X")
    cerrar:SetScript("OnEnter", function(self)
        x:SetTextColor(unpack(C.rojo))
        self:SetBackdropBorderColor(unpack(C.rojo))
    end)
    cerrar:SetScript("OnLeave", function(self)
        x:SetTextColor(unpack(C.tenue))
        self:SetBackdropBorderColor(unpack(C.borde))
    end)
    cerrar:SetScript("OnClick", function() f:Hide() end)

    local sep = Textura(f, "ARTWORK", C.borde)
    sep:SetHeight(1)
    sep:SetPoint("TOPLEFT", 1, -64)
    sep:SetPoint("TOPRIGHT", -1, -64)

    -- Pestañas
    f.tabs, f.paneles = {}, {}
    local xTab = 16
    for i, nombre in ipairs(NOMBRES_PESTANAS) do
        local b = CreateFrame("Button", nil, f)
        b.texto = Texto(b, 12, C.tenue)
        b.texto:SetPoint("CENTER", 0, 1)
        b.texto:SetText(nombre)
        local ancho = floor(b.texto:GetStringWidth() + 30)
        b:SetSize(ancho, 33)
        b:SetPoint("TOPLEFT", xTab, -65)
        xTab = xTab + ancho + 2
        b.linea = Textura(b, "OVERLAY", C.acento)
        b.linea:SetHeight(2)
        b.linea:SetPoint("BOTTOMLEFT", 8, 0)
        b.linea:SetPoint("BOTTOMRIGHT", -8, 0)
        b.linea:Hide()
        b:SetScript("OnEnter", function(self) if RP.pestana ~= i then self.texto:SetTextColor(unpack(C.texto)) end end)
        b:SetScript("OnLeave", function(self) if RP.pestana ~= i then self.texto:SetTextColor(unpack(C.tenue)) end end)
        b:SetScript("OnClick", function() RP:MostrarPestana(i) end)
        f.tabs[i] = b

        local panel = CreateFrame("Frame", nil, f)
        panel:SetPoint("TOPLEFT", 16, -110)
        panel:SetPoint("BOTTOMRIGHT", -16, 16)
        panel:Hide()
        f.paneles[i] = panel
    end
    local sep2 = Textura(f, "ARTWORK", C.borde)
    sep2:SetHeight(1)
    sep2:SetPoint("TOPLEFT", 1, -98)
    sep2:SetPoint("TOPRIGHT", -1, -98)

    CrearPerfil(f.paneles[1])
    CrearProgreso(f.paneles[2])
    CrearRanking(f.paneles[3])
    CrearHistorial(f.paneles[4])
    CrearOpciones(f.paneles[5])

    f:SetScript("OnShow", function(self)
        UIFrameFadeIn(self, 0.15, 0, 1)
        RP:PintarPestana()
    end)
    local acumulado = 0
    f:SetScript("OnUpdate", function(_, dt)
        acumulado = acumulado + dt
        if acumulado >= 1 then
            acumulado = 0
            if RP.pestana == 1 then f.paneles[1].estado:SetText(RP:TextoEstado()) end
        end
    end)

    RP.pestana = 1
end

function RP:MostrarPestana(i)
    local f = RP.marco
    if not f then return end
    RP.pestana = i
    for j, panel in ipairs(f.paneles) do
        if j == i then panel:Show() else panel:Hide() end
    end
    for j, b in ipairs(f.tabs) do
        if j == i then
            b.texto:SetTextColor(unpack(C.acento))
            b.linea:Show()
        else
            b.texto:SetTextColor(unpack(C.tenue))
            b.linea:Hide()
        end
    end
    RP:PintarPestana()
end

function RP:PintarPestana()
    local f = RP.marco
    if not f or not f:IsShown() then return end
    local pts = RP.char.puntos
    local _, r = RP:Rango(pts)
    f.cabPuntos:SetText(format("%s%d|r |cff8c95a6RP|r", RP:ColorHex(r.color), pts))
    f.cabRango:SetText(r.nombre)
    f.cabRango:SetTextColor(r.color[1], r.color[2], r.color[3])
    local panel = f.paneles[RP.pestana or 1]
    if panel and panel.Refrescar then panel:Refrescar() end
end

function RP:RefrescarUI()
    if not RP.marco or not RP.marco:IsShown() then return end
    RP:Agrupar("ui", 0.2, function() RP:PintarPestana() end)
end

function RP:Alternar(pestana)
    RP:CrearInterfaz()
    local f = RP.marco
    if f:IsShown() and (not pestana or pestana == RP.pestana) then
        f:Hide()
        return
    end
    f:Show()
    RP:MostrarPestana(pestana or RP.pestana or 1)
end

---------------------------------------------------------------------
-- Ventana de exportar
---------------------------------------------------------------------
function RP:MostrarExportar(texto)
    local f = RP.exportar
    if not f then
        f = CreateFrame("Frame", "RaiderPointsExportFrame", UIParent)
        f:SetSize(480, 340)
        f:SetPoint("CENTER")
        f:SetFrameStrata("DIALOG")
        Plano(f, C.fondo, {0, 0, 0, 1})
        f:EnableMouse(true)
        f:SetMovable(true)
        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", f.StartMoving)
        f:SetScript("OnDragStop", f.StopMovingOrSizing)
        tinsert(UISpecialFrames, "RaiderPointsExportFrame")
        local linea = Textura(f, "ARTWORK", C.acento)
        linea:SetHeight(2)
        linea:SetPoint("TOPLEFT", 1, -1)
        linea:SetPoint("TOPRIGHT", -1, -1)
        local t = Texto(f, 14, C.texto)
        t:SetPoint("TOPLEFT", 16, -14)
        t:SetText("Exportar ranking")
        local s = Texto(f, 10, C.tenue, FUENTE2)
        s:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -4)
        s:SetText("Pulsa Ctrl+C para copiar el texto seleccionado.")
        local cerrar = Boton(f, "Cerrar", 70, 22, function() f:Hide() end)
        cerrar:SetPoint("TOPRIGHT", -14, -14)

        local caja = Marco(f, 448, 260, C.hundido, C.borde)
        caja:SetPoint("TOPLEFT", 16, -60)
        local sf = CreateFrame("ScrollFrame", "RaiderPointsExportScroll", caja, "UIPanelScrollFrameTemplate")
        sf:SetPoint("TOPLEFT", 8, -8)
        sf:SetPoint("BOTTOMRIGHT", -28, 8)
        local eb = CreateFrame("EditBox", nil, sf)
        eb:SetMultiLine(true)
        eb:SetFont(FUENTE2, 12, "")
        eb:SetTextColor(unpack(C.texto))
        eb:SetWidth(400)
        eb:SetHeight(240)
        eb:SetAutoFocus(false)
        eb:SetScript("OnEscapePressed", function() f:Hide() end)
        sf:SetScrollChild(eb)
        f.eb = eb
        RP.exportar = f
    end
    f.eb:SetText(texto or "")
    f:Show()
    f.eb:SetFocus()
    f.eb:HighlightText()
end

---------------------------------------------------------------------
-- Notificaciones emergentes
---------------------------------------------------------------------
function RP:Notificar(titulo, texto, color)
    if not RP.db or not RP.db.config.notificaciones then return end
    local t = RP.toast
    if not t then
        t = CreateFrame("Frame", "RaiderPointsToast", UIParent)
        t:SetSize(320, 58)
        t:SetPoint("TOP", 0, -150)
        t:SetFrameStrata("DIALOG")
        Plano(t, {0.055, 0.063, 0.082, 0.95}, C.borde)
        t.acento = Textura(t, "ARTWORK")
        t.acento:SetWidth(3)
        t.acento:SetPoint("TOPLEFT", 1, -1)
        t.acento:SetPoint("BOTTOMLEFT", 1, 1)
        t.brillo = Textura(t, "BORDER")
        t.brillo:SetPoint("TOPLEFT", 1, -1)
        t.brillo:SetPoint("BOTTOMLEFT", 1, 1)
        t.brillo:SetWidth(160)
        local icono = t:CreateTexture(nil, "ARTWORK")
        icono:SetSize(38, 38)
        icono:SetPoint("LEFT", 12, 0)
        icono:SetTexture(LOGO)
        t.titulo = Texto(t, 15, C.texto)
        t.titulo:SetPoint("TOPLEFT", 60, -11)
        t.texto = Texto(t, 11, C.tenue, FUENTE2)
        t.texto:SetPoint("TOPLEFT", t.titulo, "BOTTOMLEFT", 0, -4)
        t.texto:SetWidth(248)
        t:Hide()
        t:SetScript("OnUpdate", function(self, dt)
            self.tiempo = self.tiempo + dt
            local tt = self.tiempo
            if tt < 0.25 then
                self:SetAlpha(tt / 0.25)
            elseif tt < 3.5 then
                self:SetAlpha(1)
            elseif tt < 4.1 then
                self:SetAlpha(1 - (tt - 3.5) / 0.6)
            else
                self:Hide()
            end
        end)
        RP.toast = t
    end
    color = color or C.acento
    t.acento:SetVertexColor(color[1], color[2], color[3], 1)
    t.brillo:SetGradientAlpha("HORIZONTAL", color[1], color[2], color[3], 0.18, color[1], color[2], color[3], 0)
    t.titulo:SetText(titulo or "")
    t.titulo:SetTextColor(color[1], color[2], color[3])
    t.texto:SetText(texto or "")
    t.tiempo = 0
    t:SetAlpha(0)
    t:Show()
end

---------------------------------------------------------------------
-- Botón del minimapa
---------------------------------------------------------------------
function RP:PosicionMinimapa()
    local a = math.rad(RP.db.ui.minimapAngulo or 200)
    RP.botonMinimapa:ClearAllPoints()
    RP.botonMinimapa:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * 80, math.sin(a) * 80)
end

function RP:CrearBotonMinimapa()
    if RP.botonMinimapa then return end
    local b = CreateFrame("Button", "RaiderPointsMinimapButton", Minimap)
    b:SetSize(31, 31)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(8)
    b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    local fondo = b:CreateTexture(nil, "BACKGROUND")
    fondo:SetSize(20, 20)
    fondo:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    fondo:SetPoint("TOPLEFT", 7, -5)
    local icono = b:CreateTexture(nil, "ARTWORK")
    icono:SetSize(20, 20)
    icono:SetTexture(LOGO)
    icono:SetPoint("TOPLEFT", 6, -6)
    local borde = b:CreateTexture(nil, "OVERLAY")
    borde:SetSize(53, 53)
    borde:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    borde:SetPoint("TOPLEFT")

    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnClick", function(_, boton)
        if boton == "RightButton" then RP:Alternar(5) else RP:Alternar() end
    end)
    b:SetScript("OnDragStart", function(self)
        self:SetScript("OnUpdate", function()
            local mx, my = Minimap:GetCenter()
            local px, py = GetCursorPosition()
            local escala = Minimap:GetEffectiveScale()
            px, py = px / escala, py / escala
            RP.db.ui.minimapAngulo = math.deg(math.atan2(py - my, px - mx))
            RP:PosicionMinimapa()
        end)
    end)
    b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("Raider|cff33bfffPoints|r")
        local pts = RP.char.puntos
        local _, r = RP:Rango(pts)
        GameTooltip:AddLine(format("%sRP:%d (%s)|r", RP:ColorHex(r.color), pts, r.nombre))
        local prog = RP:TextoProgreso(RP:ResumenProgreso(), 2)
        if prog then GameTooltip:AddLine(prog, 0.85, 0.85, 0.85) end
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Clic: abrir  ·  Clic derecho: opciones  ·  Arrastrar: mover", 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)

    RP.botonMinimapa = b
    RP:PosicionMinimapa()
    if not RP.db.config.minimapa then b:Hide() end
end
