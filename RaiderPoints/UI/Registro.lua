--[[ RaiderPoints - UI/Registro.lua
     Historial, medallas (se calculan con tus datos, no se guardan aparte) y opciones. ]]
local ns = select(2, ...)
local RP, K = RaiderPoints, ns.Kit
local C = K.C
local format, floor, min, max = string.format, math.floor, math.min, math.max

-- historial ------------------------------------------------------------------------
local TIPO = {
	kill = { "Jefe", "Achievement_Boss_LichKing" }, wipe = { "Wipe", "Spell_Shadow_DeathScream" }, muerte = { "Muerte", "Ability_Rogue_FeignDeath" },
	tiempo = { "Tiempo", "INV_Misc_PocketWatch_01" }, mazmorra = { "Mazmorra", "INV_Misc_Key_14" }, ajuste = { "Ajuste", "INV_Misc_Wrench_01" },
}
local function CrearHistorial(p)
	p.filtro = "todo"
	local lista
	local seg = K.Segmentos(p, { { "Todo", "todo" }, { "Bandas", "bandas" }, { "Mazmorras", "mazmorra" }, { "Pérdidas", "perdidas" } }, 88, function(v) p.filtro = v; lista.desde = 0; p:Refrescar() end)
	seg:SetPoint("TOPLEFT"); seg:Elegir("todo")
	local res = K.Linea(p, 12, C.tenue, 320, "RIGHT"); res:SetPoint("TOPRIGHT", -14, -8)
	lista = K.Lista(p, 698, 15, 32, function(f)
		f.icono = f:CreateTexture(nil, "ARTWORK"); f.icono:SetSize(20, 20); f.icono:SetPoint("LEFT", 8, 0); f.icono:SetTexCoord(.08, .92, .08, .92)
		f.tipo = K.Linea(f, 11, C.tenue, 66); f.tipo:SetPoint("LEFT", 38, 0)
		f.texto = K.Linea(f, 12, C.texto, 390); f.texto:SetPoint("LEFT", 108, 0)
		f.fecha = K.Linea(f, 11, C.tenue, 90, "RIGHT"); f.fecha:SetPoint("RIGHT", -92, 0)
		f.pts = K.Linea(f, 13, C.texto, 76, "RIGHT"); f.pts:SetPoint("RIGHT", -10, 0)
		function f:alEntrar()
			GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:AddLine(self.dato.texto or "", 1, 1, 1, true)
			GameTooltip:AddLine(date("%d/%m/%Y %H:%M", self.dato.t), .6, .66, .74); GameTooltip:Show()
		end
	end, function(f, d)
		local dp = d.dp ~= nil and (d.p or 0) == 0
		local v = dp and d.dp or d.p or 0
		local t = TIPO[d.tipo] or TIPO.ajuste
		f.icono:SetTexture("Interface\\Icons\\" .. t[2]); f.tipo:SetText(t[1]); f.texto:SetText(d.texto or "")
		f.fecha:SetText(date("%d/%m  %H:%M", d.t)); f.pts:SetText(format("%+d %s", v, dp and "DP" or "RP"))
		f.pts:SetTextColor(unpack(v < 0 and C.rojo or v == 0 and C.tenue or dp and C.violeta or C.verde))
	end)
	lista:SetPoint("TOPLEFT", 0, -40)
	local vacio = K.Texto(p, 13, C.tenue); vacio:SetPoint("TOP", 0, -240); vacio:SetText("Aún no hay nada aquí. Entra en una banda o mazmorra y se irá llenando solo.")
	function p:Refrescar()
		local h, datos, sr, sd, limite = RP.char.historial, {}, 0, 0, time() - 7 * 86400
		local f = self.filtro
		for i = #h, 1, -1 do
			local e = h[i]
			if f == "todo" or f == "mazmorra" and e.tipo == "mazmorra" or f == "bandas" and e.tipo ~= "mazmorra" or f == "perdidas" and (e.p or 0) + (e.dp or 0) < 0 then datos[#datos + 1] = e end
			if e.t >= limite then sr, sd = sr + (e.p or 0), sd + (e.dp or 0) end
		end
		lista:Poner(datos)
		if #datos == 0 then vacio:Show() else vacio:Hide() end
		res:SetText("Últimos 7 días:  " .. K.Hex(sr < 0 and C.rojo or C.verde, format("%+d RP", sr)) .. "   " .. K.Hex(C.violeta, format("%+d DP", sd)))
	end
end
K.Pagina(5, { "Historial", "Todo lo que has ganado y perdido, firmado por la bóveda", 5, crear = CrearHistorial })

-- medallas ---------------------------------------------------------------------------
local function Banda(clave, modo)
	local n, b = 0, RP.bandaPorClave[clave]
	for _, j in ipairs(b.jefes) do local pr = RP.char.progreso[j.id]; if pr and (not modo or pr[modo]) then n = n + 1 end end
	return n, #b.jefes
end
local function Mazmorras(modo)
	local distintas, total = 0, 0
	for _, q in pairs((RP.char.mazmorras or {}).completas or {}) do
		local n = modo and (q[modo] or 0) or (q.N or 0) + (q.H or 0)
		total = total + n; if n > 0 then distintas = distintas + 1 end
	end
	return distintas, total
end
local function Racha()
	local n, mejor = 0, 0
	for _, e in ipairs(RP.char.historial) do
		if e.tipo == "kill" then n = n + 1; mejor = max(mejor, n) elseif e.tipo == "wipe" or e.tipo == "muerte" then n = 0 end
	end
	return mejor
end
local MEDALLAS = {
	{ "Primera sangre", "Derrota a tu primer jefe de banda", "Ability_Warrior_BloodFrenzy", function() return RP.char.stats.kills, 1 end },
	{ "Cazajefes", "Derrota a 100 jefes de banda", "Ability_Hunter_SniperShot", function() return RP.char.stats.kills, 100 end },
	{ "Verdugo de Rasganorte", "Derrota a 500 jefes de banda", "INV_Axe_09", function() return RP.char.stats.kills, 500 end },
	{ "Necrópolis en silencio", "Todos los jefes de Naxxramas", "INV_Misc_Bone_Skull_02", function() return Banda("naxx") end },
	{ "Secretos de los titanes", "Todos los jefes de Ulduar", "Spell_Nature_Lightning", function() return Banda("uld") end },
	{ "Campeón del Coliseo", "Todos los jefes de la Prueba del Cruzado", "INV_Sword_04", function() return Banda("toc") end },
	{ "Caída del Rey", "Todos los jefes de Corona de Hielo", "Achievement_Boss_LichKing", function() return Banda("icc") end },
	{ "Luz en la oscuridad", "Corona de Hielo completa en heroico", "INV_Helmet_06", function() local a, t = Banda("icc", "10H"); return max(a, (Banda("icc", "25H"))), t end },
	{ "Cazador de dragones", "Todos los jefes del Sagrario Rubí", "INV_Misc_Head_Dragon_01", function() return Banda("rs") end },
	{ "Coleccionista", "Todos los jefes de banda del addon", "INV_Misc_Book_11", function() local n, t = 0, 0; for _, b in ipairs(RP.BANDAS) do local x, y = Banda(b.clave); n, t = n + x, t + y end return n, t end },
	{ "Turista de Rasganorte", "Completa cada mazmorra una vez", "INV_Misc_Map_01", function() return (Mazmorras()), #RP.MAZMORRAS end },
	{ "Guía heroico", "Completa cada mazmorra en heroico", "INV_Misc_Key_13", function() return (Mazmorras("H")), #RP.MAZMORRAS end },
	{ "Rutina diaria", "Completa 100 mazmorras", "INV_Misc_Key_14", function() return select(2, Mazmorras()), 100 end },
	{ "Media vida aquí", "Pasa 100 horas en banda", "INV_Misc_PocketWatch_01", function() return floor((RP.char.stats.minutos or 0) / 60), 100 end },
	{ "Racha limpia", "10 jefes seguidos sin morir ni wipes", "Spell_Holy_DivineIntervention", function() return Racha(), 10 end },
	{ "Edad de oro", "Alcanza el rango Oro", "INV_Misc_Coin_01", function() return RP.char.puntos, RP.RANGOS[6].min end },
	{ "Leyenda viva", "Alcanza el rango Leyenda", "Spell_Holy_ChampionsBond", function() return RP.char.puntos, RP.RANGOS[#RP.RANGOS].min end },
	{ "Entre los grandes", "Entra en los 10 mejores del ranking", "INV_Misc_Gem_Variety_02", function() return RP.char.mejorTop and 1 or 0, 1 end },
}
local function CrearMedallas(p)
	local cartas = {}
	for i, m in ipairs(MEDALLAS) do
		local f = K.Panel(p, 226, 80); f:SetPoint("TOPLEFT", ((i - 1) % 3) * 236, -floor((i - 1) / 3) * 88)
		f.halo = K.Img(f, "Halo", "BORDER", 84); f.halo:SetPoint("CENTER", f, "LEFT", 34, 4); f.halo:SetVertexColor(C.oro[1], C.oro[2], C.oro[3], .6)
		f.icono = K.Icono(f, m[3], 38); f.icono:SetPoint("CENTER", f, "LEFT", 34, 4)
		f.nombre = K.Linea(f, 12, C.texto, 152); f.nombre:SetPoint("TOPLEFT", 66, -10); f.nombre:SetText(m[1])
		local d = K.Texto(f, 10, C.tenue); d:SetPoint("TOPLEFT", 66, -26); d:SetWidth(152); d:SetHeight(26); d:SetJustifyV("TOP"); d:SetText(m[2])
		f.barra = K.Barra(f, 96, 6); f.barra:SetPoint("BOTTOMLEFT", 66, 11)
		f.n = K.Linea(f, 10, C.tenue, 56, "RIGHT"); f.n:SetPoint("BOTTOMRIGHT", -8, 7)
		cartas[i] = f
	end
	function p:Refrescar()
		local hechas = 0
		for i, f in ipairs(cartas) do
			local n, meta = MEDALLAS[i][4]()
			n = min(n or 0, meta)
			local si = n >= meta
			if si then hechas = hechas + 1; f.halo:Show(); f:Fondo(.17, .14, .07, .92); f:Filo(C.oro[1], C.oro[2], C.oro[3], .55); f.nombre:SetTextColor(unpack(C.oro)); f.n:SetText("Lograda")
			else f.halo:Hide(); f:Fondo(unpack(C.placa)); f:Filo(.62, .80, 1, .10); f.nombre:SetTextColor(unpack(C.texto)); f.n:SetText(K.Miles(n) .. "/" .. (meta >= 10000 and floor(meta / 1000) .. "k" or K.Miles(meta))) end
			f.icono:SetDesaturated(not si); f.icono:SetAlpha(si and 1 or .55)
			f.barra:Valor(n / meta, si and C.oro or C.acento)
		end
		RP.marco.frase:SetText(format("%d de %d conseguidas", hechas, #cartas))
	end
end
K.Pagina(7, { "Medallas", "", 7, crear = CrearMedallas })

-- opciones -----------------------------------------------------------------------------
local function CrearOpciones(p)
	local t = K.Tarjeta(p, 345, 316, "PREFERENCIAS"); t:SetPoint("TOPLEFT")
	local lista = {}
	for i, o in ipairs({
		{ "Puntos en el tooltip", "RP, rango y progreso al pasar el ratón", "tooltip" },
		{ "Botón del minimapa", "Clic: abrir. Clic derecho: opciones", "minimapa", function() RP:VerMinimapa() end },
		{ "Avisos en pantalla", "Al ganar o perder puntos y subir de rango", "notificaciones" },
		{ "Mensajes en el chat", "Escribe cada jefe, wipe o muerte", "avisarChat" },
		{ "Compartir con la hermandad", "Envía tus puntos a los conectados", "syncHermandad", function(v) if v then RP:SincronizarHermandad() end end },
		{ "Ranking global", "Canal oculto con todos los que usan el addon", "syncGlobal", function(v) if v then RP:UnirseCanal() else RP:SalirCanal() end end },
		{ "Compartir toda mi cuenta", "Envía también tus otros personajes", "syncCuenta" },
		{ "Modo depuración", "Mensajes técnicos del detector de jefes", "debug" },
	}) do
		local s = K.Interruptor(t, 317, o[1], o[2], function() return RP.db.config[o[3]] and true or false end, function(v) RP.db.config[o[3]] = v; if o[4] then o[4](v) end end)
		s:SetPoint("TOPLEFT", 14, -33 - (i - 1) * 35); lista[i] = s
	end
	local r = K.Tarjeta(p, 345, 316, "REGLAS DE PUNTUACIÓN"); r:SetPoint("TOPLEFT", 353, 0)
	local R = RP.REGLAS
	local tx = K.Texto(r, 11); tx:SetPoint("TOPLEFT", 16, -36); tx:SetWidth(314); tx:SetSpacing(5)
	local function A(s) return K.Hex(C.acento, s) end
	tx:SetText(table.concat({
		A("Jefe:") .. " valor de la banda x peso del jefe x modo.",
		format("10N x%s  ·  25N x%s  ·  10H x%s  ·  25H x%s", R.multModo["10N"], R.multModo["25N"], R.multModo["10H"], R.multModo["25H"]),
		format("%s +%d%%.  %s +%d%% por dragón vivo.", A("Primera vez:"), R.primeraVez * 100, A("Sartharion:"), R.porDragon * 100),
		A("Una vez por ID:") .. " cada jefe puntúa una vez por modo en cada ID.",
		format("%s +%d RP cada %d minutos, sin estar ausente.", A("Tiempo en banda:"), R.tiempoPuntos, R.tiempoMinutos),
		format("%s -%d RP.   %s -%d RP.", K.Hex(C.rojo, "Muerte en un jefe:"), R.muerte, K.Hex(C.rojo, "Wipe:"), R.wipe),
		"", K.Hex(C.tenue, "Las reglas son iguales para todos, así las puntuaciones se pueden comparar."),
	}, "\n"))
	local d = K.Tarjeta(p, 698, 196, "TUS DATOS Y LA BÓVEDA", C.verde); d:SetPoint("TOPLEFT", 0, -324)
	local info = K.Texto(d, 11); info:SetPoint("TOPLEFT", 16, -36); info:SetWidth(470); info:SetSpacing(5)
	local nota = K.Texto(d, 10, C.tenue); nota:SetPoint("BOTTOMLEFT", 16, 13); nota:SetWidth(470); nota:SetSpacing(2)
	nota:SetText("Los datos de tus compañeros completan los tuyos: si jugaste con ellos y tu addon no lo registró, esos RP y DP se suman solos. Todo va firmado, así que nadie puede regalarse puntos.")
	local function B(i, texto, fn, estilo, ayuda) K.Boton(d, texto, 176, 30, fn, estilo, ayuda):SetPoint("TOPRIGHT", -14, -34 - (i - 1) * 37) end
	B(1, "Sincronizar ahora", function() RP:SincronizarTodo() end, "fuerte")
	B(2, "Comprobar la bóveda", function()
		local ok, rota = RP:ComprobarBoveda()
		if ok then RP:Print("|cff4de673Bóveda en orden:|r el historial está firmado y los puntos cuadran.")
		else RP:Print("|cffff5959La bóveda no cuadra|r" .. (rota and " (entrada " .. rota .. ")" or "") .. ". Se revisará al volver a entrar.") end
		RP:RefrescarUI()
	end, nil, "Revisa la firma de cada entrada del historial y que tus puntos cuadren con ella.")
	B(3, "Recuperar puntos", function() RP:PedirRecuperacion(true) end, nil, "Pregunta a tu grupo, a tu hermandad y al canal global si te vieron en algún jefe o mazmorra que tu addon no registró. Lo que falte se suma a tus RP o DP. También se hace solo al entrar.")
	function p:Refrescar()
		for _, s in ipairs(lista) do s:Pintar() end
		local ch, otros = RP.char, 0
		for _ in pairs(RP.db.cache) do otros = otros + 1 end
		local devueltos = 0
		for _, e in ipairs(ch.registro) do if e.r then devueltos = devueltos + 1 end end
		local estado, intentos = RP:EstadoBoveda()
		info:SetText(format("Puntos: %s   ·   %s\nHistorial: %d entradas   ·   Jugadores conocidos: %d\nRecuperado gracias a otros (45 días): %d jefes y mazmorras\nBóveda: %s   ·   Cambios bloqueados en esta sesión: %d",
			K.Hex(C.acento, K.Miles(ch.puntos) .. " RP"), K.Hex(C.violeta, K.Miles(ch.dp or 0) .. " DP"), #ch.historial, otros, devueltos,
			estado == "alterado" and K.Hex(C.rojo, "datos alterados") or K.Hex(C.verde, "intacta"), intentos))
	end
end
K.Pagina(6, { "Opciones", "Preferencias, reglas y protección de tus datos", 6, crear = CrearOpciones })
