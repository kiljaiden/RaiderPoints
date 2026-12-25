if RaidPointsLite.reposo then return end -- RaiderPoints - Data.lua
-- Base de datos de bandas y jefes de WotLK 3.3.5, modos, rangos y reglas de puntuación.
-- Las reglas son FIJAS e iguales para todos los jugadores, para que las puntuaciones sean comparables.

RaiderPoints = RaiderPoints or {}
local RP = RaiderPoints

RP.VERSION = "Lite 1.2.0"
RP.PREFIJO = "RaiderPts"   -- prefijo de mensajes de addon (máx. 16 caracteres)
RP.PROTOCOLO = "1"

---------------------------------------------------------------------
-- Modos de dificultad
---------------------------------------------------------------------
RP.MODOS = {
    ["10N"] = {nombre = "10 Normal",  tam = 10, heroico = false, orden = 1},
    ["25N"] = {nombre = "25 Normal",  tam = 25, heroico = false, orden = 2},
    ["10H"] = {nombre = "10 Heroico", tam = 10, heroico = true,  orden = 3},
    ["25H"] = {nombre = "25 Heroico", tam = 25, heroico = true,  orden = 4},
}
RP.ORDEN_MODOS = {"10N", "25N", "10H", "25H"}

---------------------------------------------------------------------
-- Reglas de puntuación (fijas)
---------------------------------------------------------------------
RP.REGLAS = {
    multModo      = {["10N"] = 1, ["25N"] = 1.5, ["10H"] = 2, ["25H"] = 3},
    primeraVez    = 0.5,   -- +50% la primera vez que matas a un jefe en ese modo
    porDragon     = 0.25,  -- Sartharion: +25% por cada dragón vivo al morir
    tiempoPuntos  = 1,     -- puntos por cada bloque de tiempo dentro de una banda
    tiempoMinutos = 5,     -- duración del bloque de tiempo (minutos)
    muerte        = 2,     -- penalización por morir durante un encuentro de jefe
    wipe          = 5,     -- penalización por wipe
    vidaRendicion = 0.03,  -- jefes que se rinden: vida <= 3% al acabar el combate = derrotado
    esperaWipe    = 120,   -- segundos antes de confirmar un wipe (se cancela si el jefe muere)
}

---------------------------------------------------------------------
-- Rangos
---------------------------------------------------------------------
-- 3.2: rangos de iniciación (Madera, Piedra, Hierro) antes de Bronce y rangos de élite
-- (Héroe, Dragón, Leyenda) después de Gran Maestro. Los 7 de siempre no cambian de nombre ni de color;
-- toda la escalera pide más puntos (decisión del usuario).

-- 3.2: insignias de los 10 primeros del ranking mundial (todos los jugadores conocidos)
RP.TOP_MUNDIAL = 10
RP.COLOR_TOP = {
    [1] = {1.00, 0.82, 0.00},   -- oro
    [2] = {0.80, 0.82, 0.88},   -- plata
    [3] = {0.85, 0.52, 0.25},   -- bronce
    otros = {0.25, 0.75, 1.00},
}
RP.RANGOS = {
    {nombre = "Madera",       min = 0,     color = {0.62, 0.42, 0.24}},
    {nombre = "Piedra",       min = 250,   color = {0.58, 0.58, 0.55}},
    {nombre = "Hierro",       min = 600,   color = {0.52, 0.60, 0.70}},
    {nombre = "Bronce",       min = 1000,  color = {0.80, 0.50, 0.20}},
    {nombre = "Plata",        min = 2000,  color = {0.75, 0.75, 0.75}},
    {nombre = "Oro",          min = 3500,  color = {1.00, 0.82, 0.00}},
    {nombre = "Platino",      min = 6000,  color = {0.55, 0.95, 0.90}},
    {nombre = "Diamante",     min = 10000, color = {0.20, 0.70, 1.00}},
    {nombre = "Maestro",      min = 15000, color = {0.70, 0.30, 1.00}},
    {nombre = "Gran Maestro", min = 22000, color = {1.00, 0.25, 0.20}},
    {nombre = "Héroe",        min = 30000, color = {0.20, 0.95, 0.70}},
    {nombre = "Dragón",       min = 40000, color = {1.00, 0.50, 0.10}},
    {nombre = "Leyenda",      min = 55000, color = {1.00, 0.92, 0.55}},
}

