--[[ RaiderPoints - UI/Personajes.lua
     Todos los personajes de la cuenta: puntos, progreso y lo que tienen pendiente de recoger. ]]
local ns = select(2, ...)
local RP, K = RaiderPoints, ns.Kit
local C = K.C
local format = string.format

local function Crear(p)
	local tot = {}
	for i, q in ipairs({ { "RP EN TOTAL", C.acento }, { "DP EN TOTAL", C.violeta }, { "JEFES DE BANDA", C.oro } }) do
		local t = K.Tarjeta(p, 226, 72, q[1], q[2]); t:SetPoint("TOPLEFT", (i - 1) * 236, 0)
		tot[i] = K.Texto(t, 24, q[2]); tot[i]:SetPoint("BOTTOMLEFT", 22, 11)
	end
	local lista = K.Lista(p, 698, 8, 50, function(f)
		f.clase = f:CreateTexture(nil, "ARTWORK"); f.clase:SetSize(32, 32); f.clase:SetPoint("LEFT", 9, 0)
		f.nombre = K.Linea(f, 14, C.texto, 190); f.nombre:SetPoint("TOPLEFT", 52, -7)
		f.sub = K.Linea(f, 10, C.tenue, 190); f.sub:SetPoint("TOPLEFT", 52, -27)
		f.escudo = K.Blason(f, 30); f.escudo:SetPoint("LEFT", 250, 0)
		f.rp = K.Linea(f, 14, C.texto, 90); f.rp:SetPoint("TOPLEFT", 288, -7)
		f.rango = K.Linea(f, 10, C.tenue, 90); f.rango:SetPoint("TOPLEFT", 288, -27)
		f.dp = K.Linea(f, 14, C.texto, 110); f.dp:SetPoint("TOPLEFT", 384, -7)
		f.rangoDP = K.Linea(f, 10, C.tenue, 120); f.rangoDP:SetPoint("TOPLEFT", 384, -27)
		f.prog = K.Linea(f, 11, C.texto, 165, "RIGHT"); f.prog:SetPoint("TOPRIGHT", -10, -8)
		f.visto = K.Linea(f, 10, C.tenue, 165, "RIGHT"); f.visto:SetPoint("TOPRIGHT", -10, -27)
	end, function(f, d)
		local yo = d.nombre == UnitName("player")
		f.elegida = yo
		K.IconoClase(f.clase, d.clase); f.nombre:SetText(RP:ColorClase(d.clase) .. d.nombre .. "|r")
		f.sub:SetText(d.hermandad and "<" .. d.hermandad .. ">" or d.externa and "Otra de tus cuentas" or "")
		local i, r = RP:Rango(d.p); local _, q = RP:RangoDP(d.dp)
		f.escudo:Rango(r.color, i); f.rp:SetText(K.Miles(d.p) .. K.Hex(C.tenue, " RP")); f.rango:SetText(K.Hex(r.color, r.nombre))
		f.dp:SetText(K.Miles(d.dp) .. K.Hex(C.tenue, " DP")); f.rangoDP:SetText(K.Hex(q.color, q.nombre))
		f.prog:SetText(RP:TextoProgreso(d.prog, 1) or "Sin progreso")
		local n = 0
		for _ in pairs(RP.db.pendientes[RP.ClavePersonaje(d.nombre)] or {}) do n = n + 1 end
		f.visto:SetText(yo and K.Hex(C.verde, "Jugando ahora") or not d.f and K.Hex(C.oro, "Entra una vez para compartirlo") or n > 0 and not d.externa and K.Hex(C.oro, "Entra con él: puntos por recoger") or "Hace " .. RP:TiempoRestante(time() - d.t))
	end)
	lista:SetPoint("TOPLEFT", 0, -82)
	local nota = K.Texto(p, 11, C.tenue); nota:SetPoint("TOPLEFT", 4, -488); nota:SetWidth(530); nota:SetSpacing(3)
	nota:SetText("El personaje que uses comparte los puntos de todos. Para añadir tus otras cuentas de este ordenador, abre «Buscar cuentas.cmd» en la carpeta del addon y vuelve a entrar.")
	K.Boton(p, "Sincronizar", 140, 30, function() RP:SincronizarTodo() end, "fuerte", "Envía todos tus personajes por tu grupo, tu hermandad y el canal global, y pide lo de los demás."):SetPoint("TOPRIGHT", 0, -488)
	function p:Refrescar()
		RP:GuardarFicha()
		local l = RP:MisPersonajes()
		local a, b, c = 0, 0, 0
		for _, f in ipairs(l) do a, b, c = a + f.p, b + f.dp, c + f.k end
		tot[1]:SetText(K.Miles(a)); tot[2]:SetText(K.Miles(b)); tot[3]:SetText(K.Miles(c))
		lista:Poner(l)
		RP.marco.frase:SetText(#l == 1 and "Un personaje tuyo en este reino" or format("%d personajes tuyos en este reino", #l))
	end
end
K.Pagina(8, { "Mi cuenta", "", 9, crear = Crear })
