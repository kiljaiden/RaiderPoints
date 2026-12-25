if RaidPointsLite.reposo then return end -- RaiderPoints - Canal.lua
-- Sincronización global mediante un canal de chat propio y oculto.
-- En 3.3.5 SendAddonMessage no admite canales personalizados, así que se usa un canal de chat
-- normal: los mensajes llevan una etiqueta fija y se ocultan de todas las ventanas de chat.
--
-- Lo que se envía y cada cuánto lo decide Cuenta.lua: presentación al conectarse, respuesta a quien llega,
-- cambios de puntos y un latido -- Los datos recibidos se guardan en la caché (60 días), así que el ranking "Todos" se va llenando.

RaiderPoints = RaiderPoints or {}
local RP = RaiderPoints

RP.CANAL = "RaiderPoints"
local ETIQUETA = "RPS:"
local CADA_LATIDO = 900        -- anuncio periódico (s)

local canalBajo = RP.CANAL:lower()
local intentos = 0

---------------------------------------------------------------------
-- Utilidades
---------------------------------------------------------------------
function RP:CanalGlobalActivo()
    return RP.db and RP.db.config.syncGlobal
end

local function IdCanal()
    local id = GetChannelName(RP.CANAL)
    if id and id > 0 then return id end
    return nil
end

-- ¿El evento de chat es de nuestro canal? arg4 = "5. RaiderPoints", arg9 = "RaiderPoints"
local function EsNuestroCanal(cadena, base)
    if base and base ~= "" then return base:lower() == canalBajo end
    local nombre = cadena and cadena:match("^%d+%.%s*(.-)%s*$")
    return nombre and nombre:lower() == canalBajo
end

-- Quita el canal de todas las ventanas de chat (no debe verse nunca)
local function OcultarDeVentanas()
    for i = 1, NUM_CHAT_WINDOWS do
        local marco = _G["ChatFrame" .. i]
        if marco and ChatFrame_RemoveChannel then ChatFrame_RemoveChannel(marco, RP.CANAL) end
    end
end

---------------------------------------------------------------------
-- Unirse / salir
---------------------------------------------------------------------
function RP:UnirseCanal()
    if not RP:CanalGlobalActivo() then return end
    if IdCanal() then
        OcultarDeVentanas()
        return
    end
    intentos = intentos + 1
    if JoinTemporaryChannel then
        JoinTemporaryChannel(RP.CANAL)
    else
        JoinChannelByName(RP.CANAL)
    end
    RP:After(3, function()
        if IdCanal() then
            OcultarDeVentanas()
            intentos = 0
            RP:Debug("Unido al canal de sincronización global.")
            RP:DifundirCanal(true)
        elseif intentos < 5 then
            RP:After(30, function() RP:UnirseCanal() end)
        else
            RP:Print("No se pudo entrar al canal de sincronización global (¿tienes 10 canales abiertos?). Usa |cff33bfff/rp sync|r para reintentar.")
            intentos = 0
        end
    end)
end

function RP:SalirCanal()
    if IdCanal() then LeaveChannelByName(RP.CANAL) end
end

---------------------------------------------------------------------
-- Envío
---------------------------------------------------------------------
function RP:CanalListo() return RP:CanalGlobalActivo() and IdCanal() ~= nil end

function RP:EnviarCanal(msg)
    local id = RP:CanalGlobalActivo() and IdCanal()
    if id then SendChatMessage(ETIQUETA .. msg, "CHANNEL", nil, id) end
end

function RP:IniciarCanal()
    RP:After(8, function() RP:UnirseCanal() end)
    -- Latido periódico, desfasado al azar para que no coincidan todos los jugadores
    -- Saludo en cuanto el canal esté listo: los que ya estaban contestan sin esperar a su latido
    local intentos = 0
    local function Saludar()
        intentos = intentos + 1
        if RP:CanalListo() then RP:DifundirCanal(true) elseif intentos < 10 then RP:After(15, Saludar) end
    end
    RP:After(12 + math.random() * 6, Saludar)
    RP:After(300 + math.random() * 600, function()
        RP:DifundirCanal()
        RP:Cada(CADA_LATIDO, function() RP:DifundirCanal() end)
    end)
end

---------------------------------------------------------------------
-- Recepción y ocultación
---------------------------------------------------------------------
local eventos = CreateFrame("Frame")
eventos:RegisterEvent("CHAT_MSG_CHANNEL")
eventos:SetScript("OnEvent", function(_, _, msg, autor, _, cadena, _, _, _, _, base)
    if not RP.db or not msg or not autor then return end
    if msg:sub(1, #ETIQUETA) ~= ETIQUETA then return end
    if not EsNuestroCanal(cadena, base) then return end
    if autor == UnitName("player") then return end
    local tipo, _, puntos, clase, kills, prog, firma, alt, dp = strsplit("~", msg:sub(#ETIQUETA + 1))
    if tipo == "Q2" then RP:ResponderRecuperacion(autor, puntos == "1", clase, "canal") return end   -- alguien busca lo que no registró
    if tipo == "J2" then RP:RecibirRecuperado(autor, puntos, clase) return end
    if tipo == "A" then RP:RecibirFichas(puntos, clase, "canal") return end
    if tipo == "N" then RP:RecibirConocidos(autor, puntos, "canal") return end
    if tipo ~= "S" then return end
    puntos = tonumber(puntos)
    if not puntos or puntos < 0 or puntos > 10000000 then return end
    if clase and clase ~= "" and not RAID_CLASS_COLORS[clase] then return end
    if prog and #prog > 0 and not prog:match("^[%w:,]+$") then return end
    if firma and not firma:match("^%x+$") then return end
    RP:RecibirEstado(autor, puntos, clase, kills, prog, firma, alt, dp)
end)

local function Filtro(_, _, _, _, _, cadena, _, _, _, _, base)
    return EsNuestroCanal(cadena, base) and true or false
end
for _, ev in ipairs({"CHAT_MSG_CHANNEL", "CHAT_MSG_CHANNEL_NOTICE", "CHAT_MSG_CHANNEL_NOTICE_USER",
                     "CHAT_MSG_CHANNEL_JOIN", "CHAT_MSG_CHANNEL_LEAVE"}) do
    ChatFrame_AddMessageEventFilter(ev, Filtro)
end