---------------------------------------------------------------------
-- Bandas y jefes
--   ids       : NPC que hay que matar (por defecto basta con que muera uno)
--   tipo      : "todos" | "cantidad" | "faccion" | "rendicion" | "sanar"
--   extra     : NPC que solo sirven para detectar que empezó el encuentro
--   peso      : multiplicador del jefe (finales > 1, menores < 1)
--   gritos    : fragmentos (inglés y español) que confirman la victoria en jefes que no mueren.
--               Se comparan sin distinguir mayúsculas y solo si el jefe se combatió hace poco.
--               Los textos en español son aproximados: si no coinciden con tu servidor, el addon
--               aprende el grito real la primera vez que detecta la derrota por otra vía.
--   inst      : nombres de la instancia (para relacionar la banda con su bloqueo de ID)
---------------------------------------------------------------------
local N  = {"10N", "25N"}
local NH = {"10N", "25N", "10H", "25H"}

RP.BANDAS = {
    {clave = "naxx", inst = {"Naxxramas"}, nombre = "Naxxramas", corto = "Naxx", orden = 1, base = 10, modos = N, jefes = {
        {clave = "anubrekhan",  nombre = "Anub'Rekhan",            ids = {15956}},
        {clave = "faerlina",    nombre = "Gran Viuda Faerlina",   ids = {15953}},
        {clave = "maexxna",     nombre = "Maexxna",                ids = {15952}},
        {clave = "noth",        nombre = "Noth el Pesteador", ids = {15954}},
        {clave = "heigan",      nombre = "Heigan el Impuro",     ids = {15936}},
        {clave = "loatheb",     nombre = "Loatheb",                ids = {16011}},
        {clave = "razuvious",   nombre = "Instructor Razuvious",   ids = {16061}},
        {clave = "gothik",      nombre = "Gothik el Cosechador",   ids = {16060}},
        {clave = "jinetes",     nombre = "Los Cuatro Jinetes",     ids = {16064, 16065, 30549, 16063}, tipo = "todos"},
        {clave = "patchwerk",   nombre = "Remendejo",              ids = {16028}},
        {clave = "grobbulus",   nombre = "Grobbulus",              ids = {15931}},
        {clave = "gluth",       nombre = "Gluth",                  ids = {15932}},
        {clave = "thaddius",    nombre = "Thaddius",               ids = {15928}, extra = {15929, 15930}},
        {clave = "sapphiron",   nombre = "Sapphiron",              ids = {15989}},
        {clave = "kelthuzad",   nombre = "Kel'Thuzad",             ids = {15990}, extra = {16427, 16428, 16429}, peso = 2},
    }},
    {clave = "os", inst = {"The Obsidian Sanctum", "El Sagrario Obsidiana", "Sagrario Obsidiana"}, nombre = "El Sagrario Obsidiana", corto = "SO", orden = 2, base = 15, modos = N, jefes = {
        {clave = "sartharion", nombre = "Sartharion", ids = {28860}, dragones = {30452, 30451, 30449}, peso = 1.5},
    }},
    {clave = "eoe", inst = {"The Eye of Eternity", "El Ojo de la Eternidad", "Ojo de la Eternidad"}, nombre = "El Ojo de la Eternidad", corto = "OdE", orden = 3, base = 15, modos = N, jefes = {
        {clave = "malygos", nombre = "Malygos", ids = {28859}, peso = 1.5},
    }},
    {clave = "voa", inst = {"Vault of Archavon", "La Cámara de Archavon", "Cámara de Archavon"}, nombre = "La Cámara de Archavon", corto = "CdA", orden = 4, base = 8, modos = N, jefes = {
        {clave = "archavon", nombre = "Archavon el Vigía de Piedra",   ids = {31125}},
        {clave = "emalon",   nombre = "Emalon el Vigía de la Tormenta",     ids = {33993}},
        {clave = "koralon",  nombre = "Koralon el Vigía de las Llamas",    ids = {35013}},
        {clave = "toravon",  nombre = "Toravon el Vigía de Hielo",      ids = {38433}},
    }},
    {clave = "ony", inst = {"Onyxia's Lair", "Guarida de Onyxia"}, nombre = "Guarida de Onyxia", corto = "Ony", orden = 5, base = 12, modos = N, jefes = {
        {clave = "onyxia", nombre = "Onyxia", ids = {10184}, peso = 1.5},
    }},
    {clave = "uld", inst = {"Ulduar"}, nombre = "Ulduar", corto = "Uld", orden = 6, base = 20, modos = N, jefes = {
        {clave = "leviathan",  nombre = "Leviatán de llamas",          ids = {33113}},
        {clave = "ignis",      nombre = "Ignis el Maestro de la Caldera", ids = {33118}},
        {clave = "razorscale", nombre = "Tajoescama",               ids = {33186}},
        {clave = "xt002",      nombre = "Desarmador XT-002",     ids = {33293}},
        {clave = "asamblea",   nombre = "Asamblea de Hierro",       ids = {32867, 32927, 32857}, tipo = "todos"},
        {clave = "kologarn",   nombre = "Kologarn",                 ids = {32930}},
        {clave = "auriaya",    nombre = "Auriaya",                  ids = {33515}},
        {clave = "hodir",      nombre = "Hodir",                    ids = {32845}, tipo = "rendicion",
            gritos = {"released from his grip", "liberado de su", "libre de su"}},
        {clave = "thorim",     nombre = "Thorim",                   ids = {32865}, tipo = "rendicion",
            gritos = {"Stay your arms! I yield!", "me rindo"}},
        {clave = "freya",      nombre = "Freya",                    ids = {32906}, tipo = "rendicion",
            gritos = {"His hold on me dissipates", "sobre m\195\173 se disipa", "control sobre m\195\173"}},
        {clave = "mimiron",    nombre = "Mimiron",                  ids = {33350}, extra = {33432, 33651, 33670}, tipo = "rendicion",
            gritos = {"slight miscalculation", "error de c\195\161lculo"}},
        {clave = "vezax",      nombre = "General Vezax",            ids = {33271}},
        {clave = "yogg",       nombre = "Yogg-Saron",               ids = {33288}, extra = {33134, 33890}, peso = 2},
        {clave = "algalon",    nombre = "Algalon el Observador",     ids = {32871}, tipo = "rendicion", peso = 2,
            gritos = {"worlds bathed in the Makers", "he visto mundos", "llamas de los creadores"}},
    }},
    {clave = "toc", inst = {"Trial of the Crusader", "Trial of the Grand Crusader", "Prueba del Cruzado", "Prueba del Gran Cruzado"}, nombre = "Prueba del Cruzado", corto = "PdC", orden = 7, base = 25, modos = NH, jefes = {
        {clave = "bestias",   nombre = "Bestias de Rasganorte", ids = {34797}, extra = {34796, 35144, 34799}},
        {clave = "jaraxxus",  nombre = "Lord Jaraxxus",         ids = {34780}, ref = {160, 160}},
        {clave = "campeones", nombre = "Campeones de facción",  tipo = "cantidad", cantidad = {[10] = 6, [25] = 10},
            ids = {34441, 34444, 34445, 34447, 34448, 34449, 34450, 34451, 34453, 34454, 34455, 34456, 34458, 34459,
                   34460, 34461, 34463, 34465, 34466, 34467, 34468, 34469, 34470, 34471, 34472, 34473, 34474, 34475},
            gritos = {"A shallow and tragic victory", "victoria vac\195\173a y tr\195\161gica", "tr\195\161gica victoria",
                      "GLORY TO THE ALLIANCE", "That was just a taste of what the future brings",
                      "GLORIA A LA ALIANZA", "GLORIA PARA LA ALIANZA", "Eso solo ha sido una muestra de lo que depara",
                      "Eso es s\195\179lo una probada de lo que traer\195\161"}},
        {clave = "gemelas",   nombre = "Gemelas Val'kyr",       ids = {34497, 34496}, ref = {148, 148}},
        {clave = "anubarak",  nombre = "Anub'arak",             ids = {34564}, peso = 2, ref = {331, 331}},
    }},
    {clave = "icc", inst = {"Icecrown Citadel", "Ciudadela de la Corona de Hielo"}, nombre = "Ciudadela de la Corona de Hielo", corto = "ICC", orden = 8, base = 30, modos = NH, jefes = {
        {clave = "marrowgar",    nombre = "Lord Tuétano",           ids = {36612}, ref = {107, 135}},
        {clave = "deathwhisper", nombre = "Lady Susurramuerte",        ids = {36855}, ref = {114, 181}},
        -- alianza/horda = nave ENEMIGA cuando la banda es de ese bando. En servidores crossfaction el bando lo
        -- decide la banda, no tu personaje: el tracker mira que nave (o que comandante) es atacable.
        -- comandantes: 36939 = Alto Señor Supremo Saurfang (enemigo de una banda Alianza), 36948 = Muradin (enemigo de la Horda)
        {clave = "naves",        nombre = "Batalla de naves",         tipo = "faccion",
            ids = {37215, 37540}, alianza = {37215}, horda = {37540}, extra = {36939, 36948},
            comandantes = {[36939] = 37215, [36948] = 37540},
            gritos = {"Onward, brothers and sisters", "The Alliance falter", "Don't say I didn't warn ya",
                      "Adelante, hermanos", "hermanos y hermanas", "La Alianza retrocede", "Alianza flaquea",
                      "Alianza titubea", "no lo avis\195\169, sinverg\195\188enzas", "que no les avis\195\169"}},
        {clave = "saurfang",     nombre = "Libramorte Colmillosauro",    ids = {37813}, ref = {123, 146}},
        {clave = "festergut",    nombre = "Panzachancro",                ids = {36626}, ref = {153, 211}},
        {clave = "rotface",      nombre = "Carapútrea",                  ids = {36627}, ref = {148, 172}},
        {clave = "putricide",    nombre = "Profesor Putricidio",      ids = {36678}, ref = {235, 304}},
        {clave = "principes",    nombre = "Consejo de Príncipes de Sangre", ids = {37970, 37972, 37973}, ref = {127, 163}},
        {clave = "lanathel",     nombre = "Reina de Sangre Lana'thel",    ids = {37955}, ref = {219, 274}},
        {clave = "valithria",    nombre = "Valithria Caminasueños",    ids = {36789}, tipo = "sanar",
            gritos = {"I AM RENEWED", "renovada", "renovado"}},
        {clave = "sindragosa",   nombre = "Sindragosa",               ids = {36853}, ref = {251, 333}},
        {clave = "lichking",     nombre = "El Rey Exánime",            ids = {36597}, peso = 2.5, ignorarMuertesBajo = 0.11, ref = {633, 706}},
    }},
    {clave = "rs", inst = {"The Ruby Sanctum", "El Sagrario Rubí", "Sagrario Rubí"}, nombre = "El Sagrario Rubí", corto = "SR", orden = 9, base = 30, modos = NH, jefes = {
        {clave = "baltharus",  nombre = "Baltharus el Batallante", ids = {39751}, peso = 0.5, ref = {73, 79}},
        {clave = "saviana",    nombre = "Saviana Furia Ardiente",      ids = {39747}, peso = 0.5, ref = {57, 104}},
        {clave = "zarithrian", nombre = "General Zarithrian",    ids = {39746}, peso = 0.5, ref = {86, 93}},
        {clave = "halion",     nombre = "Halion",                ids = {39863, 40142}, peso = 2.5, ref = {580, 580}},
    }},
}

