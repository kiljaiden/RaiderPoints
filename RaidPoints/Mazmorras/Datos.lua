if RaidPointsLite.reposo then return end -- RaiderPoints - Mazmorras/Datos.lua (5.0)
-- DungeonPoints: las 16 mazmorras de Rasganorte. IDs de criatura y gritos de fin sacados de los
-- módulos DBM-Party-WotLK del cliente; nombres en español.

RaiderPoints = RaiderPoints or {}
local RP = RaiderPoints

-- tipo: (nada) = muere el jefe · "todos" = mueren todos sus ids · "grito" = solo por su grito de fin
-- final = último jefe de la mazmorra (vale doble) · heroico = solo en heroico
-- aleatorios = N: de esos jefes salen N al azar (El Bastión Violeta)
RP.MAZMORRAS = {
    {clave = "uk", nombre = "Fortaleza de Utgarde", corto = "FU", nivel = 1, base = 2,
     inst = {"Utgarde Keep", "Fortaleza de Utgarde", "Torreón de Utgarde"}, jefes = {
        {clave = "keleseth",  nombre = "Príncipe Keleseth",        ids = {23953}},
        {clave = "skarvald",  nombre = "Skarvald y Dalronn",       ids = {24200, 24201}, tipo = "todos"},
        {clave = "ingvar",    nombre = "Ingvar el Desvalijador",   ids = {23980}, final = true,
         gritos = {"Puedo hacerlo... ¡mejor!", "I can do... better"}},
    }},
    {clave = "nexo", nombre = "El Nexo", corto = "Nexo", nivel = 1, base = 2,
     inst = {"The Nexus", "El Nexo"}, jefes = {
        {clave = "comandante", nombre = "Comandante (Kolurg / Barbarecia)", ids = {26798, 26796}, heroico = true},
        {clave = "telestra",  nombre = "Gran maga Telestra",       ids = {26731}},
        {clave = "anomalus",  nombre = "Anomalus",                 ids = {26763}},
        {clave = "ormorok",   nombre = "Ormorok el Cortador de árboles", ids = {26794}},
        {clave = "keristrasza", nombre = "Keristrasza",            ids = {26723}, final = true},
    }},
    {clave = "an", nombre = "Azjol-Nerub", corto = "AN", nivel = 1, base = 2,
     inst = {"Azjol-Nerub"}, jefes = {
        {clave = "krikthir",  nombre = "Krik'thir el Vigía de la Puerta", ids = {28684}},
        {clave = "hadronox",  nombre = "Hadronox",                 ids = {28921}},
        {clave = "anubarak",  nombre = "Anub'arak",                ids = {29120}, final = true},
    }},
    {clave = "ak", nombre = "Ahn'kahet: El Antiguo Reino", corto = "AK", nivel = 1, base = 2,
     inst = {"Ahn'kahet: The Old Kingdom", "Ahn'kahet: El Antiguo Reino", "Ahn'kahet"}, jefes = {
        {clave = "nadox",     nombre = "Ancestro Nadox",           ids = {29309}},
        {clave = "taldaram",  nombre = "Príncipe Taldaram",        ids = {29308}},
        {clave = "amanitar",  nombre = "Amanitar",                 ids = {30258}, heroico = true},
        {clave = "jedoga",    nombre = "Jedoga Buscasombras",      ids = {29310}},
        {clave = "volazj",    nombre = "Heraldo Volazj",           ids = {29311}, final = true},
    }},
    {clave = "dtk", nombre = "Fortaleza de Drak'Tharon", corto = "DTK", nivel = 2, base = 2,
     inst = {"Drak'Tharon Keep", "Fortaleza de Drak'Tharon"}, jefes = {
        {clave = "trollgore", nombre = "Cuernotrol",               ids = {26630}},
        {clave = "novos",     nombre = "Novos el Invocador",       ids = {26631}, gritos = {"Your efforts... are in vain"}},
        {clave = "dred",      nombre = "Rey Dred",                 ids = {27483}},
        {clave = "tharonja",  nombre = "El profeta Tharon'ja",     ids = {26632}, final = true},
    }},
    {clave = "vh", nombre = "El Bastión Violeta", corto = "BV", nivel = 2, base = 2, aleatorios = 2,
     inst = {"The Violet Hold", "El Bastión Violeta", "Bastión Violeta"}, jefes = {
        {clave = "erekem",    nombre = "Erekem",                   ids = {29315}, azar = true},
        {clave = "moragg",    nombre = "Moragg",                   ids = {29316}, azar = true},
        {clave = "ichoron",   nombre = "Ícoron",                   ids = {29313}, azar = true},
        {clave = "xevozz",    nombre = "Xevozz",                   ids = {29266}, azar = true},
        {clave = "lavanthor", nombre = "Lavanthor",                ids = {29312}, azar = true},
        {clave = "zuramat",   nombre = "Zuramat el Obliterador",   ids = {29314}, azar = true},
        {clave = "cyanigosa", nombre = "Cyanigosa",                ids = {31134}, final = true},
    }},
    {clave = "gun", nombre = "Gundrak", corto = "Gun", nivel = 2, base = 2,
     inst = {"Gundrak"}, jefes = {
        {clave = "sladran",   nombre = "Slad'ran",                 ids = {29304}},
        {clave = "coloso",    nombre = "Coloso Drakkari",          ids = {29307}},
        {clave = "moorabi",   nombre = "Moorabi",                  ids = {29305}},
        {clave = "eck",       nombre = "Eck el Feroz",             ids = {29932}, heroico = true},
        {clave = "galdarah",  nombre = "Gal'darah",                ids = {29306}, final = true},
    }},
    {clave = "hos", nombre = "Cámaras de Piedra", corto = "CdP", nivel = 2, base = 2,
     inst = {"Halls of Stone", "Cámaras de Piedra", "Camaras de Piedra"}, jefes = {
        {clave = "krystallus", nombre = "Krystallus",              ids = {27977}},
        {clave = "doncella",  nombre = "Doncella de Pena",         ids = {27975}},
        {clave = "brann",     nombre = "Tribunal de los Tiempos",  ids = {28070}, tipo = "grito",
         gritos = {"sistema de seguridad desactivado", "security fail-safes deactivated"}},
        {clave = "sjonnir",   nombre = "Sjonnir el Afilador",      ids = {27978}, final = true},
    }},
    {clave = "hol", nombre = "Cámaras de Relámpagos", corto = "CdR", nivel = 3, base = 3,
     inst = {"Halls of Lightning", "Cámaras de Relámpagos", "Cámaras de los Relámpagos"}, jefes = {
        {clave = "bjarngrim", nombre = "General Bjarngrim",        ids = {28586}},
        {clave = "volkhan",   nombre = "Volkhan",                  ids = {28587}},
        {clave = "ionar",     nombre = "Ionar",                    ids = {28546}},
        {clave = "loken",     nombre = "Loken",                    ids = {28923}, final = true},
    }},
    {clave = "oc", nombre = "El Oculus", corto = "Oc", nivel = 3, base = 3,
     inst = {"The Oculus", "El Oculus", "El Óculo"}, jefes = {
        {clave = "drakos",    nombre = "Drakos el Interrogador",   ids = {27654}},
        {clave = "varos",     nombre = "Varos Zancanubes",         ids = {27447}},
        {clave = "urom",      nombre = "Señor de la Magia Urom",   ids = {27655}},
        {clave = "eregos",    nombre = "Guardián-Ley Eregos",      ids = {27656}, final = true},
    }},
    {clave = "up", nombre = "Pináculo de Utgarde", corto = "PU", nivel = 3, base = 3,
     inst = {"Utgarde Pinnacle", "Pináculo de Utgarde", "Pinaculo de Utgarde"}, jefes = {
        {clave = "svala",     nombre = "Svala Tumbapena",          ids = {26668}},
        {clave = "gortok",    nombre = "Gortok Pezuña Pálida",     ids = {26687}},
        {clave = "skadi",     nombre = "Skadi el Despiadado",      ids = {26693}},
        {clave = "ymiron",    nombre = "Rey Ymiron",               ids = {26861}, final = true},
    }},
    {clave = "cos", nombre = "La Matanza de Stratholme", corto = "Strat", nivel = 3, base = 3,
     inst = {"The Culling of Stratholme", "La Matanza de Stratholme", "La Purificación de Stratholme"}, jefes = {
        {clave = "gancho",    nombre = "Gancho",                   ids = {26529}},
        {clave = "salramm",   nombre = "Salramm el Modelador de carne", ids = {26530}},
        {clave = "epoca",     nombre = "Cronolord Época",          ids = {26532}},
        {clave = "malganis",  nombre = "Mal'Ganis",                ids = {26533}, tipo = "grito", final = true,
         gritos = {"Tu viaje acaba de comenzar, joven Príncipe", "Your journey has just begun, young prince"}},
    }},
    {clave = "toc5", nombre = "Prueba del Campeón", corto = "PdCa", nivel = 4, base = 4,
     inst = {"Trial of the Champion", "Prueba del Campeón"}, jefes = {
        {clave = "campeones", nombre = "Grandes Campeones",        tipo = "grito",
         ids = {34657, 34701, 34702, 34703, 34705, 35569, 35570, 35571, 35572, 35617},
         gritos = {"Vuestro próximo reto llega de entre las filas", "Your next challenge comes from the Crusade's own ranks"}},
        {clave = "argenta",   nombre = "Eadric el Puro / Confesora Argenta", ids = {35119, 34928}, tipo = "grito",
         gritos = {"¡Me rindo! Lo admito", "I yield! I submit", "¡Un trabajo excelente!", "Excellent work!"}},
        {clave = "caballero", nombre = "El Caballero Negro",       ids = {35451}, final = true,
         gritos = {"No debo fallar... otra vez", "Through trials both planned and unexpected, you have triumphed"}},
    }},
    {clave = "fos", nombre = "La Forja de Almas", corto = "FdA", nivel = 5, base = 4,
     inst = {"The Forge of Souls", "La Forja de Almas"}, jefes = {
        {clave = "bronjahm",  nombre = "Bronjahm",                 ids = {36497}},
        {clave = "devoraalmas", nombre = "Devoraalmas",            ids = {36502}, final = true},
    }},
    {clave = "pos", nombre = "Foso de Saron", corto = "FdS", nivel = 5, base = 4,
     inst = {"Pit of Saron", "Foso de Saron", "Foso de Sarón"}, jefes = {
        {clave = "gargelus",  nombre = "Maestro de forja Gargelus", ids = {36494}},
        {clave = "agh",       nombre = "Agh y Puagh",              ids = {36476}},
        {clave = "tyrannus",  nombre = "Señor de la Plaga Tyrannus", ids = {36658}, final = true,
         gritos = {"Imposible... Dientefrío", "Impossible.... Rimefang"}},
    }},
    {clave = "hor", nombre = "Cámaras de Reflexión", corto = "CdRx", nivel = 5, base = 5,
     inst = {"Halls of Reflection", "Cámaras de Reflexión", "Cámaras de Reflejos"}, jefes = {
        {clave = "falric",    nombre = "Falric",                   ids = {38112}},
        {clave = "marwyn",    nombre = "Marwyn",                   ids = {38113}, final = true},
    }},
}

