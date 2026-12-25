--[[ RaiderPoints - UI/Ventana.lua
     Ventana con menú lateral y exportar.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local ns = select(2, ...)
local RP, K, LT = RaiderPoints, ns.Kit, ns.Letra
local C = K.C
local format = string.format
local ORDEN = { 1, 8, 2, 3, 4, 7, 5, 6 }

local Arrastrable, Cerrar = K.Arrastrable, K.Cerrar

function RP:CrearInterfaz()
	if RP.marco then return end
	local f = CreateFrame("Frame", "RaiderPointsFrame", UIParent)
	RP.marco, RP.pestana = f, RP.pestana or 1
	f:SetSize(906, 622); f:SetFrameStrata("HIGH"); f:SetToplevel(true); f:Hide()
	Arrastrable(f, function(self) local p, _, rp, x, y = self:GetPoint(); RP.db.ui.pos = { p, rp, x, y } end)
	local pos = RP.db.ui.pos
	if pos then f:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4]) else f:SetPoint("CENTER") end
	tinsert(UISpecialFrames, "RaiderPointsFrame")
	K.Placa(f, { .02, .035, .055, .98 }, true, 12); f:Filo(C.acento[1], C.acento[2], C.acento[3], .45)
	local fondo = K.Img(f, "Fondo", "BORDER"); fondo:SetPoint("TOPLEFT", 4, -4); fondo:SetPoint("BOTTOMRIGHT", -4, 4); fondo:SetAlpha(.97)

	-- menú lateral
	local m = CreateFrame("Frame", nil, f); m:SetPoint("TOPLEFT", 4, -4); m:SetPoint("BOTTOMLEFT", 4, 4); m:SetWidth(172)
	local sombra = K.Liso(m, "BACKGROUND", .01, .02, .035, .55); sombra:SetAllPoints()
	local filo = K.Liso(m, "ARTWORK", C.acento[1], C.acento[2], C.acento[3], .22); filo:SetWidth(1); filo:SetPoint("TOPRIGHT"); filo:SetPoint("BOTTOMRIGHT")
	local halo = K.Img(m, "Halo", "ARTWORK", 172); halo:SetPoint("CENTER", m, "TOP", 0, -78); halo:SetVertexColor(C.acento[1], C.acento[2], C.acento[3], .34)
	local logo = K.Img(m, "Logo", "OVERLAY", 158); logo:SetPoint("TOP", 0, -4)
	f.tabs, f.paneles = {}, {}
	for i, n in ipairs(ORDEN) do
		local pg = ns.Paginas[n]
		local b = K.Placa(CreateFrame("Button", nil, m), C.alta, false, 7); b:SetSize(152, 36); b:SetPoint("TOPLEFT", 10, -172 - (i - 1) * 40)
		b.luz = K.Liso(b, "OVERLAY", unpack(C.acento)); b.luz:SetSize(3, 20); b.luz:SetPoint("LEFT", 0, 0)
		b.glifo = K.Glifo(b, pg[3], 20); b.glifo:SetPoint("LEFT", 14, 0)
		b.texto = K.Texto(b, 13); b.texto:SetPoint("LEFT", 44, 0); b.texto:SetText(pg[1])
		function b:Pintar(dentro)
			local si = RP.pestana == n
			if si then self:Fondo(.10, .28, .40, .95); self.luz:Show() else self:Fondo(.13, .185, .26, dentro and .8 or 0); self.luz:Hide() end
			local c = si and C.acento or dentro and C.texto or C.tenue
			self.glifo:SetVertexColor(unpack(c)); self.texto:SetTextColor(unpack((si or dentro) and C.texto or C.tenue))
		end
		b:SetScript("OnEnter", function(self) self:Pintar(true) end)
		b:SetScript("OnLeave", function(self) self:Pintar() end)
		b:SetScript("OnClick", function() PlaySound("igCharacterInfoTab"); RP:MostrarPestana(n) end)
		f.tabs[n] = b
	end
	local autor = K.Texto(m, 9, C.tenue); autor:SetPoint("BOTTOM", 0, 10); autor:SetWidth(160); autor:SetJustifyH("CENTER"); autor:SetSpacing(2)
	autor:SetText("Creado por " .. K.Hex(C.oro, "Don Arequipa") .. "\nLíder de la Comunidad Wargames\nv" .. RP.VERSION)

	-- cabecera de la página
	f.titulo = K.Titulo(f, 25); f.titulo:SetPoint("TOPLEFT", 192, -14)
	f.frase = K.Texto(f, 11, C.tenue); f.frase:SetPoint("TOPLEFT", 193, -45)
	local x = Cerrar(f)
	local aa = LT:Button(f, { acento = C.acento, fondo = { .13, .185, .26 }, panel = { .03, .05, .08 } }, true, "Letra y tamaño"); aa:SetSize(30, 28); aa:SetPoint("RIGHT", x, "LEFT", -6, 0)
	f.puntos = K.Texto(f, 15); f.puntos:SetPoint("RIGHT", aa, "LEFT", -14, 0)

	local acc = 0
	f:SetScript("OnUpdate", function(_, dt)
		acc = acc + dt
		if acc < 1 then return end
		acc = 0
		local p = f.paneles[RP.pestana]
		if p and p.Estado then p:Estado() end
	end)
	f:SetScript("OnShow", function(self) UIFrameFadeIn(self, .15, 0, 1); PlaySound("igCharacterInfoOpen") end)
	f:SetScript("OnHide", function() PlaySound("igCharacterInfoClose") end)
	-- las páginas con contenido propio se crean la primera vez que se abren
	setmetatable(f.paneles, { __index = function(paneles, n)
		local pg = ns.Paginas[n]
		if not pg then return nil end
		local p = CreateFrame("Frame", nil, f); p:SetPoint("TOPLEFT", 192, -68); p:SetSize(698, 540); p:Hide()
		rawset(paneles, n, p); pg.crear(p)
		return p
	end })
