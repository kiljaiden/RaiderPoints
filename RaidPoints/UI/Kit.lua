if RaidPointsLite.reposo then return end --[[ RaiderPoints - UI/Kit.lua
     Piezas de la interfaz 6.0 (hielo y acero): placas redondeadas, textos, botones, barras, listas y blasones de rango.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local ns = select(2, ...)
local RP = RaiderPoints
local K = {}
ns.Kit = K
local M = "Interface\\AddOns\\RaidPoints\\Media\\"
local BLANCO = "Interface\\Buttons\\WHITE8X8"
local floor, min, max = math.floor, math.min, math.max
K.MEDIA = M

-- letra y escala (Letra.lua, botón «Aa»): RaidPointsLiteDB.letra = { font, letra, escala }
local LT = ns.Letra
LT:Init(function()
	if not RP.db then return nil end
	RP.db.letra = RP.db.letra or {}
	return RP.db.letra
end)
LT:Add("RaidPointsLiteFrame", { escala = true })

K.C = {
	texto = { .93, .96, 1 }, tenue = { .56, .65, .76 }, acento = { .36, .80, 1 }, oro = { 1, .82, .35 },
	verde = { .40, .92, .55 }, rojo = { 1, .42, .40 }, naranja = { 1, .66, .30 }, violeta = { .70, .55, 1 },
	placa = { .085, .125, .18, .90 }, alta = { .13, .185, .26, .95 }, honda = { .025, .04, .065, .85 },
}
local C = K.C

function K.Texto(padre, tam, color, fuente)
	local t = padre:CreateFontString(nil, "OVERLAY")
	t:SetFont(fuente or "Fonts\\FRIZQT__.TTF", tam or 12, "")
	t:SetShadowOffset(1, -1); t:SetShadowColor(0, 0, 0, .85); t:SetJustifyH("LEFT")
	t:SetTextColor(unpack(color or C.texto))
	return t
end
function K.Titulo(padre, tam, color) return K.Texto(padre, tam, color, "Fonts\\MORPHEUS.TTF") end
--- texto de una sola línea con ancho fijo (se corta, no salta de línea)
function K.Linea(padre, tam, color, ancho, lado)
	local t = K.Texto(padre, tam, color)
	t:SetWidth(ancho); t:SetHeight(tam + 4); t:SetJustifyH(lado or "LEFT")
	return t
end
function K.Liso(padre, capa, r, g, b, a)
	local t = padre:CreateTexture(nil, capa or "ARTWORK")
	t:SetTexture(BLANCO); t:SetVertexColor(r or 1, g or 1, b or 1, a or 1)
	return t
end
function K.Img(padre, archivo, capa, w, h)
	local t = padre:CreateTexture(nil, capa or "ARTWORK")
	t:SetTexture(M .. archivo)
	if w then t:SetSize(w, h or w) end
	return t
end
function K.Icono(padre, nombre, tam)
	local t = padre:CreateTexture(nil, "ARTWORK")
	t:SetTexture("Interface\\Icons\\" .. nombre); t:SetTexCoord(.08, .92, .08, .92); t:SetSize(tam, tam)
	return t
end
-- 1 inicio, 2 banda, 3 mazmorra, 4 ranking, 5 historial, 6 ajustes, 7 medalla, 8 cerrar, 9 personajes
function K.Glifo(padre, n, tam)
	if n == 9 then return K.Img(padre, "Gente", "ARTWORK", tam) end
	local t = K.Img(padre, "Glifos", "ARTWORK", tam)
	t:SetTexCoord((n - 1) / 8, n / 8, 0, 1)
	return t
end

-- placas de nueve trozos --------------------------------------------------------
local CORTE = { { 0, .25 }, { .25, .75 }, { .75, 1 } }
local function Nueve(f, archivo, capa, radio)
	local t = {}
	for fila = 1, 3 do
		for col = 1, 3 do
			local x = f:CreateTexture(nil, capa)
			x:SetTexture(M .. archivo)
			x:SetTexCoord(CORTE[col][1], CORTE[col][2], CORTE[fila][1], CORTE[fila][2])
			local x1, x2 = col == 1 and 0 or col == 2 and radio or -radio, col == 1 and radio or col == 2 and -radio or 0
			local y1, y2 = fila == 1 and 0 or fila == 2 and -radio or radio, fila == 1 and -radio or fila == 2 and radio or 0
			x:SetPoint("TOPLEFT", f, (fila == 3 and "BOTTOM" or "TOP") .. (col == 3 and "RIGHT" or "LEFT"), x1, y1)
			x:SetPoint("BOTTOMRIGHT", f, (fila == 1 and "TOP" or "BOTTOM") .. (col == 1 and "LEFT" or "RIGHT"), x2, y2)
			t[#t + 1] = x
		end
	end
	return t
end
function K.Placa(f, color, filo, radio)
	radio = radio or 9
	local relleno, borde = Nueve(f, "Placa", "BACKGROUND", radio), filo and Nueve(f, "Filo", "BORDER", radio)
	function f:Fondo(r, g, b, a) for _, x in ipairs(relleno) do x:SetVertexColor(r, g, b, a or 1) end end
	function f:Filo(r, g, b, a) if borde then for _, x in ipairs(borde) do x:SetVertexColor(r, g, b, a or 1) end end end
	f:Fondo(unpack(color or C.placa)); f:Filo(.62, .80, 1, .13)
	return f
end
function K.Panel(padre, w, h, color, radio)
	local f = K.Placa(CreateFrame("Frame", nil, padre), color, true, radio)
	if w then f:SetSize(w, h) end
	return f
end
--- tarjeta con título en mayúsculas y una rayita de color
function K.Tarjeta(padre, w, h, titulo, color)
	local f = K.Panel(padre, w, h)
	local c = color or C.acento
	local r = K.Liso(f, "ARTWORK", c[1], c[2], c[3], .9); r:SetSize(3, 12); r:SetPoint("TOPLEFT", 13, -13)
	f.titulo = K.Texto(f, 11, C.tenue); f.titulo:SetPoint("TOPLEFT", 22, -13); f.titulo:SetText(titulo)
	return f
end

function K.Ayuda(f, titulo, texto, lado)
	f:EnableMouse(true)
	-- HookScript solo si ya había algo que conservar
	local function Al(que, fn) if f:GetScript(que) then f:HookScript(que, fn) else f:SetScript(que, fn) end end
	Al("OnEnter", function(self)
		GameTooltip:SetOwner(self, lado or "ANCHOR_TOP")
		GameTooltip:AddLine(type(titulo) == "function" and titulo(self) or titulo, C.acento[1], C.acento[2], C.acento[3])
		local t = type(texto) == "function" and texto(self) or texto
		if t then GameTooltip:AddLine(t, 1, 1, 1, true) end
		GameTooltip:Show()
	end)
	Al("OnLeave", function() GameTooltip:Hide() end)
end

-- botones ---------------------------------------------------------------------
--- estilo: nil, "fuerte" o "peligro"
function K.Boton(padre, texto, ancho, alto, alPulsar, estilo, ayuda)
	local b = CreateFrame("Button", nil, padre)
	b:SetSize(ancho, alto or 28)
	K.Placa(b, C.alta, true, 7)
	b.texto = K.Linea(b, 12, C.texto, ancho - 8, "CENTER"); b.texto:SetPoint("CENTER"); b.texto:SetText(texto)
	local tono = estilo == "peligro" and C.rojo or C.acento
	function b:Pintar(dentro)
		if self.activo or estilo then
			local k = (dentro and .55 or .38)
			self:Fondo(tono[1] * k, tono[2] * k, tono[3] * k, 1); self:Filo(tono[1], tono[2], tono[3], dentro and 1 or .55)
		else
			local k = dentro and 1.45 or 1
			self:Fondo(.13 * k, .185 * k, .26 * k, .95); self:Filo(.62, .80, 1, dentro and .4 or .13)
		end
		self.texto:SetTextColor(unpack((self.activo or estilo or dentro) and C.texto or { .78, .85, .94 }))
	end
	function b:Activo(si) self.activo = si; self:Pintar() end
	b:SetScript("OnEnter", function(self) self:Pintar(true) end)
	b:SetScript("OnLeave", function(self) self:Pintar() end)
	b:SetScript("OnMouseDown", function(self) self.texto:SetPoint("CENTER", 0, -1) end)
	b:SetScript("OnMouseUp", function(self) self.texto:SetPoint("CENTER", 0, 0) end)
	b:SetScript("OnClick", function(self) PlaySound("igMainMenuOptionCheckBoxOn"); alPulsar(self) end)
	if ayuda then K.Ayuda(b, texto, ayuda) end
	b:Pintar()
	return b
end
--- opciones excluyentes: { { texto, valor }, ... }
function K.Segmentos(padre, opciones, ancho, alCambiar)
	local f = K.Panel(padre, #opciones * ancho + 6, 30, C.honda, 8)
	local bs = {}
	for i, o in ipairs(opciones) do
		local b = K.Boton(f, o[1], ancho, 24, function() f:Elegir(o[2]); alCambiar(o[2]) end)
		b:SetPoint("LEFT", 3 + (i - 1) * ancho, 0)
		bs[i] = b
	end
	function f:Elegir(v) self.valor = v; for i, o in ipairs(opciones) do bs[i]:Activo(o[2] == v) end end
	return f
end
function K.Interruptor(padre, ancho, texto, detalle, leer, poner)
	local b = CreateFrame("Button", nil, padre)
	b:SetSize(ancho, detalle and 36 or 28)
	local via = K.Panel(b, 36, 18, C.honda, 9); via:SetPoint("LEFT")
	local bola = K.Img(via, "Disco", "OVERLAY", 14)
	local t = K.Linea(b, 12, C.texto, ancho - 46); t:SetText(texto)
	if detalle then
		t:SetPoint("TOPLEFT", 46, -3)
		local d = K.Linea(b, 10, C.tenue, ancho - 46); d:SetPoint("TOPLEFT", 46, -19); d:SetText(detalle)
	else t:SetPoint("LEFT", 46, 0) end
	function b:Pintar()
		local a = C.acento
		bola:ClearAllPoints()
		if leer() then bola:SetPoint("RIGHT", -2, 0); bola:SetVertexColor(1, 1, 1); via:Fondo(a[1] * .6, a[2] * .6, a[3] * .6, 1)
		else bola:SetPoint("LEFT", 2, 0); bola:SetVertexColor(.45, .52, .62); via:Fondo(unpack(C.honda)) end
	end
	b:SetScript("OnClick", function(self) poner(not leer()); self:Pintar(); PlaySound("igMainMenuOptionCheckBoxOn") end)
	return b
end
function K.Campo(padre, ancho, pista, alCambiar)
	local caja = K.Panel(padre, ancho, 30, C.honda, 8)
	local e = CreateFrame("EditBox", nil, caja)
	e:SetPoint("TOPLEFT", 10, 0); e:SetPoint("BOTTOMRIGHT", -8, 0); e:SetAutoFocus(false); e:SetMaxLetters(24)
	e:SetFont("Fonts\\FRIZQT__.TTF", 12, ""); e:SetTextColor(unpack(C.texto))
	local p = K.Texto(caja, 11, C.tenue); p:SetPoint("LEFT", 11, 0); p:SetText(pista)
	e:SetScript("OnTextChanged", function(self) if self:GetText() == "" then p:Show() else p:Hide() end alCambiar(self:GetText()) end)
	e:SetScript("OnEscapePressed", e.ClearFocus); e:SetScript("OnEnterPressed", e.ClearFocus)
	e:SetScript("OnEditFocusGained", function() caja:Filo(C.acento[1], C.acento[2], C.acento[3], .8) end)
	e:SetScript("OnEditFocusLost", function() caja:Filo(.62, .80, 1, .13) end)
	caja.campo = e
	return caja
end

--- barra redondeada que se llena con suavidad: f:Valor(0-1, color)
function K.Barra(padre, ancho, alto)
	local f = K.Panel(padre, ancho, alto, C.honda, alto / 2)
	local l = CreateFrame("Frame", nil, f); l:SetPoint("LEFT"); l:SetHeight(alto)
	K.Placa(l, { 1, 1, 1, 1 }, false, alto / 2); l:Hide()
	local brillo = K.Liso(l, "ARTWORK", 1, 1, 1, .20)
	brillo:SetPoint("TOPLEFT", alto / 2, -1); brillo:SetPoint("BOTTOMRIGHT", l, "RIGHT", -alto / 2, 0)
	local ahora, meta = 0, 0
	local function Poner()
		if ahora <= 0 then l:Hide() else l:SetWidth(max(alto, ancho * ahora)); l:Show() end
	end
	local function Mover(self, dt)
		ahora = ahora + (meta - ahora) * min(1, dt * 7)
		if math.abs(meta - ahora) < .003 then ahora = meta; self:SetScript("OnUpdate", nil) end
		Poner()
	end
	f.encima = CreateFrame("Frame", nil, f); f.encima:SetAllPoints(); f.encima:SetFrameLevel(l:GetFrameLevel() + 2)
	function f:Valor(v, c)
		meta = max(0, min(1, v or 0))
		if c then l:Fondo(c[1], c[2], c[3], 1) end
		if ahora ~= meta then self:SetScript("OnUpdate", Mover) end
	end
	return f
end

--- blasón de rango: b:Rango(color, número)
function K.Blason(padre, tam)
	local f = CreateFrame("Frame", nil, padre); f:SetSize(tam, tam)
	local halo = K.Img(f, "Halo", "BACKGROUND", tam * 1.7); halo:SetPoint("CENTER")
	local b = K.Img(f, "Blason", "ARTWORK"); b:SetAllPoints()
	local n = K.Texto(f, floor(tam * .22), C.texto); n:SetPoint("CENTER", 0, tam * .03); n:SetFont("Fonts\\FRIZQT__.TTF", floor(tam * .22), "OUTLINE")
	if tam < 40 then n:Hide() end
	function f:Rango(c, i) halo:SetVertexColor(c[1], c[2], c[3], .45); b:SetVertexColor(c[1], c[2], c[3]); n:SetText(i or "") end
	return f
end

--- lista con filas reutilizadas, rueda y barra que se puede arrastrar
function K.Lista(padre, ancho, filas, alto, crear, pintar)
	local l = CreateFrame("Frame", nil, padre); l:SetSize(ancho, filas * alto)
	l.datos, l.filas, l.desde = {}, {}, 0
	local function Rueda(_, d) l.desde = l.desde - d * 3; l:Pintar() end
	l:EnableMouseWheel(true); l:SetScript("OnMouseWheel", Rueda)
	for i = 1, filas do
		local f = K.Placa(CreateFrame("Button", nil, l), C.placa, true, 7)
		f:SetSize(ancho - 12, alto - 3); f:SetPoint("TOPLEFT", 0, -(i - 1) * alto)
		f:EnableMouseWheel(true); f:SetScript("OnMouseWheel", Rueda)
		function f:Luz(si)
			if self.elegida then self:Fondo(.10, .27, .38, .95); self:Filo(C.acento[1], C.acento[2], C.acento[3], .7)
			else local k = si and 1.6 or 1; self:Fondo(.085 * k, .125 * k, .18 * k, .85); self:Filo(.62, .80, 1, si and .30 or .08) end
		end
		f:SetScript("OnEnter", function(self) self:Luz(true); if self.alEntrar then self:alEntrar() end end)
		f:SetScript("OnLeave", function(self) self:Luz(); GameTooltip:Hide() end)
		crear(f); l.filas[i] = f
	end
	local total = filas * alto - 3
	local via = K.Liso(l, "ARTWORK", 1, 1, 1, .05); via:SetSize(4, total); via:SetPoint("TOPRIGHT")
	local asa = CreateFrame("Button", nil, l); asa:SetWidth(10)
	local t = K.Liso(asa, "OVERLAY", C.acento[1], C.acento[2], C.acento[3], .75); t:SetWidth(4); t:SetPoint("TOPRIGHT"); t:SetPoint("BOTTOMRIGHT")
	asa:SetScript("OnMouseDown", function(self)
		local y0, d0 = select(2, GetCursorPosition()) / l:GetEffectiveScale(), l.desde
		self:SetScript("OnUpdate", function(s)
			if not IsMouseButtonDown("LeftButton") then s:SetScript("OnUpdate", nil) return end
			local y = select(2, GetCursorPosition()) / l:GetEffectiveScale()
			local n = floor(d0 + (y0 - y) * (#l.datos - filas) / max(1, total - s:GetHeight()) + .5)
			if n ~= l.desde then l.desde = n; l:Pintar() end
		end)
	end)
	function l:Pintar()
		local n = #self.datos
		self.desde = max(0, min(self.desde, n - filas))
		for i, f in ipairs(self.filas) do
			local d = self.datos[i + self.desde]
			f.dato = d
			if d then f.elegida = nil; pintar(f, d); f:Luz(); f:Show() else f:Hide() end
		end
		if n > filas then
			local h = max(26, total * filas / n)
			asa:SetHeight(h); asa:ClearAllPoints(); asa:SetPoint("TOPRIGHT", 0, -(total - h) * self.desde / (n - filas))
			asa:Show(); via:Show()
		else asa:Hide(); via:Hide() end
	end
	function l:Poner(datos) self.datos = datos; self:Pintar() end
	return l
end

-- utilidades --------------------------------------------------------------------
--- 12345 -> 12.345
function K.Miles(n)
	local s = tostring(floor(n or 0)):reverse():gsub("(%d%d%d)", "%1."):reverse()
	return (s:gsub("^(%-?)%.", "%1"))
end
function K.Hex(c, texto) return RP:ColorHex(c) .. texto .. "|r" end
function K.IconoClase(t, clase)
	local c = clase and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[clase]
	if c then t:SetTexture("Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Classes"); t:SetTexCoord(c[1] + .02, c[2] - .02, c[3] + .02, c[4] - .02)
	else t:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark"); t:SetTexCoord(.08, .92, .08, .92) end
end

-- ventanas ---------------------------------------------------------------------
function K.Arrastrable(f, alSoltar)
	f:SetMovable(true); f:SetClampedToScreen(true); f:EnableMouse(true); f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", function(self) self:StopMovingOrSizing(); if alSoltar then alSoltar(self) end end)
end
function K.Cerrar(f)
	local b = CreateFrame("Button", nil, f); b:SetSize(28, 28); b:SetPoint("TOPRIGHT", -12, -12)
	K.Placa(b, C.alta, true, 7)
	local x = K.Glifo(b, 8, 16); x:SetPoint("CENTER"); x:SetVertexColor(unpack(C.tenue))
	b:SetScript("OnEnter", function() x:SetVertexColor(1, 1, 1); b:Fondo(.5, .14, .15, 1) end)
	b:SetScript("OnLeave", function() x:SetVertexColor(unpack(C.tenue)); b:Fondo(unpack(C.alta)) end)
	b:SetScript("OnClick", function() f:Hide() end)
	return b
end

-- cómo de fiable es el dato de un jugador: { título, explicación, icono, color }
K.SELLO = {
	ok = { "Datos verificados", "Sus puntos llegan firmados por la bóveda y no fueron alterados.", "Interface\\RaidFrame\\ReadyCheck-Ready", C.verde },
	alterado = { "Datos alterados", "Su bóveda detectó que sus datos se modificaron fuera del juego.", "Interface\\RaidFrame\\ReadyCheck-NotReady", C.rojo },
	falso = { "Mensaje falsificado", "Llegó un mensaje con su nombre y una firma falsa: se ignoró.", "Interface\\RaidFrame\\ReadyCheck-NotReady", C.rojo },
	conocido = { "Conocido, sin verificar", "Usa una versión antigua de RaiderPoints. Estos puntos los ha compartido otro jugador que sí los recibió. Cuando actualice y coincidáis, se sustituyen por los suyos firmados.", "Interface\\RaidFrame\\ReadyCheck-Waiting", C.oro },
	nada = { "Sin verificar", "Usa una versión antigua de RaiderPoints (sin bóveda).", "Interface\\RaidFrame\\ReadyCheck-Waiting", C.oro },
}
function K.SelloDe(d)
	local c = RP.db.cache[d.nombre]
	if not d.v and c and c.de then return "conocido" end
	return K.SELLO[d.v or ""] and d.v or "nada"
end

ns.Paginas = {}
--- cada página: { clave, título, frase, glifo, crear = function(p) ... end }. El número de orden es el de /rp <página>
function K.Pagina(n, t) ns.Paginas[n] = t end
