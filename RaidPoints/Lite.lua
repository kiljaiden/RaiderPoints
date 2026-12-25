if RaidPointsLite.reposo then return end --[[ RaiderPoints Lite - Lite.lua
     Lo esencial de RaiderPoints en una sola ventana, con las mismas piezas del completo (UI/Kit.lua y UI/Avisos.lua, que
     copia tools/hacer_lite.py): tus rangos, tus mejores bandas, el ranking y las opciones.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local ns = select(2, ...)
local RP, K, LT = RaiderPoints, ns.Kit, ns.Letra
local C = K.C
local format = string.format
local ANCHO, FILAS = 376, 7
local W = ANCHO - 28                     -- ancho útil

-- ficha de puntos: blasón del rango, puntos y lo que falta para el siguiente
local function Ficha(f, titulo, color, moneda)
	local t = K.Tarjeta(f, (W - 8) / 2, 98, titulo, color)
	t.blason = K.Blason(t, 48); t.blason:SetPoint("TOPLEFT", 9, -29)
	t.pts = K.Linea(t, 18, C.texto, 104); t.pts:SetPoint("TOPLEFT", 62, -30)
	t.rango = K.Linea(t, 11, C.texto, 104); t.rango:SetPoint("TOPLEFT", 62, -53)
	t.barra = K.Barra(t, 100, 7); t.barra:SetPoint("TOPLEFT", 62, -70)
	t.falta = K.Linea(t, 9, C.tenue, 150); t.falta:SetPoint("TOPLEFT", 12, -82)
	function t:Poner(v, i, r, sig)
		self.blason:Rango(r.color, i); self.pts:SetText(K.Miles(v)); self.pts:SetTextColor(unpack(r.color))
		self.rango:SetText(r.nombre); self.barra:Valor(sig and (v - r.min) / (sig.min - r.min) or 1, r.color)
		self.falta:SetText(sig and format("Faltan %s %s para %s", K.Miles(sig.min - v), moneda, sig.nombre) or "Rango máximo")
	end
	return t
end

local function Ayuda(fila)
	local d = fila.dato
	if not d then return end
	local s, c = K.SELLO[K.SelloDe(d)], RP.db.cache[d.nombre]
	GameTooltip:SetOwner(fila, "ANCHOR_RIGHT"); GameTooltip:AddLine(RP:ColorClase(d.clase) .. d.nombre .. "|r")
	if d.p then
		local _, r = RP:Rango(d.p); GameTooltip:AddDoubleLine(K.Miles(d.p) .. " RP", r.nombre, r.color[1], r.color[2], r.color[3], r.color[1], r.color[2], r.color[3])
		if d.dp then local _, q = RP:RangoDP(d.dp); GameTooltip:AddDoubleLine(K.Miles(d.dp) .. " DP", q.nombre, q.color[1], q.color[2], q.color[3], q.color[1], q.color[2], q.color[3]) end
		if d.k then GameTooltip:AddLine("Jefes derrotados: " .. K.Miles(d.k), .85, .85, .85) end
		local prog = RP:TextoProgreso(d.prog, 3)
		if prog then GameTooltip:AddLine(prog, .85, .85, .85) end
		GameTooltip:AddLine(s[1], unpack(s[4])); GameTooltip:AddLine(s[2], .7, .76, .84, true)
		if c and c.t and d.nombre ~= UnitName("player") then GameTooltip:AddLine("Actualizado hace " .. RP:TiempoRestante(time() - c.t) .. (c.de and ", por " .. c.de or ""), unpack(C.tenue)) end
	else GameTooltip:AddLine("No usa RaiderPoints o falta sincronizar", unpack(C.tenue)) end
	GameTooltip:Show()
end

local marco
local function Crear()
	local f = CreateFrame("Frame", "RaidPointsLiteFrame", UIParent); marco, RP.marco = f, f
	f.filtro, f.porDP = "banda", false
	f:SetSize(ANCHO, 580); f:SetFrameStrata("HIGH"); f:SetToplevel(true); f:Hide()
	K.Arrastrable(f, function(self) local p, _, r, x, y = self:GetPoint(); RP.db.ui.posLite = { p, r, x, y } end)
	local pos = RP.db.ui.posLite
	if pos then f:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4]) else f:SetPoint("CENTER") end
	tinsert(UISpecialFrames, "RaidPointsLiteFrame")
	K.Placa(f, { .02, .035, .055, .98 }, true, 12); f:Filo(C.acento[1], C.acento[2], C.acento[3], .45)
	local fondo = K.Img(f, "Fondo", "BORDER"); fondo:SetPoint("TOPLEFT", 4, -4); fondo:SetPoint("BOTTOMRIGHT", -4, 4); fondo:SetAlpha(.97)

	-- cabecera: logo, personaje y sello de la bóveda
	local cab = CreateFrame("Frame", nil, f); cab:SetPoint("TOPLEFT", 4, -4); cab:SetPoint("TOPRIGHT", -4, -4); cab:SetHeight(134)
	local sombra = K.Liso(cab, "BACKGROUND", .01, .02, .035, .55); sombra:SetAllPoints()
	local filo = K.Liso(cab, "ARTWORK", C.acento[1], C.acento[2], C.acento[3], .22); filo:SetHeight(1); filo:SetPoint("BOTTOMLEFT"); filo:SetPoint("BOTTOMRIGHT")
	local halo = K.Img(cab, "Halo", "ARTWORK", 150); halo:SetPoint("CENTER", cab, "LEFT", 74, 0); halo:SetVertexColor(C.acento[1], C.acento[2], C.acento[3], .34)
	local logo = K.Img(cab, "Logo", "OVERLAY", 130); logo:SetPoint("LEFT", 9, 0)
	local lite = K.Titulo(cab, 19, C.acento); lite:SetPoint("TOPLEFT", 152, -14); lite:SetText("Lite")
	local nombre = K.Titulo(cab, 22); nombre:SetPoint("TOPLEFT", 152, -46); nombre:SetWidth(208); nombre:SetHeight(26)
	local puesto = K.Linea(cab, 11, C.tenue, 208); puesto:SetPoint("TOPLEFT", 152, -74)
	local boveda = K.Linea(cab, 10, C.verde, 208); boveda:SetPoint("TOPLEFT", 152, -92)
	local zb = CreateFrame("Frame", nil, cab); zb:SetSize(208, 16); zb:SetPoint("TOPLEFT", 152, -90)
	K.Ayuda(zb, "Bóveda de datos", function() return RP:TextoBoveda() end)
	local autor = K.Linea(cab, 9, C.tenue, 208); autor:SetPoint("TOPLEFT", 152, -110); autor:SetText("v" .. RP.VERSION:gsub("^%a+ ", "") .. "  ·  Creado por " .. K.Hex(C.oro, "Don Arequipa"))
	local x = K.Cerrar(f); x:SetFrameLevel(cab:GetFrameLevel() + 3)
	local aa = LT:Button(f, { acento = C.acento, fondo = { .13, .185, .26 }, panel = { .03, .05, .08 } }, true, "Letra y tamaño"); aa:SetSize(30, 28); aa:SetPoint("RIGHT", x, "LEFT", -6, 0); aa:SetFrameLevel(cab:GetFrameLevel() + 3)
	local op = K.Boton(f, "", 30, 28, function() f:VerOpciones(not f.enOpciones) end); op:SetPoint("RIGHT", aa, "LEFT", -6, 0); op:SetFrameLevel(cab:GetFrameLevel() + 3)
	local g = K.Glifo(op, 6, 17); g:SetPoint("CENTER"); g:SetVertexColor(unpack(C.acento)); K.Ayuda(op, "Opciones")

	local rp, dp = Ficha(f, "BANDAS", C.acento, "RP"), Ficha(f, "MAZMORRAS", C.violeta, "DP")
	rp:SetPoint("TOPLEFT", 14, -146); dp:SetPoint("TOPLEFT", 14 + (W + 8) / 2, -146)
	local pr = K.Panel(f, W, 26, C.honda, 8); pr:SetPoint("TOPLEFT", 14, -250)
	local prog = K.Linea(pr, 11, C.texto, W - 24, "CENTER"); prog:SetPoint("CENTER")

	-- ranking
	local r = CreateFrame("Frame", nil, f); r:SetPoint("TOPLEFT", 14, -284); r:SetSize(W, 246)
	local lista
	local function Volver() lista.desde = 0; f:Refrescar() end
	local filtro = K.Segmentos(r, { { "Grupo", "banda" }, { "Hermandad", "hermandad" }, { "Todos", "todos" } }, 78, function(v) f.filtro = v; Volver() end)
	filtro:SetPoint("TOPLEFT"); filtro:Elegir("banda")
	local tipo = K.Segmentos(r, { { "RP", false }, { "DP", true } }, 47, function(v) f.porDP = v; Volver() end); tipo:SetPoint("TOPRIGHT"); tipo:Elegir(false)
	lista = K.Lista(r, W, FILAS, 30, function(b)
		b.pos = K.Linea(b, 12, C.tenue, 28, "CENTER"); b.pos:SetPoint("LEFT", 3, 0)
		b.clase = b:CreateTexture(nil, "ARTWORK"); b.clase:SetSize(19, 19); b.clase:SetPoint("LEFT", 34, 0)
		b.punto = K.Img(b, "Disco", "OVERLAY", 8); b.punto:SetPoint("BOTTOMRIGHT", b.clase, 3, -2)
		b.nombre = K.Linea(b, 12, C.texto, 160); b.nombre:SetPoint("LEFT", 60, 0)
		b.sello = b:CreateTexture(nil, "OVERLAY"); b.sello:SetSize(13, 13); b.sello:SetPoint("LEFT", 224, 0)
		b.pts = K.Linea(b, 13, C.texto, 62, "RIGHT"); b.pts:SetPoint("LEFT", 238, 0)
		b.escudo = K.Blason(b, 20); b.escudo:SetPoint("LEFT", 307, 0)
		b.alEntrar = Ayuda
	end, function(b, d)
		local v = f.porDP and d.dp or not f.porDP and d.p or nil
		b.elegida = d.nombre == UnitName("player")
		b.pos:SetText(v and d.pos or "—")
		b.pos:SetTextColor(unpack(v and ({ C.oro, { .82, .86, .92 }, { .88, .58, .34 } })[d.pos] or C.tenue))
		K.IconoClase(b.clase, d.clase)
		b.punto:SetVertexColor(unpack(d.online and C.verde or { .32, .36, .43 }))
		b.nombre:SetText(RP:ColorClase(d.clase) .. d.nombre .. "|r" .. (not b.elegida and RP:EsDeCasa(d.nombre) and K.Hex(C.acento, "  tuyo") or ""))
		if d.p then b.sello:SetTexture(K.SELLO[K.SelloDe(d)][3]); b.sello:Show() else b.sello:Hide() end
		if v then local i, q = (f.porDP and RP.RangoDP or RP.Rango)(RP, v); b.pts:SetText(K.Miles(v)); b.pts:SetTextColor(unpack(q.color)); b.escudo:Rango(q.color, i); b.escudo:Show()
		else b.pts:SetText("?"); b.pts:SetTextColor(unpack(C.tenue)); b.escudo:Hide() end
	end)
	lista:SetPoint("TOPLEFT", 0, -37)

	-- opciones, en el sitio del ranking
	local o = K.Tarjeta(f, W, 246, "OPCIONES"); o:SetPoint("TOPLEFT", 14, -284); o:Hide()
	local ints = {}
	for i, q in ipairs({
		{ "Avisos en pantalla", "notificaciones" }, { "Puntos en el tooltip", "tooltip" }, { "Mensajes en el chat", "avisarChat" },
		{ "Compartir con la hermandad", "syncHermandad", function(v) if v then RP:SincronizarHermandad() end end },
		{ "Ranking global (canal oculto)", "syncGlobal", function(v) if v then RP:UnirseCanal() else RP:SalirCanal() end end },
		{ "Compartir toda mi cuenta", "syncCuenta" }, { "Botón del minimapa", "minimapa", function() RP:VerMinimapa() end },
	}) do
		ints[i] = K.Interruptor(o, W - 32, q[1], nil, function() return RP.db.config[q[2]] and true or false end, function(v) RP.db.config[q[2]] = v; if q[3] then q[3](v) end end)
		ints[i]:SetPoint("TOPLEFT", 16, -36 - (i - 1) * 29)
	end
	function f:VerOpciones(si)
		self.enOpciones = si; op:Activo(si)
		if si then r:Hide(); o:Show(); for _, b in ipairs(ints) do b:Pintar() end else o:Hide(); r:Show() end
	end

	K.Boton(f, "Sincronizar", (W - 8) / 2, 30, function() RP:SincronizarTodo() end, "fuerte", "Envía y pide los puntos por tu grupo, tu hermandad y el canal global."):SetPoint("BOTTOMLEFT", 14, 14)
	K.Boton(f, "Recuperar puntos", (W - 8) / 2, 30, function() RP:PedirRecuperacion(true) end, nil, "Pregunta a tus compañeros si te vieron en algún jefe que tu addon no registró. También se hace solo al entrar."):SetPoint("BOTTOMRIGHT", -14, 14)

	function f:Refrescar()
		local yo, _, clase = UnitName("player"), UnitClass("player")
		nombre:SetText(RP:ColorClase(clase) .. yo .. "|r")
		local datos, mi, con = RP:DatosRanking(self.filtro, false, nil, self.porDP), nil, 0
		for _, d in ipairs(datos) do if self.porDP and d.dp or not self.porDP and d.p then con = con + 1 end; if d.nombre == yo then mi = d end end
		puesto:SetText((mi and "Tu puesto: " .. K.Hex(C.acento, "#" .. mi.pos) .. " de " .. con) or con .. " con datos")
		local mal = RP:EstadoBoveda() == "alterado"
		boveda:SetText(mal and "Datos alterados" or "Bóveda intacta"); boveda:SetTextColor(unpack(mal and C.rojo or C.verde))
		local p, d = RP.char.puntos, RP.char.dp or 0
		rp:Poner(p, RP:Rango(p)); dp:Poner(d, RP:RangoDP(d))
		prog:SetText(RP:TextoProgreso(RP:ResumenProgreso(), 3) or K.Hex(C.tenue, "Aún sin jefes de banda"))
		lista:Poner(datos)
	end
	f:SetScript("OnShow", function(self) UIFrameFadeIn(self, .15, 0, 1); PlaySound("igCharacterInfoOpen"); self:Refrescar() end)
	f:SetScript("OnHide", function() PlaySound("igCharacterInfoClose") end)
