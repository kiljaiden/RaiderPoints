if RaidPointsLite.reposo then return end --[[ RaiderPoints - Recuperar.lua (6.1)
     Los datos de tus compañeros completan los tuyos. Cada addon apunta quién estaba delante en cada jefe y en cada
     mazmorra completa. Si tu addon no lo registró (se cerró el juego, no lo tenías puesto...), preguntas a tu grupo, a tu
     hermandad y al canal global, y quien te vio allí te lo devuelve firmado. Lo que falte se suma a tus RP o DP.

     Límites, para que no sirva para regalar puntos:
       - solo cuenta lo que un addon registró de verdad contigo delante, con la firma de la bóveda;
       - lo que ya tienes no se repite, y siguen valiendo «una vez por semana» en banda y «una vez al día» en mazmorras;
       - no se aceptan testimonios de quien tiene los datos alterados, ni de hace más de 30 días.

     Se pregunta y se responde por todos los personajes de la cuenta. Nunca por susurro: siempre por grupo,
     hermandad o canal, y si otro ya contestó lo mismo, tu addon se calla.
     Mensajes:  Q2~1~todo~nombre,nombre            pregunta
                J2~1~clave,hora,firma;...~nombre   respuesta para ese personaje
     Clave: idJefe/modo, o bien c/mazmorra/modo si es una mazmorra completa.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
RaiderPoints = RaiderPoints or {}
local RP = RaiderPoints
local format, floor, abs = string.format, math.floor, math.abs

local DIA, SEMANA = 86400, 7 * 86400
local VALE, GUARDA = 30 * DIA, 45 * DIA      -- edad máxima que se acepta y que se conserva
local RECIENTE = 600                         -- lo de hace nada aún lo puede registrar tu propio addon
local MAX_ENVIO = 120

RP.CHAR_DEFECTO.registro = {}     -- { c = clave, t = hora, n = ",nombre,nombre,", h = firma } o { c, t, r = quién te lo devolvió }

local function Yo() return UnitName("player") end
local function FirmaApunte(e, de) return RP:SelloTestigo("apunte|" .. (de or Yo()) .. "|" .. e.c .. "|" .. e.t .. "|" .. (e.n or "")) end
local function FirmaEnvio(de, para, c, t) return RP:SelloTestigo("envio|" .. de .. "|" .. para .. "|" .. c .. "|" .. t) end

---------------------------------------------------------------------
-- Apuntar: quién estaba delante
---------------------------------------------------------------------
local vistos, vistosEn = {}, nil      -- compañeros de grupo que has visto cerca en esta mazmorra
local function MirarGrupo()
	if not RP.enMazmorra then return end
	local v = RP:VisitaMazmorra()
	if v ~= vistosEn then vistosEn = v; wipe(vistos) end
	for i = 1, GetNumPartyMembers() do
		if UnitIsVisible("party" .. i) then vistos[UnitName("party" .. i) or ""] = true end
	end
end

local function Presentes()
	local n = {}
	if GetNumRaidMembers() > 0 then
		local gente, zona = {}, nil
		for i = 1, GetNumRaidMembers() do
			local nombre, _, _, _, _, _, z, online = GetRaidRosterInfo(i)
			if nombre then gente[#gente + 1] = { nombre, z, online }; if nombre == Yo() then zona = z end end
		end
		-- quien está en la banda pero en otra zona no cuenta
		for _, g in ipairs(gente) do if g[1] ~= Yo() and g[3] and g[2] == zona then n[#n + 1] = g[1] end end
	else
		MirarGrupo()
		for i = 1, GetNumPartyMembers() do
			local nombre = UnitName("party" .. i)
			if nombre and UnitIsConnected("party" .. i) and vistos[nombre] then n[#n + 1] = nombre end
		end
	end
	return #n > 0 and "," .. table.concat(n, ",") .. "," or ""
end

--- La llaman el registro de jefes de banda y el de mazmorras. clave = "idJefe|modo" o "c|mazmorra|modo"
function RP:AnotarTestigos(clave)
	local e = { c = clave:gsub("|", "/"), t = time(), n = Presentes() }
	e.h = FirmaApunte(e)
	table.insert(RP.char.registro, e)
end

---------------------------------------------------------------------
-- Preguntar
---------------------------------------------------------------------
local pedido, manualAhora, ultimoPedido = nil, false, nil
local recibidos, ultimoRecibo = {}, 0

function RP:PedirRecuperacion(manual)
	local ahora = GetTime()
	if ultimoPedido and ahora - ultimoPedido < (manual and 30 or 300) then
		if manual then RP:Print("Ya he preguntado hace un momento. Espera unos segundos.") end
		return
	end
	ultimoPedido, pedido, manualAhora = ahora, ahora, manual
	wipe(recibidos); ultimoRecibo = 0
	RequestRaidInfo()
	local msg, donde = "Q2~1~" .. (manual and "1" or "0") .. "~" .. table.concat(RP:NombresCuenta(), ","), {}
	local nombres = { grupo = "tu grupo", hermandad = "tu hermandad", canal = "el canal global" }
	for _, r in ipairs(RP:RutasAbiertas()) do RP:Emitir(r, msg); donde[#donde + 1] = nombres[r] end
	if manual then
		RP:Print(#donde > 0 and "Preguntando a " .. table.concat(donde, ", ") .. " si te vieron en algún jefe que te falte. Tarda cerca de un minuto."
			or "No hay a quién preguntar: entra en un grupo o activa la hermandad o el ranking global en Opciones.")
	end
	if #donde == 0 then return end
	-- se espera a que dejen de llegar respuestas y se aplican todas juntas, de la más antigua a la más nueva
	local vueltas = 0
	local function Revisar()
		vueltas = vueltas + 1
		if vueltas < 30 and (vueltas < 5 or GetTime() - ultimoRecibo < 12) then RP:After(6, Revisar) return end
		local lista = {}
		for _, r in pairs(recibidos) do lista[#lista + 1] = r end
		wipe(recibidos); pedido = nil
		RP:AplicarRecuperados(lista)
	end
	RP:After(6, Revisar)
end

---------------------------------------------------------------------
-- Responder a quien pregunta
---------------------------------------------------------------------
local ultimaEntrega, dicho = {}, {}      -- dicho["para|clave|hora"]: respuestas oídas hace menos de dos minutos
local function Dicho(para, c, t) for i = -1, 1 do if GetTime() - (dicho[para .. "|" .. c .. "|" .. floor(t / 480) + i] or -999) < 120 then return true end end end
local function Decir(para, c, t) dicho[para .. "|" .. c .. "|" .. floor(t / 480)] = GetTime() end

function RP:ResponderRecuperacion(quien, todo, nombres, ruta)
	local ahora = GetTime()
	if RP:EsMio(quien) or ultimaEntrega[quien] and ahora - ultimaEntrega[quien] < 30 then return end
	ultimaEntrega[quien] = ahora
	if nombres == nil or nombres == "" then nombres = quien end
	RP:After(2 + math.random() * 14, function()
		-- apuntes de este personaje y de los demás de tu cuenta
		local fuentes = { { Yo(), RP.char.registro } }
		for _, f in ipairs(RP:MisPersonajes()) do
			if f.nombre ~= Yo() then fuentes[#fuentes + 1] = { f.nombre, RP.db.apuntes[RP.ClavePersonaje(f.nombre)] or {} } end
		end
		local quedan = MAX_ENVIO
		for para in nombres:gmatch("[^,]+") do
			local m
			for _, q in ipairs(fuentes) do
				local marca, hasta = q[1] .. ">" .. para, nil
				local desde = todo and 0 or RP.db.entregado[marca] or 0
				for _, e in ipairs(q[2]) do
					if quedan <= 0 then break end
					if e.n and e.t > desde and e.t > time() - VALE and e.t < time() - RECIENTE and e.n:find("," .. para .. ",", 1, true) then
						hasta = e.t
						local firma = not Dicho(para, e.c, e.t) and e.h and e.h == FirmaApunte(e, q[1]) and FirmaEnvio(Yo(), para, e.c, e.t)
						if firma then
							Decir(para, e.c, e.t); quedan = quedan - 1
							local x = format("%s,%d,%s", e.c, e.t, firma)
							if m and #m + #x + #para + 2 <= 235 then m = m .. ";" .. x else
								if m then RP:Emitir(ruta, m .. "~" .. para) end
								m = "J2~1~" .. x
							end
						end
					end
				end
				if hasta then RP.db.entregado[marca] = hasta end
			end
			if m then RP:Emitir(ruta, m .. "~" .. para) end
		end
	end)
end

---------------------------------------------------------------------
-- Recibir y aplicar
---------------------------------------------------------------------
-- "icc_x/25N" -> { tipo = "R", jefe, modo } · "m_x_y/H" -> { tipo = "D", jefe, modo } · "c/x/H" -> { tipo = "C", maz, modo }
local function Leer(c)
	local maz, modoC = c:match("^c/([%w_]+)/([NH])$")
	if maz then local m = RP.mazPorClave[maz]; return m and { tipo = "C", maz = m, modo = modoC } end
	local id, modo = c:match("^([%w_]+)/(%w+)$")
	if not id then return nil end
	local j = RP.jefePorId[id]
	if j then return j.banda.modosSet[modo] and { tipo = "R", jefe = j, modo = modo } or nil end
	j = RP.mazJefePorId[id]
	if j and (modo == "H" or modo == "N" and not j.heroico) then return { tipo = "D", jefe = j, modo = modo } end
end

function RP:RecibirRecuperado(de, texto, para)
	if not texto then return end
	if not para or para == "" then para = Yo() end
	local v, mio = RP:VerificacionDe(de), RP:EsMio(para)
	for c, t, firma in texto:gmatch("([^,;]+),(%d+),(%x+)") do
		t = tonumber(t)
		if not mio then Decir(para, c, t)
		elseif v ~= "alterado" and v ~= "falso" and t <= time() - RECIENTE / 2 and t > time() - VALE and Leer(c) and firma == FirmaEnvio(de, para, c, t) then
			-- varios testigos del mismo jefe: cada reloj va un poco distinto, basta con uno
			local clave = c .. "|" .. floor(t / 60)
			if para == Yo() then
				if pedido then recibidos[clave] = recibidos[clave] or { c = c, t = t, de = de }; ultimoRecibo = GetTime() end
			else
				-- es de otro personaje de tu cuenta: espera a que entres con él
				local k = RP.ClavePersonaje(para)
				RP.db.pendientes[k] = RP.db.pendientes[k] or {}
				RP.db.pendientes[k][clave] = RP.db.pendientes[k][clave] or { c = c, t = t, de = de, f = firma }
				ultimoRecibo = GetTime()
			end
		end
	end
end

--- Al entrar: lo que otro personaje de la cuenta te recogió (se vuelve a comprobar la firma)
function RP:AplicarPendientes()
	local k, lista = RP.ClavePersonaje(Yo()), {}
	for _, x in pairs(RP.db.pendientes[k] or {}) do
		if type(x) == "table" and x.t and x.t > time() - VALE and Leer(x.c or "") and x.f == FirmaEnvio(x.de or "", Yo(), x.c, x.t) then lista[#lista + 1] = x end
	end
	RP.db.pendientes[k] = nil
	if #lista > 0 then RP:AplicarRecuperados(lista) end
end

-- a qué semana de banda o a qué día de mazmorra pertenece una hora (según los reinicios del servidor)
local function MismaSemana(a, b)
	for _, q in ipairs(RP.bloqueos) do if not q.extendido then RP.db.reinicioSemana = q.caduca % SEMANA end end
	local r = RP.db.reinicioSemana
	if not r then return abs(a - b) < 6.5 * DIA end
	return floor((a - r) / SEMANA) == floor((b - r) / SEMANA)
end
local function ProximoReinicio()
	local r = GetQuestResetTime and GetQuestResetTime() or 0
	if not r or r <= 0 or r > DIA then r = DIA end
	return time() + r
end
local function MismoDia(a, b, r) return floor((a - r) / DIA) == floor((b - r) / DIA) end

-- horas de todo lo que ya tienes: tu registro y, para bandas, también tu historial (que es anterior)
local function LoMio()
	local mio, porNombre = {}, {}
	local function Poner(c, t) mio[c] = mio[c] or {}; table.insert(mio[c], t) end
	for _, e in ipairs(RP.char.registro) do Poner(e.c, e.t) end
	for id, j in pairs(RP.jefePorId) do porNombre[j.nombre] = id end
	for _, e in ipairs(RP.char.historial) do
		if e.tipo == "kill" and e.texto and not e.texto:find("[recuperado", 1, true) then
			local nombre, modo = e.texto:match("^(.-) %((%d%d[NH])%)")
			if porNombre[nombre or ""] then Poner(porNombre[nombre] .. "/" .. modo, e.t) end
		end
	end
	return mio, Poner
end

function RP:AplicarRecuperados(lista)
	local ch, mio, Poner = RP.char, LoMio()
	local reinicio = ProximoReinicio()
	-- antes de estas fechas no se puede saber si ya lo tenías: no se acepta
	local desdeD = ch.registroDesde or 0
	local desdeR = 0
	if (ch.ancla or "0") ~= "0" and ch.historial[1] then desdeR = math.min(ch.historial[1].t, desdeD > 0 and desdeD or time()) end
	table.sort(lista, function(a, b) return a.t < b.t end)
	local n, rp, dp, gente = 0, 0, 0, {}
	RP.sinAvisos = true      -- un solo aviso al final, no uno por jefe
	local ok, err = pcall(function()
		for _, x in ipairs(lista) do
			local q = Leer(x.c)
			local banda = q.tipo == "R"
			local tengo, cobrado = x.t < (banda and desdeR or desdeD), false
			for _, t in ipairs(mio[x.c] or {}) do
				if abs(t - x.t) < (banda and 7200 or 480) then tengo = true end
				if banda and MismaSemana(t, x.t) or not banda and MismoDia(t, x.t, reinicio) then cobrado = true end
			end
			if not tengo then
				Poner(x.c, x.t)
				table.insert(ch.registro, { c = x.c, t = x.t, r = x.de })
				n = n + 1; gente[x.de] = true
				local cuando = format("[recuperado de %s, %s]", x.de, date("%d/%m %H:%M", x.t))
				local viejo = x.c:gsub("/", "|")
				if q.tipo == "C" then
					local d = ch.mazmorras
					d.completas[q.maz.clave] = d.completas[q.maz.clave] or {}
					d.completas[q.maz.clave][q.modo] = (d.completas[q.maz.clave][q.modo] or 0) + 1
					if not cobrado then
						dp = dp + RP:SumarDP(q.maz.base * RP.REGLAS_DP.completa * (q.modo == "H" and RP.REGLAS_DP.heroico or 1), "mazmorra",
							format("%s completa (%s) %s", q.maz.nombre, RP.MODOS_DP[q.modo], cuando))
					end
				else
					local prog = banda and ch.progreso or ch.mazmorras.progreso
					prog[q.jefe.id] = prog[q.jefe.id] or {}
					local p = prog[q.jefe.id][q.modo]
					local primera = p == nil
					if not p then p = { k = 0, f = x.t }; prog[q.jefe.id][q.modo] = p end
					p.k = p.k + 1
					if x.t > (p.u or 0) then p.u = x.t end
					if x.t < (p.f or x.t) then p.f = x.t end
					if banda then ch.stats.kills = (ch.stats.kills or 0) + 1 else ch.mazmorras.jefes = (ch.mazmorras.jefes or 0) + 1 end
					if not cobrado then
						local texto = format("%s (%s) %s", q.jefe.nombre, banda and q.modo or RP.MODOS_DP[q.modo], cuando)
						if banda then rp = rp + RP:SumarPuntos(RP:PuntosJefe(q.jefe, q.modo) * (primera and 1 + RP.REGLAS.primeraVez or 1), "kill", texto)
						else dp = dp + RP:SumarDP(RP:PuntosJefeMazmorra(q.jefe, q.modo) * (primera and 1 + RP.REGLAS_DP.primeraVez or 1), "mazmorra", texto) end
					end
				end
				-- que no se vuelva a cobrar en este mismo ID o en este mismo día
				if banda then
					for _, b in ipairs(RP:BloqueosDeBanda(q.jefe.banda)) do
						if b.tam == RP.MODOS[q.modo].tam and x.t > b.caduca - SEMANA then ch.premiado[viejo] = b.caduca end
					end
				elseif MismoDia(x.t, time(), reinicio) then ch.premiadoDP[viejo] = reinicio end
			end
		end
	end)
	RP.sinAvisos = nil
	if n > 0 then
		table.sort(ch.registro, function(a, b) return a.t < b.t end)
		local nombres = {}
		for g in pairs(gente) do nombres[#nombres + 1] = g end
		table.sort(nombres)
		local quienes = #nombres > 3 and format("%s, %s y %d más", nombres[1], nombres[2], #nombres - 2) or table.concat(nombres, ", ")
		RP:Print(format("|cff4de673Recuperado: +%d RP y +%d DP|r de %d apuntes que te faltaban, gracias a %s.", rp, dp, n, quienes))
		RP:Notificar(format("+%d RP  ·  +%d DP recuperados", rp, dp), "Gracias a " .. quienes, { .4, .92, .55 })
	elseif manualAhora then RP:Print("Nadie conectado tiene jefes ni mazmorras tuyos que te falten.") end
	manualAhora = false
	RP:RefrescarUI()
	if not ok then geterrorhandler()(err) end
end

---------------------------------------------------------------------
-- Cuándo se pregunta solo: al entrar, al unirte a un grupo o salir de él, y al volver a una banda
---------------------------------------------------------------------
local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function()
	RP:After(45, function() RP:PedirRecuperacion() end)
	RP:Cada(10, MirarGrupo)
end)

--- Se llama al cargar, antes de cerrar la bóveda: quita lo caducado
function RP:LimpiarRegistro(ch)
	local quedan, limite = {}, time() - GUARDA
	for _, e in ipairs(ch.registro) do if type(e) == "table" and type(e.c) == "string" and (tonumber(e.t) or 0) > limite then quedan[#quedan + 1] = e end end
	ch.registro = quedan
	ch.entregado = nil
	for k, t in pairs(RP.db.entregado) do if t < limite then RP.db.entregado[k] = nil end end
end
