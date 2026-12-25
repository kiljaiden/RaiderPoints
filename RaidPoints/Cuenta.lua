if RaidPointsLite.reposo then return end --[[ RaiderPoints - Cuenta.lua (6.2)
     Base de datos por cuenta y sincronización automática entre addons, sin susurros.

     Cuenta: cada personaje deja su ficha firmada en RaidPointsLiteDB.personajes y sus apuntes de compañeros en
     RaidPointsLiteDB.apuntes. El personaje que uses comparte las fichas de todos, responde por todos y pide lo que le falte
     a cualquiera; lo de los otros espera en RaidPointsLiteDB.pendientes hasta que entres con ellos.

     Rutas, todas a la vez: grupo (mazmorra, banda o campo de batalla), hermandad y canal oculto. Cada ruta tiene su
     cola y su ritmo. Mensaje:  A~1~ficha;ficha;...~H     (H = acabo de llegar, contadme lo vuestro)
     Relevo: se pasan también fichas firmadas de terceros que lleven un rato sin oírse, y los conocidos.
     Conocidos: jugadores con puntos de los que solo hay un dato sin firma (versiones antiguas del addon). Van aparte:
     N~1~dato;dato;...   Quien los recibe los ve «Sin verificar» y nunca sustituyen a una ficha firmada.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
RaiderPoints = RaiderPoints or {}
local RP = RaiderPoints
local format, floor, max = string.format, math.floor, math.max
local DIA = 86400

RP.DB_DEFECTO.personajes = {}     -- [nombre-reino] = ficha
RP.DB_DEFECTO.apuntes = {}        -- [nombre-reino] = { apunte, ... }
RP.DB_DEFECTO.pendientes = {}     -- [nombre-reino] = { [clave] = { c, t, de, f } }
RP.DB_DEFECTO.entregado = {}      -- ["mio>otro"] = hora de lo último devuelto
RP.DB_DEFECTO.config.syncCuenta = true

local function Yo() return UnitName("player") end
local function Clave(nombre) return nombre .. "-" .. (GetRealmName() or "?") end
RP.ClavePersonaje = Clave

---------------------------------------------------------------------
-- Fichas
---------------------------------------------------------------------
-- texto que viaja: nombre,clase,rp,dp,jefes,progreso,alterado,hora  + ,firma
local function Texto(f)
	return table.concat({ f.nombre, f.clase or "", floor(f.p or 0), floor(f.dp or 0), floor(f.k or 0), (f.prog or ""):gsub(",", "+") .. "", f.alt and 1 or 0, floor(f.t or 0) }, ",")
end
local function Firmar(texto) local s = RP:SelloTestigo("ficha|" .. texto); return s and s:sub(1, 12) end

--- Deja en la cuenta la ficha y los apuntes del personaje actual (la bóveda comprueba antes que los datos son buenos)
function RP:GuardarFicha()
	local ch, clave, _, clase = RP.char, Clave(Yo()), UnitClass("player")
	local f = { nombre = Yo(), reino = GetRealmName(), clase = clase, p = ch.puntos, dp = ch.dp or 0, k = ch.stats.kills or 0, prog = RP:ResumenProgreso(),
		alt = ch.alterado and true or nil, t = time(), hermandad = GetGuildInfo("player"), minutos = ch.stats.minutos, maz = (ch.mazmorras or {}).jefes }
	f.f = Firmar(Texto(f))
	if not f.f then return end
	RP.db.personajes[clave] = f
	local copia = {}
	for i = max(1, #ch.registro - 500), #ch.registro do
		local e = ch.registro[i]
		if e.h and e.n and e.n ~= "" then copia[#copia + 1] = { c = e.c, t = e.t, n = e.n, h = e.h } end
	end
	RP.db.apuntes[clave] = copia
end

--- Tus personajes de este reino, el de más puntos primero
function RP:MisPersonajes()
	local l = {}
	for _, f in pairs(RP.db.personajes) do if f.reino == GetRealmName() then l[#l + 1] = f end end
	table.sort(l, function(a, b) if a.p ~= b.p then return a.p > b.p end return a.nombre < b.nombre end)
	return l
end
--- de esta cuenta de WoW
function RP:EsMio(nombre) local f = RP.db.personajes[Clave(nombre)]; return nombre == Yo() or f ~= nil and not f.externa end
--- de esta cuenta o de otra de este ordenador
function RP:EsDeCasa(nombre) return nombre == Yo() or RP.db.personajes[Clave(nombre)] ~= nil end

---------------------------------------------------------------------
-- Conocidos: jugadores que han raideado y de los que solo hay un dato sin firma
---------------------------------------------------------------------
local CADUCA = 60 * DIA                 -- lo mismo que dura la caché
local function FirmarConocido(texto) local s = RP:SelloTestigo("conocido|" .. texto); return s and s:sub(1, 12) end

--- Apunta el dato de otro si aquí no hay nada mejor. de: quién lo pasó (nil: lo oyó otra cuenta tuya)
local function Conocer(nombre, d, de)
	local p, dp, k, t = tonumber(d.p) or 0, tonumber(d.dp) or 0, tonumber(d.k) or 0, tonumber(d.t) or 0
	if type(nombre) ~= "string" or not nombre:match("^[^,;%s%d|~]+$") or RP:EsDeCasa(nombre) then return end
	-- solo gente con jefes hechos, con unos puntos posibles para esos jefes y con fecha creíble
	if k < 1 and dp < 1 or p < 0 or p > 500 * (k + 1) or dp > 1e6 or t < time() - CADUCA or t > time() + 7200 then return end
	local c = RP.db.cache[nombre]
	if c and (c.v or c.f or t <= (c.t or 0)) then return end
	local clase, prog = d.c, d.prog
	RP.db.cache[nombre] = { p = floor(p), dp = dp > 0 and floor(dp) or c and c.dp, k = floor(k), c = clase and RAID_CLASS_COLORS[clase] and clase or c and c.c,
		prog = type(prog) == "string" and prog:match("^[%w:,]*$") or "", t = math.min(t, time()), de = de }
	return true
end

--- Texto firmado de un conocido, o nil si no es de compartir
local function TextoConocido(nombre, c)
	if c.f or c.v == "falso" or c.v == "alterado" or nombre == Yo() then return end
	-- los tuyos con sello van en su propia ficha; los que aún no lo tienen salen como conocidos hasta que entres con ellos
	local mia = RP.db.personajes[Clave(nombre)]
	if mia and (mia.f or not RP.db.config.syncCuenta) then return end
	if (c.k or 0) < 1 and (c.dp or 0) < 1 or (c.t or 0) < time() - CADUCA then return end
	local x = Texto({ nombre = nombre, clase = c.c, p = c.p, dp = c.dp, k = c.k, prog = c.prog, t = c.t })
	local s = FirmarConocido(x)
	return s and x .. "," .. s
end

---------------------------------------------------------------------
-- Otras cuentas de este ordenador (Cuentas.lua, que rellena «Buscar cuentas.cmd»)
---------------------------------------------------------------------
-- Un addon no puede leer WTF: el programita copia los archivos tal cual y aquí se comprueba el sello de cada personaje.
local function Importar()
	local archivos = RP.archivos
	RP.archivos = nil
	if type(archivos) ~= "table" then return end
	local clases, bovedas = {}, {}
	for _, a in ipairs(archivos) do
		local db = type(a.db) == "table" and a.db or {}
		for n, c in pairs(type(db.cache) == "table" and db.cache or {}) do if type(c) == "table" and c.c and c.c ~= "" then clases[n] = c.c end end
		for _, f in pairs(type(db.personajes) == "table" and db.personajes or {}) do if f.clase then clases[f.nombre] = f.clase end end
		for k in pairs(type(db.boveda) == "table" and db.boveda or {}) do bovedas[k] = true end
	end
	local rechazados = 0
	for _, a in ipairs(archivos) do
		local propia = false
		for _, p in ipairs(a.p) do if p.nombre == Yo() and p.reino == GetRealmName() then propia = true end end
		for _, p in ipairs(a.p) do
			local k = p.nombre .. "-" .. p.reino
			local ch, hora = p[1], tonumber(p[2]) or 0
			if k ~= Clave(Yo()) then
				local f, registroOk, sellada = RP:FichaDeArchivo(p.nombre, p.reino, ch, math.min(hora, time()), bovedas[k])
				local ya = RP.db.personajes[k]
				if not f then rechazados = rechazados + 1
				elseif not ya or f.t >= ya.t or not ya.f then
					local suya = type(a.db) == "table" and a.db.personajes and a.db.personajes[k] or ya or {}
					f.clase = suya.clase or clases[p.nombre]
					f.hermandad = suya.hermandad
					f.externa = not propia or nil
					f.f = sellada and Firmar(Texto(f)) or nil
					RP.db.personajes[k] = f
					-- sus apuntes sirven para responder a otros; cada uno lleva su firma y se comprueba al usarlo
					if registroOk and type(ch.registro) == "table" then
						local copia = {}
						for _, e in ipairs(ch.registro) do if e.h and e.n and e.n ~= "" then copia[#copia + 1] = { c = e.c, t = e.t, n = e.n, h = e.h } end end
						RP.db.apuntes[k] = copia
					end
				end
			end
		end
		-- puntos que otra cuenta recogió para el personaje actual
		if not propia and type(a.db) == "table" and type(a.db.pendientes) == "table" then
			local mio = Clave(Yo())
			for c, x in pairs(a.db.pendientes[mio] or {}) do RP.db.pendientes[mio] = RP.db.pendientes[mio] or {}; RP.db.pendientes[mio][c] = RP.db.pendientes[mio][c] or x end
		end
		-- y los jugadores que esa cuenta conocía: con su ficha firmada o, si no la tienen, como conocidos
		if not propia and type(a.db) == "table" then
			for n, c in pairs(type(a.db.cache) == "table" and a.db.cache or {}) do
				if type(c) == "table" then
					if type(c.f) == "string" then RP:RecibirFichas(c.f) elseif c.v ~= "falso" and c.v ~= "alterado" then Conocer(n, c, type(c.de) == "string" and c.de or nil) end
				end
			end
		end
	end
	if rechazados > 0 then RP:Print(format("%d personajes de este ordenador no se han añadido: su sello no cuadra.", rechazados)) end
end

-- los demás personajes de la cuenta salen en el ranking como cualquier otro jugador
local function AlRanking()
	for _, f in ipairs(RP:MisPersonajes()) do
		local c = RP.db.cache[f.nombre]
		if f.nombre ~= Yo() and (not f.externa or not c or (c.t or 0) <= f.t) then RP.db.cache[f.nombre] = { p = f.p, dp = f.dp, k = f.k, c = f.clase, prog = f.prog, t = f.t, v = f.alt and "alterado" or f.f and "ok" or nil } end
	end
	RP.db.cache[Yo()] = nil
end

---------------------------------------------------------------------
-- Rutas y colas de envío
---------------------------------------------------------------------
local RUTAS = { "grupo", "hermandad", "canal" }
local RITMO = { grupo = .25, hermandad = .35, canal = 1.6 }        -- segundos entre mensajes (el canal cuenta como chat)
local HUECO = { grupo = 20, hermandad = 45, canal = 60 }          -- descanso entre presentaciones completas
local ESPERA = { grupo = 2, hermandad = 5, canal = 20 }            -- respuestas repartidas al azar para no hablar todos a la vez
local cola, proximo = { grupo = {}, hermandad = {}, canal = {} }, { grupo = 0, hermandad = 0, canal = 0 }

local function Abierta(r)
	if r == "grupo" then return RP:CanalGrupo() ~= nil end
	if r == "hermandad" then return RP:SyncHermandadActiva() and true or false end
	return RP:CanalListo()
end
function RP:RutasAbiertas() local l = {}; for _, r in ipairs(RUTAS) do if Abierta(r) then l[#l + 1] = r end end return l end
function RP:Emitir(r, msg) if #cola[r] < 200 then cola[r][#cola[r] + 1] = msg end end

local reparto = CreateFrame("Frame")
reparto:SetScript("OnUpdate", function()
	local ahora = GetTime()
	for _, r in ipairs(RUTAS) do
		if #cola[r] > 0 and ahora >= proximo[r] then
			if Abierta(r) then
				local msg = table.remove(cola[r], 1)
				proximo[r] = ahora + RITMO[r]
				if r == "grupo" then RP:Enviar(msg, RP:CanalGrupo()) elseif r == "hermandad" then RP:Enviar(msg, "GUILD") else RP:EnviarCanal(msg) end
			else cola[r] = {} end
		end
	end
end)
--- RAID/PARTY/BATTLEGROUND/GUILD -> ruta por la que llegó un mensaje
function RP:RutaDe(canal)
	if canal == "GUILD" then return "hermandad" end
	if canal == "RAID" or canal == "PARTY" or canal == "BATTLEGROUND" then return "grupo" end
end

---------------------------------------------------------------------
-- Presentarse y responder
---------------------------------------------------------------------
local oido = { grupo = {}, hermandad = {}, canal = {} }      -- [nombre] = cuándo se oyó su ficha por esa ruta
local function EnviarFichas(r, textos, hola, tipo)
	local m, msgs, cabeza = nil, {}, (tipo or "A") .. "~1~"
	for _, x in ipairs(textos) do
		if m and #m + #x + 1 <= 232 then m = m .. ";" .. x else if m then msgs[#msgs + 1] = m end m = cabeza .. x end
	end
	if m then msgs[#msgs + 1] = m .. (hola and "~H" or "") end
	for _, x in ipairs(msgs) do RP:Emitir(r, x) end
end

local pendiente, ultima = {}, {}
--- hola: pide a los demás que cuenten lo suyo. todo: todos tus personajes (si no, solo el actual). prisa: sin repartir
function RP:Presentarse(r, hola, todo, prisa)
	if not Abierta(r) then return end
	local p = pendiente[r]
	if p then
		p.hola, p.todo = p.hola or hola, p.todo or todo
		if not prisa then return end
		hola, todo = p.hola, p.todo          -- con prisa no se espera a lo que ya estaba en cola: lo sustituye
	end
	p = { hola = hola, todo = todo }; pendiente[r] = p
	local reparto, hueco = ESPERA[r], HUECO[r]
	if r == "canal" then
		-- cuanta más gente haya en el canal, más repartidas van las respuestas
		local n = 0
		for _, t in pairs(oido.canal) do if GetTime() - t < 1200 then n = n + 1 end end
		n = math.min(n, 240)
		reparto, hueco = max(reparto, n), hueco + n
	end
	local espera = prisa and .3 or .3 + math.random() * reparto
	if ultima[r] and not (prisa and hola) then espera = max(espera, ultima[r] + hueco - GetTime()) end
	RP:After(espera, function()
		if pendiente[r] ~= p then return end
		pendiente[r] = nil
		if not Abierta(r) then return end
		ultima[r] = GetTime()
		RP:GuardarFicha()
		RP:Emitir(r, RP:MensajeEstado())          -- para quien aún tenga una versión anterior
		local textos = {}
		for _, f in ipairs(RP:MisPersonajes()) do
			local x = Texto(f)
			-- una ficha tocada a mano no cuadra con su firma y no sale
			if (f.nombre == Yo() or p.todo and RP.db.config.syncCuenta and f.t > time() - 90 * DIA and (f.p > 0 or f.dp > 0)) and f.f and f.f == Firmar(x) then
				if f.nombre == Yo() then table.insert(textos, 1, x .. "," .. f.f) elseif #textos < 20 then textos[#textos + 1] = x .. "," .. f.f end
			end
		end
		EnviarFichas(r, textos, p.hola)
	end)
end
function RP:PresentarseEnTodas(hola, todo, prisa) for _, r in ipairs(RUTAS) do RP:Presentarse(r, hola, todo, prisa) end end

-- Fichas de terceros y conocidos que nadie haya dicho por aquí en la última media hora: al llegar alguien y cada cierto
-- tiempo. En el canal, que cuenta como chat, son pocos por turno y se habla mucho más repartido; al oírlos, los demás callan.
local TANDA, DESCANSO, ultimoRelevo = { grupo = 20, hermandad = 20, canal = 6 }, { grupo = 0, hermandad = 0, canal = 600 }, {}
local function Relevo(r)
	if pendiente["relevo" .. r] or ultimoRelevo[r] and GetTime() - ultimoRelevo[r] < DESCANSO[r] then return end
	pendiente["relevo" .. r] = true
	RP:After(r == "canal" and 20 + math.random() * 160 or 6 + math.random() * 14, function()
		pendiente["relevo" .. r] = nil
		if not Abierta(r) then return end
		ultimoRelevo[r] = GetTime()
		local l, con = {}, {}
		for nombre, c in pairs(RP.db.cache) do
			if c.f and c.t > time() - 30 * DIA and not RP:EsMio(nombre) and GetTime() - (oido[r][nombre] or -9999) > 1800 then l[#l + 1] = { nombre, c.t, c.f }
			elseif not c.f and GetTime() - (oido[r][nombre] or -9999) > 1800 then
				local x = TextoConocido(nombre, c)
				if x then con[#con + 1] = { nombre, c.t, x } end
			end
		end
		local function Mandar(lista, tipo)
			-- primero quien más tiempo lleva sin oírse, para que a todos les llegue el turno; a igualdad, el dato más nuevo
			-- (en el canal, al azar: así dos que hablen a la vez no dicen los mismos)
			for _, x in ipairs(lista) do x.oido = oido[r][x[1]] or -1; if r == "canal" then x[2] = math.random() end end
			table.sort(lista, function(a, b) if a.oido ~= b.oido then return a.oido < b.oido end if a[2] ~= b[2] then return a[2] > b[2] end return a[1] < b[1] end)
			local textos = {}
			for i = 1, math.min(#lista, TANDA[r]) do textos[i] = lista[i][3]; oido[r][lista[i][1]] = GetTime() end
			EnviarFichas(r, textos, nil, tipo)
		end
		Mandar(l); Mandar(con, "N")
	end)
end

--- Conocidos que pasa otro jugador
function RP:RecibirConocidos(de, texto, r)
	local nuevos
	for x in (texto or ""):gmatch("[^;]+") do
		local cuerpo, firma = x:match("^(.*),(%x+)$")
		local nombre, clase, p, dp, k, prog, _, t = (cuerpo or ""):match("^([^,%s%d|~]+),(%u*),(%d+),(%d+),(%d+),([%w:%+]*),([01]),(%d+)$")
		if nombre and firma == FirmarConocido(cuerpo) then
			local c = RP.db.cache[nombre]
			-- si aquí hay algo más nuevo o firmado no se da por dicho: así sale en el próximo relevo
			if r and (not c or not c.f and (c.t or 0) <= tonumber(t)) then oido[r][nombre] = GetTime() end
			nuevos = Conocer(nombre, { c = clase, p = p, dp = dp, k = k, prog = prog:gsub("%+", ",") .. "", t = t }, de) or nuevos
		end
	end
	if nuevos then RP:RefrescarUI() end
end

--- Fichas que llegan por una ruta. Cualquiera puede traerlas: lo que vale es la firma, no quien las trae
function RP:RecibirFichas(texto, bandera, r)
	for x in (texto or ""):gmatch("[^;]+") do
		local cuerpo, firma = x:match("^(.*),(%x+)$")
		local nombre, clase, p, dp, k, prog, alt, t = (cuerpo or ""):match("^([^,%s%d|~]+),(%u*),(%d+),(%d+),(%d+),([%w:%+]*),([01]),(%d+)$")
		p, dp, k, t = tonumber(p), tonumber(dp), tonumber(k), tonumber(t)
		if nombre and p <= 1e7 and dp <= 1e7 and t <= time() + 7200 and (clase == "" or RAID_CLASS_COLORS[clase]) and firma == Firmar(cuerpo) then
			if r then oido[r][nombre] = GetTime() end
			local c = RP.db.cache[nombre]
			-- lo más nuevo gana, y una ficha firmada gana a un dato sin verificar; el minuto de margen es por los relojes
			if not RP:EsMio(nombre) and (not c or not c.v or t >= (c.t or 0) - 60) then
				-- una cuenta tuya conectada a la vez trae datos más nuevos que los de su archivo
				local mia = RP.db.personajes[Clave(nombre)]
				if mia and t > mia.t then mia.p, mia.dp, mia.k, mia.prog, mia.t, mia.alt, mia.f = p, dp, k, prog:gsub("%+", ",") .. "", t, alt == "1" or nil, firma; mia.clase = clase end
				RP.db.cache[nombre] = { p = p, dp = dp, k = k, c = clase ~= "" and clase or c and c.c, prog = prog:gsub("%+", ",") .. "", t = math.min(t, time()), v = alt == "1" and "alterado" or "ok", f = x }
			end
		end
	end
	if bandera == "H" and r then RP:Presentarse(r, false, true); Relevo(r) end
	RP:RefrescarUI()
end

---------------------------------------------------------------------
-- Las órdenes de siempre, ahora por todas las rutas
---------------------------------------------------------------------
function RP:DifundirEstado() RP:PresentarseEnTodas(false, false) end
function RP:SincronizarGrupo() RP:Presentarse("grupo", true, true, true) end
function RP:SincronizarHermandad()
	if not RP:SyncHermandadActiva() then return false end
	RP:Presentarse("hermandad", true, true, true)
	return true
end
function RP:DifundirCanal(inmediato) RP:Presentarse("canal", inmediato, true, inmediato) end
local ultimoManual
function RP:SincronizarTodo()
	if ultimoManual and GetTime() - ultimoManual < 15 then RP:Print("Acabo de sincronizar. Espera unos segundos.") return end
	ultimoManual = GetTime()
	if RP:CanalGlobalActivo() and not RP:CanalListo() then RP:UnirseCanal() end
	if IsInGuild() then GuildRoster() end
	local nombres, l = { grupo = "tu grupo", hermandad = "tu hermandad", canal = "el canal global" }, {}
	for _, r in ipairs(RP:RutasAbiertas()) do l[#l + 1] = nombres[r] end
	if #l == 0 then RP:Print("No hay con quién sincronizar: entra en un grupo o activa la hermandad o el ranking global en Opciones.") return end
	RP:PresentarseEnTodas(true, true, true)
	RP:Print(format("Sincronizando %d personajes con %s...", RP.db.config.syncCuenta and #RP:MisPersonajes() or 1, table.concat(l, ", ")))
end

--- Personajes por los que se pregunta en Recuperar.lua (el actual primero)
function RP:NombresCuenta()
	local l = { Yo() }
	if RP.db.config.syncCuenta then for _, f in ipairs(RP:MisPersonajes()) do if f.nombre ~= Yo() and not f.externa and #l < 14 then l[#l + 1] = f.nombre end end end
	return l
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function()
	RP:GuardarFicha(); Importar(); AlRanking()
	RP:After(15, function() RP:AplicarPendientes() end)
	-- repaso automático cada 10 minutos; el canal lleva su propio latido (Canal.lua)
	RP:Cada(600, function() RP:Presentarse("grupo", false, true); RP:Presentarse("hermandad", false, true); for _, r in ipairs(RUTAS) do Relevo(r) end end)
	RP:Cada(1800, function() RP:PedirRecuperacion() end)
end)
