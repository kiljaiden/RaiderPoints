if RaidPointsLite.reposo then return end --[[ RaiderPoints - UI/Avisos.lua
     Avisos en pantalla y botón del minimapa. Los usan igual el completo y la Lite.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local ns = select(2, ...)
local RP, K = RaiderPoints, ns.Kit
local C = K.C

-- avisos en pantalla --------------------------------------------------------------------
-- si llegan varios seguidos (puntos y subida de rango) salen uno tras otro
local cola = {}
local function Siguiente()
	local a, t = table.remove(cola, 1), RP.toast
	if not a then t:Hide() return end
	local c = a[3]
	t:Filo(c[1], c[2], c[3], .7); t.halo:SetVertexColor(c[1], c[2], c[3], .8)
	t.luz:SetGradientAlpha("HORIZONTAL", c[1], c[2], c[3], .28, c[1], c[2], c[3], 0)
	t.titulo:SetText(a[1]); t.titulo:SetTextColor(c[1], c[2], c[3]); t.texto:SetText(a[2])
	t.tiempo = 0; t:SetAlpha(0); t:Show()
end
function RP:Notificar(titulo, texto, color)
	if RP.sinAvisos or not RP.db or not RP.db.config.notificaciones then return end
	local t = RP.toast
	if not t then
		t = CreateFrame("Frame", "RaiderPointsToast", UIParent); RP.toast = t
		t:SetSize(350, 68); t:SetPoint("TOP", 0, -150); t:SetFrameStrata("DIALOG"); t:Hide()
		K.Placa(t, { .03, .05, .08, .95 }, true, 10)
		t.luz = K.Liso(t, "BORDER"); t.luz:SetPoint("TOPLEFT", 4, -4); t.luz:SetPoint("BOTTOMLEFT", 4, 4); t.luz:SetWidth(220)
		t.halo = K.Img(t, "Halo", "ARTWORK", 96); t.halo:SetPoint("CENTER", t, "LEFT", 38, 0)
		local e = K.Img(t, "Emblema", "OVERLAY", 50); e:SetPoint("CENTER", t, "LEFT", 38, 0)
		t.titulo = K.Linea(t, 17, C.texto, 262); t.titulo:SetPoint("TOPLEFT", 74, -14)
		t.texto = K.Linea(t, 12, C.texto, 262); t.texto:SetPoint("TOPLEFT", 74, -38)
		t:SetScript("OnUpdate", function(self, dt)
			self.tiempo = self.tiempo + dt
			local x, dura = self.tiempo, #cola > 0 and 1.8 or 3.5
			if x < .25 then self:SetAlpha(x / .25) elseif x < dura then self:SetAlpha(1)
			elseif x < dura + .4 then self:SetAlpha(1 - (x - dura) / .4) else Siguiente() end
		end)
	end
	cola[#cola + 1] = { titulo or "", texto or "", color or C.acento }
	if not t:IsShown() then Siguiente() end
end

-- botón del minimapa ----------------------------------------------------------------------
local function Punto(angulo)
	local a = math.rad(angulo)
	local x, y, r = math.cos(a), math.sin(a), Minimap:GetWidth() / 2 + 8
	-- en minimapas cuadrados el botón sigue el borde recto
	if GetMinimapShape and GetMinimapShape() == "SQUARE" then local k = 1 / math.max(math.abs(x), math.abs(y)); x, y = x * k, y * k end
	return x * r, y * r
end
function RP:PosicionMinimapa()
	RP.botonMinimapa:ClearAllPoints(); RP.botonMinimapa:SetPoint("CENTER", Minimap, "CENTER", Punto(RP.db.ui.minimapAngulo or 200))
end
-- Muchos addons nacen en la misma esquina y se tapan: se busca el ángulo libre más cercano al de siempre.
-- punto(ángulo) da el sitio del botón respecto al centro del minimapa; ocupados = { { x, y }, ... }
local function Hueco(ocupados, punto, inicio, vale)
	local mejor, lejos = inicio, -1
	for paso = 0, 36 do
		for lado = 1, -1, -2 do
			local a = (inicio + paso * 5 * lado) % 360
			local x, y = punto(a)
			if vale(x, y) then
				local d = 1e9
				for _, o in ipairs(ocupados) do d = math.min(d, math.sqrt((o[1] - x) ^ 2 + (o[2] - y) ^ 2)) end
				if d >= 31 then return a end
				if d > lejos then mejor, lejos = a, d end
			end
		end
	end
	return mejor
end
local function BuscarHueco(b, punto, inicio)
	local e, mx, my = Minimap:GetEffectiveScale(), Minimap:GetCenter()
	if not mx then return inicio end
	local ocupados, borde = {}, Minimap:GetWidth() / 2 - 22
	for _, padre in ipairs({ Minimap, MinimapBackdrop or false, MinimapCluster or false }) do
		for _, f in ipairs(padre and { padre:GetChildren() } or {}) do
			local x, y = f:GetCenter()
			local n = f:GetName() or ""
			-- el correo y otros del juego aparecen y desaparecen: su sitio se respeta siempre
			if f ~= b and x and (f:IsShown() or n:find("^MiniMap")) then
				local k = f:GetEffectiveScale() / e
				local w = f:GetWidth() * k
				x, y = x * k - mx, y * k - my
				if w >= 14 and w <= 60 and math.max(math.abs(x), math.abs(y)) > borde * .7 and math.sqrt(x * x + y * y) > borde then ocupados[#ocupados + 1] = { x, y } end
			end
		end
	end
	local k = UIParent:GetEffectiveScale() / e
	local ancho, alto = UIParent:GetWidth() * k, UIParent:GetHeight() * k
	return Hueco(ocupados, punto, inicio, function(x, y) return mx + x > 16 and mx + x < ancho - 16 and my + y > 16 and my + y < alto - 16 end)
end
function RP:VerMinimapa()
	if RP.db.config.minimapa then RP:PosicionMinimapa(); RP.botonMinimapa:Show() else RP.botonMinimapa:Hide() end
end
local function Arrastrar()
	local mx, my = Minimap:GetCenter()
	local x, y = GetCursorPosition()
	local e = Minimap:GetEffectiveScale()
	RP.db.ui.minimapAngulo, RP.db.ui.minimapSitio = math.deg(math.atan2(y / e - my, x / e - mx)), true
	RP:PosicionMinimapa()
end
function RP:CrearBotonMinimapa()
	if RP.botonMinimapa then return end
	local b = CreateFrame("Button", "RaiderPointsMinimapButton", Minimap); RP.botonMinimapa = b
	b:SetSize(33, 33); b:SetFrameStrata("MEDIUM"); b:SetFrameLevel(8)
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp"); b:RegisterForDrag("LeftButton")
	local d = K.Img(b, "BotonBackground", "BACKGROUND", 30); d:SetPoint("CENTER"); d:SetVertexColor(.03, .06, .10)
	local e = K.Img(b, "Emblema", "ARTWORK", 28); e:SetPoint("CENTER")
	local o = K.Img(b, "BotonBorder", "OVERLAY", 33); o:SetPoint("CENTER"); o:SetVertexColor(.50, .62, .76)
	b:SetScript("OnClick", function(_, boton) RP:Alternar(boton == "RightButton" and 6 or nil) end)
	b:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", Arrastrar) end)
	b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
	b:SetScript("OnEnter", function(self)
		o:SetVertexColor(unpack(C.acento))
		local _, r = RP:Rango(RP.char.puntos)
		local _, q = RP:RangoDP(RP.char.dp or 0)
		GameTooltip:SetOwner(self, "ANCHOR_LEFT"); GameTooltip:AddLine("RaiderPoints", 1, 1, 1)
		GameTooltip:AddDoubleLine(K.Miles(RP.char.puntos) .. " RP", r.nombre, r.color[1], r.color[2], r.color[3], r.color[1], r.color[2], r.color[3])
		GameTooltip:AddDoubleLine(K.Miles(RP.char.dp or 0) .. " DP", q.nombre, q.color[1], q.color[2], q.color[3], q.color[1], q.color[2], q.color[3])
		local prog = RP:TextoProgreso(RP:ResumenProgreso(), 2)
		if prog then GameTooltip:AddLine(prog, .85, .85, .85) end
		GameTooltip:AddLine("Clic: abrir. Clic derecho: opciones. Arrastrar: mover.", unpack(C.tenue)); GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function() o:SetVertexColor(.50, .62, .76); GameTooltip:Hide() end)
	RP:VerMinimapa()
	-- una sola vez, cuando los demás addons ya han puesto los suyos; si lo arrastras (o ya lo habías movido), manda tu sitio
	RP:After(5, function()
		local u = RP.db.ui
		if u.minimapSitio or not RP.db.config.minimapa or (u.minimapAngulo or 200) ~= 200 then return end
		u.minimapAngulo, u.minimapSitio = BuscarHueco(b, Punto, 200), true
		RP:PosicionMinimapa()
	end)
end
