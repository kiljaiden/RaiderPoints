--[[ RaiderPoints - UI/Inicio.lua
     Página de inicio: ficha con blasón de rango, mazmorras, gráfica de 14 días, próximos objetivos y récords. ]]
local ns = select(2, ...)
local RP, K = RaiderPoints, ns.Kit
local C = K.C
local format, floor, max, min = string.format, math.floor, math.max, math.min

--- Lo que aún puedes cobrar: por cada banda, en tu mejor modo (o 10 normal), y las heroicas de hoy
local function Objetivos()
	local lista, ch = {}, RP.char
	for i, banda in ipairs(RP.BANDAS) do
		local modo = RP:MejorModo(banda) or "10N"
		local n, pts, nuevos = 0, 0, 0
		for _, jefe in ipairs(banda.jefes) do
			if not RP:JefeEnIDActual(jefe, modo) then
				local v = RP:PuntosJefe(jefe, modo)
				if not (ch.progreso[jefe.id] and ch.progreso[jefe.id][modo]) then v = v * (1 + RP.REGLAS.primeraVez); nuevos = nuevos + 1 end
				n, pts = n + 1, pts + v
			end
		end
		local caduca
		for _, b in ipairs(RP:BloqueosDeBanda(banda)) do if b.tam == RP.MODOS[modo].tam then caduca = b.caduca end end
		if n > 0 then lista[#lista + 1] = { nombre = format("%s · %s", banda.nombre, RP.MODOS[modo].nombre), n = n, total = #banda.jefes, pts = pts, nuevos = nuevos,
			caduca = caduca, moneda = "RP", pagina = 2, sel = i, orden = (caduca and 100000 or 0) + pts } end
	end
	local n, pts, total = 0, 0, 0
	for _, m in ipairs(RP.MAZMORRAS) do
		for _, j in ipairs(m.jefes) do
			if j.final then
				total = total + 1
				if (ch.premiadoDP[j.id .. "|H"] or 0) <= time() then n = n + 1; pts = pts + RP:PuntosJefeMazmorra(j, "H") + m.base * RP.REGLAS_DP.completa * RP.REGLAS_DP.heroico end
			end
		end
	end
	if n > 0 then lista[#lista + 1] = { nombre = "Mazmorras heroicas de hoy", n = n, total = total, pts = pts, nuevos = 0, moneda = "DP", pagina = 3, maz = true, orden = 99999 } end
	table.sort(lista, function(a, b) return a.orden > b.orden end)
	return lista
end

local function Crear(p)
	-- ficha ------------------------------------------------------------------
	local h = K.Panel(p, 698, 160); h:SetPoint("TOPLEFT")
	local luz = K.Liso(h, "BORDER"); luz:SetPoint("TOPRIGHT", -6, -3); luz:SetPoint("BOTTOMRIGHT", -6, 3); luz:SetWidth(360)
	local foto = CreateFrame("Frame", nil, h); foto:SetSize(88, 88); foto:SetPoint("TOPLEFT", 16, -16)
	local aura = K.Img(foto, "Halo", "BACKGROUND", 136); aura:SetPoint("CENTER")
	local cara = foto:CreateTexture(nil, "ARTWORK"); cara:SetPoint("TOPLEFT", 6, -6); cara:SetPoint("BOTTOMRIGHT", -6, 6)
	local aro = K.Img(foto, "Aro", "OVERLAY"); aro:SetAllPoints()
	local nombre = K.Titulo(h, 27); nombre:SetPoint("TOPLEFT", 120, -13)
	local sub = K.Linea(h, 12, C.tenue, 400); sub:SetPoint("TOPLEFT", 120, -45)
	local pts = K.Texto(h, 28); pts:SetPoint("TOPLEFT", 120, -64)
	local falta = K.Linea(h, 11, C.tenue, 260, "RIGHT"); falta:SetPoint("TOPRIGHT", h, "TOPLEFT", 530, -77)
	local barra = K.Barra(h, 410, 14); barra:SetPoint("TOPLEFT", 120, -96)
	local pct = K.Texto(barra.encima, 10); pct:SetPoint("CENTER", 0, 0)
	local escalera, ancho = {}, (410 - (#RP.RANGOS - 1) * 3) / #RP.RANGOS
	for i, r in ipairs(RP.RANGOS) do
		local s = CreateFrame("Frame", nil, h); s:SetSize(ancho, 12); s:SetPoint("TOPLEFT", 120 + (i - 1) * (ancho + 3), -113)
		s.t = K.Liso(s); s.t:SetHeight(5); s.t:SetPoint("LEFT"); s.t:SetPoint("RIGHT")
		local sig = RP.RANGOS[i + 1]
		K.Ayuda(s, K.Hex(r.color, i .. ". " .. r.nombre), sig and format("De %s a %s RP", K.Miles(r.min), K.Miles(sig.min - 1)) or format("Desde %s RP", K.Miles(r.min)))
		escalera[i] = s
	end
	p.estado = K.Linea(h, 11, C.tenue, 510); p.estado:SetPoint("BOTTOMLEFT", 18, 12)
	local blason = K.Blason(h, 104); blason:SetPoint("TOPRIGHT", -30, -8)
	local rango = K.Titulo(h, 20); rango:SetPoint("TOP", blason, "BOTTOM", 0, 2); rango:SetJustifyH("CENTER")
	local sello = K.Texto(h, 10); sello:SetPoint("TOP", rango, "BOTTOM", 0, -3); sello:SetJustifyH("CENTER")
	local zs = CreateFrame("Frame", nil, h); zs:SetSize(150, 16); zs:SetPoint("CENTER", sello)
	K.Ayuda(zs, "Bóveda de datos", function() return RP:TextoBoveda() end)

	-- mazmorras ----------------------------------------------------------------
	local d = K.Tarjeta(p, 226, 150, "MAZMORRAS", C.violeta); d:SetPoint("TOPLEFT", 0, -168)
	local dBlason = K.Blason(d, 58); dBlason:SetPoint("TOPLEFT", 14, -34)
	local dPts = K.Texto(d, 21); dPts:SetPoint("TOPLEFT", 82, -36)
	local dRango = K.Linea(d, 12, C.texto, 138); dRango:SetPoint("TOPLEFT", 82, -62)
	local dHechas = K.Linea(d, 10, C.tenue, 138); dHechas:SetPoint("TOPLEFT", 82, -79)
	local dBarra = K.Barra(d, 198, 10); dBarra:SetPoint("TOPLEFT", 14, -104)
	local dFalta = K.Linea(d, 10, C.tenue, 200); dFalta:SetPoint("TOPLEFT", 14, -122)

	-- 14 días --------------------------------------------------------------------
	local g = K.Tarjeta(p, 464, 150, "ÚLTIMOS 14 DÍAS"); g:SetPoint("TOPLEFT", 234, -168)
	local gTotal = K.Texto(g, 11); gTotal:SetPoint("TOPRIGHT", -14, -13)
	local suelo = K.Liso(g, "ARTWORK", .62, .80, 1, .18); suelo:SetSize(436, 1); suelo:SetPoint("BOTTOMLEFT", 14, 28)
	local dias = {}
	for i = 1, 14 do
		local b = CreateFrame("Frame", nil, g); b:SetSize(30, 104); b:SetPoint("BOTTOMLEFT", 15 + (i - 1) * 31.2, 12)
		b.rp = K.Liso(b, "ARTWORK", unpack(C.acento)); b.rp:SetWidth(20); b.rp:SetPoint("BOTTOM", 0, 17)
		b.dp = K.Liso(b, "ARTWORK", unpack(C.violeta)); b.dp:SetWidth(20)
		b.dia = K.Texto(b, 9, C.tenue); b.dia:SetPoint("BOTTOM", 0, 1)
		K.Ayuda(b, function() return b.fecha end, function() return format("%+d RP   ·   %+d DP", b.vr or 0, b.vd or 0) end)
		dias[i] = b
	end

	-- objetivos --------------------------------------------------------------------
	local o = K.Tarjeta(p, 345, 194, "PUNTOS QUE PUEDES GANAR", C.oro); o:SetPoint("TOPLEFT", 0, -326)
	local filas = {}
	for i = 1, 4 do
		local f = K.Placa(CreateFrame("Button", nil, o), C.honda, true, 7); f:SetSize(325, 35); f:SetPoint("TOPLEFT", 10, -33 - (i - 1) * 39)
		f.nombre = K.Linea(f, 11, C.texto, 230); f.nombre:SetPoint("TOPLEFT", 10, -4)
		f.info = K.Linea(f, 10, C.tenue, 230); f.info:SetPoint("TOPLEFT", 10, -19)
		f.pts = K.Texto(f, 13, C.oro); f.pts:SetPoint("RIGHT", -10, 0)
		f:SetScript("OnEnter", function(self) self:Filo(C.oro[1], C.oro[2], C.oro[3], .6) end)
		f:SetScript("OnLeave", function(self) self:Filo(.62, .80, 1, .13) end)
		f:SetScript("OnClick", function(self)
			local q = self.dato
			if q.sel then RP.marco.paneles[q.pagina].seleccion = q.sel end
			RP:MostrarPestana(q.pagina)
		end)
		filas[i] = f
	end

	-- récords --------------------------------------------------------------------------
	local r = K.Tarjeta(p, 345, 194, "TU HISTORIA"); r:SetPoint("TOPLEFT", 353, -326)
	local datos = {}
	for i, q in ipairs({ { "Achievement_Boss_LichKing", "Jefes de banda" }, { "Ability_Rogue_FeignDeath", "Muertes y wipes" }, { "INV_Misc_PocketWatch_01", "Tiempo en banda" },
		{ "INV_Sword_04", "Jefe más derrotado" }, { "Spell_Nature_TimeStop", "Muerte más rápida" }, { "INV_Misc_Key_14", "Mazmorra favorita" },
		{ "INV_Misc_Gem_Variety_02", "Mayor premio" }, { "INV_Misc_Note_02", "Registrado desde" } }) do
		local y = -34 - (i - 1) * 19
		local ic = K.Icono(r, q[1], 15); ic:SetPoint("TOPLEFT", 14, y)
		local n = K.Linea(r, 11, C.tenue, 120); n:SetPoint("TOPLEFT", 36, y); n:SetText(q[2])
		datos[i] = K.Linea(r, 11, C.texto, 178, "RIGHT"); datos[i]:SetPoint("TOPRIGHT", -14, y)
	end

	function p:Estado() self.estado:SetText(RP.enMazmorra and RP:TextoEstadoMazmorra() or RP:TextoEstado()) end
	function p:Refrescar()
		local ch, yo = RP.char, UnitName("player")
		local claseLoc, clase = UnitClass("player")
		SetPortraitTexture(cara, "player")
		local cc = RAID_CLASS_COLORS[clase] or { r = 1, g = 1, b = 1 }
		nombre:SetText(yo); nombre:SetTextColor(cc.r, cc.g, cc.b)
		local top, guild = RP:PuestoMundial(yo), GetGuildInfo("player")
		sub:SetText((claseLoc or "") .. (guild and "  ·  <" .. guild .. ">" or "") .. (top and "  ·  " .. RP:TextoInsignia(top) or ""))
		local i, rr, sig = RP:Rango(ch.puntos)
		local c = rr.color
		aura:SetVertexColor(c[1], c[2], c[3], .7); aro:SetVertexColor(c[1], c[2], c[3])
		luz:SetGradientAlpha("HORIZONTAL", c[1], c[2], c[3], 0, c[1], c[2], c[3], .20)
		blason:Rango(c, i); rango:SetText(rr.nombre); rango:SetTextColor(unpack(c))
		pts:SetText(K.Miles(ch.puntos) .. " " .. K.Hex(C.tenue, "RP"))
		if sig then
			local v = (ch.puntos - rr.min) / (sig.min - rr.min)
			barra:Valor(v, c); pct:SetText(floor(v * 100) .. " %")
			falta:SetText("Faltan " .. K.Miles(sig.min - ch.puntos) .. " para " .. K.Hex(sig.color, sig.nombre))
		else barra:Valor(1, c); pct:SetText(""); falta:SetText("Rango máximo") end
		for k, s in ipairs(escalera) do
			local x = RP.RANGOS[k].color
			if k <= i then s.t:SetVertexColor(x[1], x[2], x[3], 1) else s.t:SetVertexColor(1, 1, 1, .09) end
		end
		local alterada = RP:EstadoBoveda() == "alterado"
		sello:SetText(alterada and "Datos alterados" or "Datos verificados"); sello:SetTextColor(unpack(alterada and C.rojo or C.verde))
		self:Estado()

		-- mazmorras
		local mz, dp = ch.mazmorras or {}, ch.dp or 0
		local di, dr, dsig = RP:RangoDP(dp)
		dBlason:Rango(dr.color, di); dPts:SetText(K.Miles(dp) .. " " .. K.Hex(C.tenue, "DP")); dRango:SetText(K.Hex(dr.color, dr.nombre))
		dBarra:Valor(dsig and (dp - dr.min) / (dsig.min - dr.min) or 1, dr.color)
		dFalta:SetText(dsig and format("Faltan %s para %s", K.Miles(dsig.min - dp), K.Hex(dsig.color, dsig.nombre)) or "Rango máximo")
		local completas, fav, favN = 0, nil, 0
		for clave, q in pairs(mz.completas or {}) do
			local n = (q.N or 0) + (q.H or 0)
			completas = completas + n
			if n > favN then fav, favN = RP.mazPorClave[clave], n end
		end
		dHechas:SetText(format("%d completas · %d jefes", completas, mz.jefes or 0))

		-- gráfica, premio y primera fecha
		local porDia, premio, primero, sr, sd = {}, nil, nil, 0, 0
		for _, e in ipairs(ch.historial) do
			local q = date("%Y%m%d", e.t)
			local x = porDia[q] or { 0, 0 }; porDia[q] = x
			x[1], x[2] = x[1] + (e.p or 0), x[2] + (e.dp or 0)
			if e.p and e.p > (premio or 0) then premio = e.p end
			if not primero or e.t < primero then primero = e.t end
		end
		local hoy, tope = date("*t"), 1
		local mediodia = time({ year = hoy.year, month = hoy.month, day = hoy.day, hour = 12 })
		for k, b in ipairs(dias) do
			local t = mediodia - (14 - k) * 86400
			local x = porDia[date("%Y%m%d", t)] or { 0, 0 }
			b.vr, b.vd, b.fecha = x[1], x[2], date("%d/%m/%Y", t)
			sr, sd = sr + x[1], sd + x[2]; tope = max(tope, max(0, x[1]) + max(0, x[2]))
			b.dia:SetText(date("%d", t)); b.dia:SetTextColor(unpack(k == 14 and C.acento or C.tenue))
		end
		for _, b in ipairs(dias) do
			local hr, hd = 74 * max(0, b.vr) / tope, 74 * max(0, b.vd) / tope
			b.rp:SetHeight(max(2, hr)); b.rp:SetAlpha(hr > 0 and 1 or .18)
			if hd > 0 then b.dp:SetHeight(max(2, hd)); b.dp:ClearAllPoints(); b.dp:SetPoint("BOTTOM", 0, 17 + (hr > 0 and max(2, hr) + 1 or 0)); b.dp:Show() else b.dp:Hide() end
		end
		gTotal:SetText(K.Hex(C.acento, format("%+d RP", sr)) .. "   " .. K.Hex(C.violeta, format("%+d DP", sd)))

		-- objetivos
		local lista = Objetivos()
		for k, f in ipairs(filas) do
			local q = lista[k]; f.dato = q
			if q then
				f.nombre:SetText(q.nombre); f.pts:SetText("+" .. K.Miles(q.pts) .. " " .. q.moneda)
				local info = format(q.maz and "%d de %d sin terminar hoy" or "%d de %d jefes sin cobrar", q.n, q.total)
				if q.nuevos > 0 then info = info .. " · " .. K.Hex(C.verde, q.nuevos .. " por primera vez") end
				if q.caduca then info = info .. " · " .. K.Hex(C.naranja, "ID: " .. RP:TiempoRestante(q.caduca - time())) end
				f.info:SetText(info); f:Show()
			else f:Hide() end
		end

		-- récords
		local mas, masN, rapido, rapidoJ, distintos, jefes = nil, 0, nil, nil, 0, 0
		for _, banda in ipairs(RP.BANDAS) do
			for _, jefe in ipairs(banda.jefes) do
				jefes = jefes + 1
				local pr = ch.progreso[jefe.id]
				if pr then
					distintos = distintos + 1
					local k = 0
					for _, m in pairs(pr) do
						k = k + (m.k or 0)
						if m.m and (not rapido or m.m < rapido) then rapido, rapidoJ = m.m, jefe.nombre end
						if m.f and (not primero or m.f < primero) then primero = m.f end
					end
					if k > masN then mas, masN = jefe.nombre, k end
				end
			end
		end
		local st = ch.stats
		datos[1]:SetText(format("%d · %d de %d distintos", st.kills or 0, distintos, jefes))
		datos[2]:SetText(format("%d · %d", st.muertes or 0, st.wipes or 0))
		datos[3]:SetText(RP:Duracion((st.minutos or 0) * 60))
		datos[4]:SetText(mas and format("%s (%d)", mas, masN) or "—")
		datos[5]:SetText(rapido and format("%s (%s)", rapidoJ, RP:Duracion(rapido)) or "—")
		datos[6]:SetText(fav and format("%s (%d)", fav.nombre, favN) or "—")
		datos[7]:SetText(premio and format("%+d RP", premio) or "—")
		datos[8]:SetText(primero and date("%d/%m/%Y", primero) or "—")
	end
end
K.Pagina(1, { "Inicio", "Tu rango, tu actividad y lo que te queda por cobrar", 1, crear = Crear })