end

function RP:RefrescarUI() if marco and marco:IsShown() then RP:Agrupar("ui", .2, function() marco:Refrescar() end) end end
--- n = 6: opciones (el clic derecho del minimapa, igual que en el completo)
function RP:Alternar(n)
	if not marco then Crear() end
	local si = n == 6
	if marco:IsShown() and (not marco.enOpciones) == (not si) then marco:Hide() return end
	marco:VerOpciones(si); marco:Show(); LT:Apply(true)
end

SLASH_RAIDPOINTSLITE1, SLASH_RAIDPOINTSLITE2 = "/rp", "/rplite"
SlashCmdList["RAIDPOINTSLITE"] = function(msg)
	if not RP.db then return end
	local c = (msg or ""):match("^%s*(%S*)"):lower()
	if c == "" then RP:Alternar() elseif c == "sync" then RP:SincronizarTodo() elseif c == "recuperar" then RP:PedirRecuperacion(true)
	elseif c == "opciones" then RP:Alternar(6) elseif c == "boveda" then RP:Print(RP:TextoBoveda())
	elseif c == "minimapa" then RP.db.config.minimapa = not RP.db.config.minimapa; RP:VerMinimapa()
	else RP:Print("/rp abre la ventana  -  /rp sync  -  /rp recuperar  -  /rp opciones  -  /rp minimapa  -  /rp boveda") end
end