end

function RP:MostrarPestana(n)
	local f = RP.marco
	if not f or not ns.Paginas[n] then return end
	RP.pestana = n
	local actual = f.paneles[n]
	for _, p in pairs(f.paneles) do if p ~= actual then p:Hide() end end
	for _, b in pairs(f.tabs) do b:Pintar() end
	f.titulo:SetText(ns.Paginas[n][1]); f.frase:SetText(ns.Paginas[n][2])
	actual:Show()
	LT:Apply(true)      -- la letra elegida también en las páginas recién creadas
	RP:PintarPestana()
end
function RP:PintarPestana()
	local f = RP.marco
	if not f or not f:IsShown() then return end
	local _, r = RP:Rango(RP.char.puntos)
	local _, d = RP:RangoDP(RP.char.dp or 0)
	f.puntos:SetText(K.Hex(r.color, K.Miles(RP.char.puntos)) .. K.Hex(C.tenue, " RP    ") .. K.Hex(d.color, K.Miles(RP.char.dp or 0)) .. K.Hex(C.tenue, " DP"))
	f.paneles[RP.pestana]:Refrescar()
end
function RP:RefrescarUI()
	if not RP.marco or not RP.marco:IsShown() then return end
	RP:Agrupar("ui", .2, function() RP:PintarPestana() end)
end
function RP:Alternar(n)
	RP:CrearInterfaz()
	local f = RP.marco
	if f:IsShown() and (not n or n == RP.pestana) then f:Hide() return end
	f:Show()
	RP:MostrarPestana(n or RP.pestana)
end

-- exportar ---------------------------------------------------------------------------
function RP:MostrarExportar(texto)
	local f = RP.exportar
	if not f then
		f = CreateFrame("Frame", "RaiderPointsExportFrame", UIParent)
		f:SetSize(500, 360); f:SetPoint("CENTER"); f:SetFrameStrata("DIALOG"); Arrastrable(f)
		K.Placa(f, { .03, .05, .08, .98 }, true, 12); f:Filo(C.acento[1], C.acento[2], C.acento[3], .45)
		tinsert(UISpecialFrames, "RaiderPointsExportFrame")
		local t = K.Titulo(f, 20); t:SetPoint("TOPLEFT", 18, -14); t:SetText("Exportar ranking")
		local s = K.Texto(f, 11, C.tenue); s:SetPoint("TOPLEFT", 19, -40); s:SetText("Pulsa Ctrl+C para copiar el texto seleccionado.")
		Cerrar(f)
		local caja = K.Panel(f, 468, 280, C.honda); caja:SetPoint("TOPLEFT", 16, -64)
		local sf = CreateFrame("ScrollFrame", "RaiderPointsExportScroll", caja, "UIPanelScrollFrameTemplate"); sf:SetPoint("TOPLEFT", 10, -10); sf:SetPoint("BOTTOMRIGHT", -30, 10)
		local e = CreateFrame("EditBox", nil, sf); e:SetMultiLine(true); e:SetAutoFocus(false); e:SetFont("Fonts\\FRIZQT__.TTF", 12, ""); e:SetTextColor(unpack(C.texto)); e:SetWidth(420); e:SetHeight(250)
		e:SetScript("OnEscapePressed", function() f:Hide() end)
		sf:SetScrollChild(e); f.caja = e; RP.exportar = f
	end
	f.caja:SetText(texto or ""); f:Show(); f.caja:SetFocus(); f.caja:HighlightText()
end
