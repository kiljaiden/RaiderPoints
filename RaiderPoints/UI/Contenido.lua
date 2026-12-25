--[[ RaiderPoints - UI/Contenido.lua
     Páginas de bandas y de mazmorras: lista a la izquierda y tabla de jefes por modo a la derecha. ]]
local ns = select(2, ...)
local RP, K = RaiderPoints, ns.Kit
local C = K.C
local format, floor = string.format, math.floor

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
    if jefe.ref then
        GameTooltip:AddLine(" ")
        GameTooltip:AddDoubleLine("Tiempo de referencia", format("%s mejor · %s normal", RP:Duracion(jefe.ref[1]), RP:Duracion(jefe.ref[2])),
            0.6, 0.6, 0.6, 0.85, 0.85, 0.85)
        GameTooltip:AddLine("Medido con registros de combate reales del servidor.", 0.45, 0.48, 0.55, true)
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

local function TooltipJefeMaz(owner, j)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:AddLine(j.nombre, C.acento[1], C.acento[2], C.acento[3])
    GameTooltip:AddLine(j.maz.nombre, 0.6, 0.6, 0.6)
    local pr = (RP.char.mazmorras.progreso or {})[j.id] or {}
    local ahora = time()
    for _, modo in ipairs({"N", "H"}) do
        if not (modo == "N" and j.heroico) then
            local d = pr[modo]
            local valor = floor(RP:PuntosJefeMazmorra(j, modo) + 0.5)
            GameTooltip:AddLine(" ")
            if d then
                GameTooltip:AddDoubleLine(RP.MODOS_DP[modo], format("%d veces  ·  %d DP", d.k, valor), 0.3, 0.9, 0.45, 1, 1, 1)
                GameTooltip:AddDoubleLine("  Primera vez", date("%d/%m/%Y", d.f), 0.6, 0.6, 0.6, 0.8, 0.8, 0.8)
                if d.m then GameTooltip:AddDoubleLine("  Mejor tiempo", RP:Duracion(d.m), 0.6, 0.6, 0.6, 0.8, 0.8, 0.8) end
            else
                GameTooltip:AddDoubleLine(RP.MODOS_DP[modo], format("sin matar  ·  %d DP (+%d%% 1ª vez)", valor, RP.REGLAS_DP.primeraVez * 100),
                    0.55, 0.58, 0.65, 0.8, 0.8, 0.8)
            end
            local bloqueo = RP.char.premiadoDP[j.id .. "|" .. modo]
            if bloqueo and bloqueo > ahora then
                GameTooltip:AddLine("  Ya cobrado hoy · vuelve a puntuar en " .. RP:TiempoRestante(bloqueo - ahora), 1, 0.6, 0.2)
            end
        end
    end
    GameTooltip:AddLine(" ")
    if j.tipo == "grito" then
        GameTooltip:AddLine("Se detecta por su frase final (el jefe no muere).", 0.4, 0.75, 1, true)
    elseif j.tipo == "todos" then
        GameTooltip:AddLine("Se detecta al matar a todos sus integrantes.", 0.4, 0.75, 1, true)
    end
    if j.azar then GameTooltip:AddLine("Jefe al azar: cada visita salen " .. (j.maz.aleatorios or 2) .. " de ellos.", 0.4, 0.75, 1, true) end
    if j.heroico then GameTooltip:AddLine("Solo aparece en heroico.", 1, 0.6, 0.2, true) end
    GameTooltip:Show()
end