-- Reglas de DungeonPoints (iguales para todos)
RP.REGLAS_DP = {
    heroico    = 2.5,   -- multiplicador en heroico
    final      = 2,     -- el último jefe vale el doble
    primeraVez = 0.5,   -- +50 % la primera vez que matas a ese jefe en ese modo
    completa   = 4,     -- mazmorra completa en una sola visita: + base x 4 (x heroico)
    muerte     = 1,     -- morir en un jefe
    wipe       = 3,     -- wipe en un jefe
}

RP.RANGOS_DP = {
    {nombre = "Novato",                 min = 0,     color = {0.62, 0.62, 0.62}},
    {nombre = "Explorador",             min = 100,   color = {0.55, 0.78, 0.40}},
    {nombre = "Aventurero",             min = 300,   color = {0.30, 0.85, 0.45}},
    {nombre = "Veterano",               min = 700,   color = {0.25, 0.65, 1.00}},
    {nombre = "Experto",                min = 1300,  color = {0.45, 0.45, 1.00}},
    {nombre = "Campeón",                min = 2200,  color = {0.70, 0.35, 1.00}},
    {nombre = "Héroe de mazmorras",     min = 3500,  color = {1.00, 0.50, 0.15}},
    {nombre = "Maestro de mazmorras",   min = 5500,  color = {1.00, 0.82, 0.10}},
    {nombre = "Conquistador",           min = 8000,  color = {1.00, 0.30, 0.25}},
    {nombre = "Leyenda de Rasganorte",  min = 12000, color = {0.25, 0.95, 0.80}},
}

