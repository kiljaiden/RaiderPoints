--[[ RaiderPoints - UI/Ranking.lua
     Clasificación con la ficha del jugador elegido, comparada con la tuya. ]]
local ns = select(2, ...)
local RP, K = RaiderPoints, ns.Kit
local C = K.C
local format = string.format
local SELLO = K.SELLO

local function Crear(p)
	p.filtro, p.porDP, p.conectados, p.texto = "banda", false, false, ""
	local lista
	local function Volver() lista.desde = 0; p:Refrescar() end
	local filtro = K.Segmentos(p, { { "Grupo", "banda" }, { "Hermandad", "hermandad" }, { "Todos", "todos" } }, 84, function(v) p.filtro = v; Volver() end)
	filtro:SetPoint("TOPLEFT"); filtro:Elegir("banda")
	local tipo = K.Segmentos(p, { { "RP", false }, { "DP", true } }, 44, function(v) p.porDP = v; Volver() end)
	tipo:SetPoint("TOPLEFT", 266, 0); tipo:Elegir(false)
	local campo = K.Campo(p, 150, "Buscar jugador", function(t) p.texto = t; if lista then Volver() end end); campo:SetPoint("TOPLEFT", 368, 0)
	local con = K.Interruptor(p, 160, "Solo conectados", nil, function() return p.conectados end, function(v) p.conectados = v; Volver() end)
	con:SetPoint("TOPLEFT", 534, -1); con:Pintar()

	lista = K.Lista(p, 446, 15, 31, function(f)
		f.pos = K.Linea(f, 13, C.tenue, 34, "CENTER"); f.pos:SetPoint("LEFT", 4, 0)
		f.clase = f:CreateTexture(nil, "ARTWORK"); f.clase:SetSize(20, 20); f.clase:SetPoint("LEFT", 42, 0)
		f.punto = K.Img(f, "Disco", "OVERLAY", 8); f.punto:SetPoint("BOTTOMRIGHT", f.clase, 3, -2)
		f.nombre = K.Linea(f, 12, C.texto, 172); f.nombre:SetPoint("LEFT", 70, 0)
		f.sello = f:CreateTexture(nil, "OVERLAY"); f.sello:SetSize(13, 13); f.sello:SetPoint("LEFT", 244, 0)
		f.pts = K.Linea(f, 13, C.texto, 62, "RIGHT"); f.pts:SetPoint("LEFT", 256, 0)
		f.escudo = K.Blason(f, 20); f.escudo:SetPoint("LEFT", 326, 0)
		f.rango = K.Linea(f, 11, C.tenue, 80); f.rango:SetPoint("LEFT", 350, 0)
		f:SetScript("OnClick", function(self) p.elegido = self.dato.nombre; p:Refrescar() end)
	end, function(f, d)
		local v = p.porDP and d.dp or not p.porDP and d.p or nil
		f.elegida = d.nombre == p.elegido
		f.pos:SetText(v and d.pos or "—")
		f.pos:SetTextColor(unpack(v and ({ C.oro, { .82, .86, .92 }, { .88, .58, .34 } })[d.pos] or C.tenue))
		K.IconoClase(f.clase, d.clase)
		f.punto:SetVertexColor(unpack(d.online and C.verde or { .32, .36, .43 }))
		local top = d.p and not p.porDP and RP:PuestoMundial(d.nombre)
		f.nombre:SetText(RP:ColorClase(d.clase) .. d.nombre .. "|r" .. (top and "  " .. RP:TextoInsignia(top) or d.nombre ~= UnitName("player") and RP:EsDeCasa(d.nombre) and K.Hex(C.acento, "  tuyo") or ""))
		if d.p then f.sello:SetTexture(SELLO[K.SelloDe(d)][3]); f.sello:Show() else f.sello:Hide() end
		if v then
			local i, r = (p.porDP and RP.RangoDP or RP.Rango)(RP, v)
			f.pts:SetText(K.Miles(v)); f.pts:SetTextColor(unpack(r.color)); f.escudo:Rango(r.color, i); f.escudo:Show(); f.rango:SetText(r.nombre)
		else f.pts:SetText("?"); f.pts:SetTextColor(unpack(C.tenue)); f.escudo:Hide(); f.rango:SetText("sin datos") end
	end)
	lista:SetPoint("TOPLEFT", 0, -38)
	local pie = K.Linea(p, 11, C.tenue, 440); pie:SetPoint("TOPLEFT", 4, -507)

	-- ficha del elegido ------------------------------------------------------------
	local t = K.Panel(p, 244, 398); t:SetPoint("TOPLEFT", 454, -38)
	local escudo = K.Blason(t, 78); escudo:SetPoint("TOP", 0, -14)
	local nombre = K.Titulo(t, 20); nombre:SetPoint("TOP", 0, -96); nombre:SetJustifyH("CENTER")
	local rango = K.Texto(t, 12); rango:SetPoint("TOP", 0, -121); rango:SetJustifyH("CENTER")
	local sello = K.Texto(t, 10); sello:SetPoint("TOP", 0, -139); sello:SetJustifyH("CENTER")
	local zs = CreateFrame("Frame", nil, t); zs:SetSize(180, 16); zs:SetPoint("CENTER", sello)
	K.Ayuda(zs, function() return SELLO[p.sello or "nada"][1] end, function() return SELLO[p.sello or "nada"][2] end)
	local cy, ce = K.Linea(t, 10, C.tenue, 62, "RIGHT"), K.Linea(t, 10, C.tenue, 62, "RIGHT")
	ce:SetPoint("TOPLEFT", 96, -162); cy:SetPoint("TOPLEFT", 166, -162); cy:SetText("Tú")
	local comp = {}
	for i, n in ipairs({ "RP", "DP", "Jefes" }) do
		local y = -180 - (i - 1) * 24
		local r = K.Liso(t, "ARTWORK", 1, 1, 1, .04); r:SetSize(220, 21); r:SetPoint("TOPLEFT", 12, y)
		local e = K.Texto(t, 11, C.tenue); e:SetPoint("TOPLEFT", 18, y - 5); e:SetText(n)
		local a, b = K.Linea(t, 12, C.texto, 72, "RIGHT"), K.Linea(t, 12, C.texto, 72, "RIGHT")
		a:SetPoint("TOPLEFT", 86, y - 3); b:SetPoint("TOPLEFT", 156, y - 3)
		comp[i] = { a, b }
	end
	local progT = K.Texto(t, 10, C.tenue); progT:SetPoint("TOPLEFT", 16, -262); progT:SetText("MEJORES BANDAS")
	local prog = K.Texto(t, 11); prog:SetPoint("TOPLEFT", 16, -278); prog:SetWidth(214); prog:SetSpacing(5)
	local edad = K.Linea(t, 10, C.tenue, 214); edad:SetPoint("BOTTOMLEFT", 16, 12)
	local sync = K.Boton(p, "Sincronizar", 119, 30, function() RP:SincronizarTodo() end, "fuerte", "Pide los datos al día a tu grupo, a tu hermandad conectada y al canal global."); sync:SetPoint("TOPLEFT", 454, -444)
	local exp = K.Boton(p, "Exportar", 119, 30, function()
		RP:MostrarExportar(RP:TextoExportar(p.datos or {}, ({ banda = "Grupo", hermandad = "Hermandad", todos = "Todos" })[p.filtro]))
	end, nil, "Copia la clasificación como texto, por ejemplo para Discord."); exp:SetPoint("TOPLEFT", 579, -444)
	local rival = K.Texto(p, 11, C.tenue); rival:SetPoint("TOPLEFT", 456, -484); rival:SetWidth(240); rival:SetSpacing(3)

	function p:Refrescar()
		local datos, yo = RP:DatosRanking(self.filtro, self.conectados, self.texto, self.porDP), UnitName("player")
		self.datos = datos
		local campoV, con_, mi, el, delante = self.porDP and "dp" or "p", 0, nil, nil, nil
		for _, d in ipairs(datos) do
			if d[campoV] then con_ = con_ + 1 end
			if d.nombre == yo then mi = d elseif not mi and d[campoV] then delante = d end
			if d.nombre == self.elegido then el = d end
		end
		el = el or mi or datos[1]
		self.elegido = el and el.nombre
		lista:Poner(datos)
		pie:SetText((mi and "Tu puesto: " .. K.Hex(C.acento, "#" .. mi.pos) or "No sales en este filtro") .. "   ·   " .. con_ .. " con datos")
		if mi and delante and mi[campoV] then
			rival:SetText(format("Para alcanzar a %s te faltan %s.", RP:ColorClase(delante.clase) .. delante.nombre .. "|r", K.Hex(C.oro, K.Miles(delante[campoV] - mi[campoV]) .. (self.porDP and " DP" or " RP"))))
		else rival:SetText(mi and mi.pos == 1 and con_ > 1 and K.Hex(C.oro, "Vas en cabeza.") or "") end
		if not el then t:Hide() return end
		t:Show()
		local v = el[campoV]
		local i, r = (self.porDP and RP.RangoDP or RP.Rango)(RP, v or 0)
		escudo:Rango(v and r.color or { .4, .45, .52 }, v and i or "?")
		nombre:SetText(RP:ColorClase(el.clase) .. el.nombre .. "|r"); rango:SetText(v and K.Hex(r.color, r.nombre) or "Sin datos todavía")
		self.sello = K.SelloDe(el)
		if el.p then sello:SetText(SELLO[self.sello][1]); sello:SetTextColor(unpack(SELLO[self.sello][4])); zs:Show() else sello:SetText(""); zs:Hide() end
		ce:SetText(el.nombre)
		local mios = { RP.char.puntos, RP.char.dp or 0, RP.char.stats.kills or 0 }
		for k, x in ipairs({ el.p or false, el.dp or false, el.k or false }) do
			comp[k][1]:SetText(x and K.Miles(x) or "?"); comp[k][2]:SetText(K.Miles(mios[k]))
			local a = x or 0
			comp[k][1]:SetTextColor(unpack(x and a > mios[k] and C.verde or C.texto)); comp[k][2]:SetTextColor(unpack(x and mios[k] > a and C.verde or C.texto))
		end
		prog:SetText(((RP:TextoProgreso(el.prog, 3) or "Sin progreso de banda"):gsub("  ", "\n")))
		local c = RP.db.cache[el.nombre]
		edad:SetText(el.nombre == yo and "Eres tú" or c and c.t and "Actualizado hace " .. RP:TiempoRestante(time() - c.t) .. (c.de and ", por " .. c.de or "") or "No usa RaiderPoints o falta sincronizar")
	end
end
K.Pagina(4, { "Ranking", "Pulsa un jugador para compararte con él", 4, crear = Crear })