--- armazón común: tarjetas de la izquierda, cabecera y tabla. columnas = { { clave, título, x } }
local function Armazon(p, elementos, filas, altoFila, columnas, anchoCasilla, tooltip)
	p.tarjetas, p.filas = {}, {}
	local paso = 524 / #elementos
	for i, e in ipairs(elementos) do
		local b = K.Placa(CreateFrame("Button", nil, p), C.placa, true, 7)
		b:SetSize(206, paso - 4); b:SetPoint("TOPLEFT", 0, -(i - 1) * paso)
		local alta = paso > 40
		b.nombre = K.Linea(b, 11, C.texto, alta and 184 or 136); b.nombre:SetText(e.nombre)
		b.info = K.Linea(b, 10, C.tenue, alta and 184 or 52, alta and "LEFT" or "RIGHT")
		if alta then
			b.nombre:SetPoint("TOPLEFT", 11, -7); b.info:SetPoint("TOPLEFT", 11, -23)
			b.barra = K.Barra(b, 184, 5); b.barra:SetPoint("BOTTOMLEFT", 11, 6)
		else b.nombre:SetPoint("LEFT", 10, 0); b.info:SetPoint("RIGHT", -10, 0) end
		function b:Pintar(luz)
			if p.seleccion == i then self:Fondo(.10, .27, .38, .95); self:Filo(C.acento[1], C.acento[2], C.acento[3], .75)
			else local k = luz and 1.5 or 1; self:Fondo(.085 * k, .125 * k, .18 * k, .88); self:Filo(.62, .80, 1, luz and .3 or .1) end
		end
		b:SetScript("OnEnter", function(self) self:Pintar(true) end)
		b:SetScript("OnLeave", function(self) self:Pintar() end)
		b:SetScript("OnClick", function() p.seleccion, p.elegida = i, true; PlaySound("igMainMenuOptionCheckBoxOn"); p:Refrescar() end)
		p.tarjetas[i] = b
	end
	local cab = K.Panel(p, 484, 92); cab:SetPoint("TOPLEFT", 214, 0)
	p.cab = cab
	p.nombre = K.Titulo(cab, 21); p.nombre:SetPoint("TOPLEFT", 16, -12)
	p.sub = K.Linea(cab, 11, C.tenue, 340); p.sub:SetPoint("TOPLEFT", 16, -39)
	p.nota = K.Linea(cab, 11, C.acento, 452); p.nota:SetPoint("BOTTOMLEFT", 16, 11)
	p.pct = K.Texto(cab, 26); p.pct:SetPoint("TOPRIGHT", -16, -11)
	p.pctSub = K.Texto(cab, 10, C.tenue); p.pctSub:SetPoint("TOPRIGHT", -16, -40)
	p.cabeceras = {}
	for i, c in ipairs(columnas) do
		local t = K.Linea(p, 11, C.tenue, anchoCasilla, "CENTER"); t:SetPoint("TOPLEFT", 214 + c[3], -100); t:SetText(c[2]); p.cabeceras[i] = t
	end
	for i = 1, filas do
		local f = CreateFrame("Button", nil, p); f:SetSize(484, altoFila); f:SetPoint("TOPLEFT", 214, -118 - (i - 1) * altoFila)
		local fondo = K.Liso(f, "BACKGROUND", 1, 1, 1, i % 2 == 0 and .03 or .008); fondo:SetAllPoints()
		local luz = K.Liso(f, "HIGHLIGHT", C.acento[1], C.acento[2], C.acento[3], .12); luz:SetAllPoints()
		f.nombre = K.Linea(f, 12, C.texto, columnas[1][3] - 16); f.nombre:SetPoint("LEFT", 12, 0)
		f.casillas = {}
		for k, c in ipairs(columnas) do
			local q = K.Panel(f, anchoCasilla, altoFila - 5, C.honda, 6); q:SetPoint("LEFT", c[3], 0)
			q.texto = K.Texto(q, 10); q.texto:SetPoint("CENTER")
			--- estado: nil no existe, 0 sin matar, n veces; ya = cobrado en el ID o en el día
			function q:Poner(n, ya)
				if not n then self:Hide() return end
				self:Show()
				if n == 0 then self:Fondo(unpack(C.honda)); self:Filo(.62, .80, 1, .10); self.texto:SetText("—"); self.texto:SetTextColor(.35, .43, .53)
				else
					local a = ya and C.acento or C.verde
					self:Fondo(a[1] * .28, a[2] * .28, a[3] * .28, 1); self:Filo(a[1], a[2], a[3], .8); self.texto:SetText("x" .. n); self.texto:SetTextColor(1, 1, 1)
				end
			end
			f.casillas[k] = q
		end
		f:SetScript("OnEnter", function(self) if self.jefe then tooltip(self, self.jefe) end end)
		f:SetScript("OnLeave", function() GameTooltip:Hide() end)
		p.filas[i] = f
	end
end
local function ColorDe(v) return v >= 1 and C.verde or v > 0 and C.oro or C.tenue end
local LEYENDA = K.Hex(C.verde, "Verde") .. ": derrotado.  " .. K.Hex(C.acento, "Azul") .. ": ya cobrado en tu %s.  Pasa el ratón por un jefe para ver tiempos y puntos."