---------------------------------------------------------------------
-- Índices de búsqueda rápida (se construyen al cargar)
---------------------------------------------------------------------
function RP:ConstruirIndices()
    RP.porNPC, RP.jefePorId, RP.bandaPorClave, RP.gritos, RP.bandaPorInstancia = {}, {}, {}, {}, {}
    for _, banda in ipairs(RP.BANDAS) do
        RP.bandaPorClave[banda.clave] = banda
        RP.bandaPorInstancia[banda.nombre:lower()] = banda
        for _, nombreInst in ipairs(banda.inst or {}) do
            RP.bandaPorInstancia[nombreInst:lower()] = banda
        end
        banda.modosSet = {}
        for _, modo in ipairs(banda.modos) do banda.modosSet[modo] = true end
        for _, jefe in ipairs(banda.jefes) do
            jefe.id = banda.clave .. "_" .. jefe.clave
            jefe.banda = banda
            RP.jefePorId[jefe.id] = jefe
            jefe.idsSet = {}
            for _, npc in ipairs(jefe.ids) do
                jefe.idsSet[npc] = true
                RP.porNPC[npc] = {jefe = jefe, rol = "jefe"}
            end
            for _, npc in ipairs(jefe.extra or {}) do
                RP.porNPC[npc] = RP.porNPC[npc] or {jefe = jefe, rol = "extra"}
            end
            for _, npc in ipairs(jefe.dragones or {}) do
                RP.porNPC[npc] = {jefe = jefe, rol = "dragon"}
            end
            for _, texto in ipairs(jefe.gritos or {}) do
                RP.gritos[#RP.gritos + 1] = {texto = texto:lower(), jefe = jefe}
            end
        end
    end
end

-- Banda a partir del nombre de instancia (inglés, español o el aprendido en tu cliente).
function RP:BandaPorInstancia(nombre)
    if not nombre then return nil end
    local banda = RP.bandaPorInstancia[nombre:lower()]
    if banda then return banda end
    for clave, aprendido in pairs(RP.db and RP.db.instancias or {}) do
        if aprendido == nombre then return RP.bandaPorClave[clave] end
    end
    return nil
end