-- Índices
RP.mazPorNPC, RP.mazPorClave, RP.mazJefePorId, RP.mazGritos, RP.mazPorInstancia = {}, {}, {}, {}, {}
for orden, m in ipairs(RP.MAZMORRAS) do
    m.orden = orden
    RP.mazPorClave[m.clave] = m
    RP.mazPorInstancia[m.nombre:lower()] = m
    for _, n in ipairs(m.inst) do RP.mazPorInstancia[n:lower()] = m end
    m.total = {N = 0, H = 0}
    local azar = 0
    for _, j in ipairs(m.jefes) do
        j.id = "m_" .. m.clave .. "_" .. j.clave
        j.maz = m
        RP.mazJefePorId[j.id] = j
        j.idsSet = {}
        for _, npc in ipairs(j.ids) do j.idsSet[npc] = true; RP.mazPorNPC[npc] = j end
        for _, g in ipairs(j.gritos or {}) do RP.mazGritos[#RP.mazGritos + 1] = {texto = g:lower(), jefe = j} end
        if j.azar then azar = azar + 1 end
        if not j.azar then
            m.total.H = m.total.H + 1
            if not j.heroico then m.total.N = m.total.N + 1 end
        end
    end
    if m.aleatorios then m.total.N = m.total.N + m.aleatorios; m.total.H = m.total.H + m.aleatorios end
end

function RP:MazmorraPorInstancia(nombre)
    if not nombre then return nil end
    local m = RP.mazPorInstancia[nombre:lower()]
    if m then return m end
    for clave, aprendido in pairs(RP.db and RP.db.mazInstancias or {}) do
        if aprendido == nombre then return RP.mazPorClave[clave] end
    end
end

function RP:RangoDP(puntos)
    puntos = puntos or 0
    local idx = 1
    for i, r in ipairs(RP.RANGOS_DP) do if puntos >= r.min then idx = i end end
    return idx, RP.RANGOS_DP[idx], RP.RANGOS_DP[idx + 1]
end

function RP:PuntosJefeMazmorra(j, modo)
    local R = RP.REGLAS_DP
    local p = j.maz.base * (modo == "H" and R.heroico or 1)
    if j.final then p = p * R.final end
    return p
end