-- bandas ------------------------------------------------------------------------
local function CrearBandas(p)
	p.seleccion = 8
	local columnas = {}
	for i, m in ipairs(RP.ORDEN_MODOS) do columnas[i] = { m, m, 232 + (i - 1) * 62 } end
	Armazon(p, RP.BANDAS, 15, 25, columnas, 56, TooltipJefe)
	local pie = K.Linea(p, 10, C.tenue, 484); pie:SetPoint("TOPLEFT", 214, -504); pie:SetText(format(LEYENDA, "ID"))
	p.cab:EnableMouse(true)
	p.cab:SetScript("OnEnter", function(self)
		local ids = RP:BloqueosDeBanda(RP.BANDAS[p.seleccion])
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
		GameTooltip:AddLine("IDs de banda activos", unpack(C.acento))
		if #ids == 0 then GameTooltip:AddLine("No tienes ID activo en esta banda.", .7, .7, .7) end
		for _, b in ipairs(ids) do
			GameTooltip:AddLine(" "); GameTooltip:AddLine(RP:TextoBloqueo(b), 1, 1, 1)
			for _, j in ipairs(RP:JefesEnBloqueo(b)) do GameTooltip:AddLine("   " .. j.nombre, unpack(C.verde)) end
		end
		GameTooltip:AddLine(" "); GameTooltip:AddLine("En 3.3.5 el ID no indica qué jefes cayeron: se muestran los que registró el addon.", .55, .6, .68, true)
		GameTooltip:Show()
	end)
	p.cab:SetScript("OnLeave", function() GameTooltip:Hide() end)
	function p:Refrescar()
		for i, b in ipairs(self.tarjetas) do
			local modo, n, total = RP:MejorModo(RP.BANDAS[i])
			b.info:SetText(modo and format("%d de %d  ·  %s", n, total, RP.MODOS[modo].nombre) or "Sin progreso")
			b.barra:Valor(n / total, ColorDe(n / total)); b:Pintar()
		end
		local banda = RP.BANDAS[self.seleccion]
		local modo, n, total = RP:MejorModo(banda)
		local c = ColorDe(n / total)
		self.nombre:SetText(banda.nombre); self.sub:SetText(format("%d %s  ·  %d RP de base por jefe", total, total == 1 and "jefe" or "jefes", banda.base))
		self.pct:SetText(floor(n / total * 100) .. " %"); self.pct:SetTextColor(unpack(c))
		self.pctSub:SetText(modo and "en " .. RP.MODOS[modo].nombre or "sin progreso")
		local partes = {}
		for _, b in ipairs(RP:BloqueosDeBanda(banda)) do
			partes[#partes + 1] = format("%d%s: %d/%d, quedan %s", b.tam, b.heroico and "H" or "", #RP:JefesEnBloqueo(b), total, RP:TiempoRestante(b.caduca - time()))
		end
		self.nota:SetText(#partes > 0 and "ID activo  ·  " .. table.concat(partes, "   ·   ") or "Sin ID activo")
		self.nota:SetTextColor(unpack(#partes > 0 and C.acento or C.tenue))
		for i, m in ipairs(RP.ORDEN_MODOS) do self.cabeceras[i]:SetAlpha(banda.modosSet[m] and 1 or 0) end
		for i, f in ipairs(self.filas) do
			local j = banda.jefes[i]; f.jefe = j
			if j then
				local peso = j.peso or 1
				f.nombre:SetText(j.nombre .. (peso >= 2 and K.Hex(C.naranja, "  final") or peso < 1 and K.Hex(C.tenue, "  menor") or ""))
				local pr = RP.char.progreso[j.id] or {}
				for k, m in ipairs(RP.ORDEN_MODOS) do f.casillas[k]:Poner(banda.modosSet[m] and (pr[m] and pr[m].k or 0) or nil, pr[m] and RP:JefeEnIDActual(j, m)) end
				f:Show()
			else f:Hide() end
		end
	end
end
K.Pagina(2, { "Bandas", "Tu progreso jefe a jefe en cada modo", 2, crear = CrearBandas })

-- mazmorras -----------------------------------------------------------------------
local function CrearMazmorras(p)
	p.seleccion = 1
	Armazon(p, RP.MAZMORRAS, 7, 25, { { "N", "Normal", 326 }, { "H", "Heroico", 402 } }, 68, TooltipJefeMaz)
	local pie = K.Linea(p, 10, C.tenue, 484); pie:SetPoint("TOPLEFT", 214, -298); pie:SetText(format(LEYENDA, "día"))
	local t = K.Tarjeta(p, 484, 200, "DUNGEONPOINTS", C.violeta); t:SetPoint("TOPLEFT", 214, -320)
	local blason = K.Blason(t, 62); blason:SetPoint("TOPLEFT", 14, -34)
	local pts = K.Texto(t, 23); pts:SetPoint("TOPLEFT", 88, -36)
	local rango = K.Texto(t, 13); rango:SetPoint("LEFT", pts, "RIGHT", 14, -2)
	local barra = K.Barra(t, 376, 10); barra:SetPoint("TOPLEFT", 88, -66)
	local falta = K.Linea(t, 10, C.tenue, 376); falta:SetPoint("TOPLEFT", 88, -82)
	local stats = K.Texto(t, 11); stats:SetPoint("TOPLEFT", 16, -108); stats:SetWidth(180); stats:SetSpacing(5)
	local R = RP.REGLAS_DP
	local reglas = K.Texto(t, 10, C.tenue); reglas:SetPoint("TOPLEFT", 206, -108); reglas:SetWidth(264); reglas:SetSpacing(4)
	reglas:SetText(format("%s x%s en heroico, x%s el último, +%d%% la primera vez.\n%s +%d x su valor.\n%s -%d DP    %s -%d DP", K.Hex(C.acento, "Jefe:"), R.heroico, R.final, R.primeraVez * 100,
		K.Hex(C.acento, "Mazmorra completa:"), R.completa, K.Hex(C.rojo, "Muerte:"), R.muerte, K.Hex(C.rojo, "Wipe:"), R.wipe))
	p.estado = K.Linea(t, 11, C.texto, 454); p.estado:SetPoint("BOTTOMLEFT", 16, 11)
	function p:Estado() self.estado:SetText(RP:TextoEstadoMazmorra()) end
	function p:Refrescar()
		local mz, visita = RP.char.mazmorras, RP:VisitaMazmorra()
		if not self.elegida and visita and visita.m and not visita.salida then self.seleccion = visita.m.orden end
		for i, b in ipairs(self.tarjetas) do
			local m = RP.MAZMORRAS[i]
			local nH, tH = RP:ConteoMazmorra(m, "H"); local nN, tN = RP:ConteoMazmorra(m, "N")
			b.info:SetText(nH > 0 and format("%d/%d H", nH, tH) or format("%d/%d", nN, tN))
			b.info:SetTextColor(unpack(ColorDe(nH >= tH and 1 or (nN + nH > 0) and .5 or 0))); b:Pintar()
		end
		local m = RP.MAZMORRAS[self.seleccion]
		local nH, tH = RP:ConteoMazmorra(m, "H"); local nN, tN = RP:ConteoMazmorra(m, "N")
		local v = nH > 0 and nH / tH or nN / tN
		self.nombre:SetText(m.nombre); self.sub:SetText(format("%d jefes  ·  %d DP por jefe  ·  dificultad %d de 5", m.total.H, m.base, m.nivel))
		self.pct:SetText(floor(v * 100) .. " %"); self.pct:SetTextColor(unpack(ColorDe(v)))
		self.pctSub:SetText(nH > 0 and "en heroico" or nN > 0 and "en normal" or "sin visitar")
		local c, mej, partes = (mz.completas or {})[m.clave] or {}, (mz.mejor or {})[m.clave] or {}, {}
		for _, q in ipairs({ { "N", "Normal" }, { "H", "Heroico" } }) do
			if (c[q[1]] or 0) > 0 then partes[#partes + 1] = format("%s x%d%s", q[2], c[q[1]], mej[q[1]] and " (" .. RP:Duracion(mej[q[1]]) .. ")" or "") end
		end
		self.nota:SetText(#partes > 0 and "Completada: " .. table.concat(partes, "  ·  ") or "Aún no la has completado en una sola visita")
		self.nota:SetTextColor(unpack(#partes > 0 and C.acento or C.tenue))
		for i, f in ipairs(self.filas) do
			local j = m.jefes[i]; f.jefe = j
			if j then
				f.nombre:SetText(j.nombre .. (j.final and K.Hex(C.naranja, "  final") or j.azar and K.Hex(C.tenue, "  al azar") or j.heroico and K.Hex(C.naranja, "  solo heroico") or ""))
				local pr = (mz.progreso or {})[j.id] or {}
				for k, q in ipairs({ "N", "H" }) do
					f.casillas[k]:Poner(not (q == "N" and j.heroico) and (pr[q] and pr[q].k or 0) or nil, (RP.char.premiadoDP[j.id .. "|" .. q] or 0) > time())
				end
				f:Show()
			else f:Hide() end
		end
		local dp = RP.char.dp or 0
		local i, r, sig = RP:RangoDP(dp)
		blason:Rango(r.color, i); pts:SetText(K.Miles(dp) .. " " .. K.Hex(C.tenue, "DP")); rango:SetText(K.Hex(r.color, r.nombre))
		barra:Valor(sig and (dp - r.min) / (sig.min - r.min) or 1, r.color)
		falta:SetText(sig and format("Faltan %s DP para %s", K.Miles(sig.min - dp), K.Hex(sig.color, sig.nombre)) or "Rango máximo de mazmorras")
		local completas, distintas = 0, 0
		for _, q in pairs(mz.completas or {}) do local n = (q.N or 0) + (q.H or 0); completas = completas + n; if n > 0 then distintas = distintas + 1 end end
		stats:SetText(format("Jefes derrotados: %d\nCompletas: %d (%d de %d)\nMuertes: %d   Wipes: %d", mz.jefes or 0, completas, distintas, #RP.MAZMORRAS, mz.muertes or 0, mz.wipes or 0))
		self:Estado()
	end
end
K.Pagina(3, { "Mazmorras", "DungeonPoints: cada jefe puntúa una vez al día", 3, crear = CrearMazmorras })
