# 🏆 Raider Points (WotLK 3.3.5a)

![Version](https://img.shields.io/badge/versión-3.1.1-blue)
![WoW Version](https://img.shields.io/badge/WoW-3.3.5a%20(WotLK)-orange)
![License](https://img.shields.io/badge/licencia-MIT-green)

**Raider Points** es un addon para *World of Warcraft: Wrath of the Lich King (3.3.5a)* diseñado para evaluar, puntuar y clasificar automáticamente el rendimiento de los jugadores en bandas (raids). Utiliza un sistema de reglas fijas e idénticas para todos los usuarios y comparte los datos mediante sincronización P2P descentralizada, sin necesidad de administradores ni servidores externos.

---

## ✨ Características Principales

* **📊 Sistema de Puntuación Automático (RP):** Calcula puntos por derrotar jefes, tiempo activo en banda y aplica penalizaciones justas por muertes y wipes.
* **🎖️ Sistema de 7 Rangos:** Progresa desde *Bronce* hasta *Gran Maestro* a medida que acumulas Raider Points.
* **🧠 Detector Inteligente de Encuentros (9 Bandas):**
  * Soporta las 9 bandas de WotLK (*Naxxramas, El Sagrario Obsidiana, El Ojo de la Eternidad, La Cámara de Archavon, Guarida de Onyxia, Ulduar, Prueba del Cruzado, Ciudadela de la Corona de Hielo y El Sagrario Rubí*).
  * Reconoce encuentros especiales sin muerte tradicional: jefes que se rinden (*Hodir, Thorim, Freya, Mimiron, Algalon*), encuentros de sanación (*Valithria Dreamwalker*) y batallas de facción/crossfaction (*Batalla de Naves en ICC* y *Campeones de Facción en PdC*).
  * **Aprendizaje automático de gritos:** Si juegas en un servidor privado con traducciones personalizadas en los gritos de victoria, el addon los detecta y aprende automáticamente.
* **🌐 Sincronización P2P Descentralizada:**
  * Intercambia puntuaciones y progreso automáticamente con tu **Grupo/Banda** y **Hermandad** mediante canales ocultos del juego (`SendAddonMessage`).
  * Incluye un canal global silencioso (`RaiderPoints`) completamente oculto del chat para descubrir y almacenar en caché (por 60 días) el progreso de otros jugadores del servidor.
* **🔍 Integración en Tooltips:** Al pasar el cursor sobre cualquier jugador (aliado o de la facción contraria en servidores *crossfaction*), muestra su puntuación con el color de su rango, su mejor avance en bandas y el total de jefes derrotados.
* **🗓️ Control Estricto de IDs de Banda:** Cruza los bloqueos del juego con los registros del addon para evitar puntuaciones duplicadas en un mismo ID y mostrar exactamente qué jefes ya han sido eliminados en cada save activo.
* **🖥️ Interfaz Gráfica Completa (5 Pestañas):** Perfil, Progreso detallado por jefe/dificultad, Ranking global/hermandad/banda con exportación a texto (ideal para Discord), Historial de movimientos y Opciones.

---

## ⚖️ Reglas de Puntuación y Rangos

La puntuación mínima es `0` RP y las reglas son fijas para garantizar rankings transparentes:

### Ganancia y Pérdida de Puntos
| Acción | Puntos (RP) | Detalles |
| :--- | :---: | :--- |
| **Derrota de Jefe** | `Base × Peso × Dificultad` | **Multiplicadores:** `10N` (x1), `25N` (x1.5), `10H` (x2), `25H` (x3). Solo puntúa 1 vez por modo en cada ID. |
| **Primera vez (First Kill)** | `+50%` extra | Bonificación única la primera vez que derrotas a un jefe en un modo específico. |
| **Sartharion + Dragones** | `+25%` por dragón | Bonificación adicional por cada draco que permanezca vivo al derrotar a Sartharion. |
| **Tiempo en Banda** | `+1 RP` | Por cada **5 minutos** continuos dentro de una banda (en grupo y sin estado AFK). |
| **Muerte en Encuentro** | `-2 RP` | Por morir durante un combate contra un jefe (ignora *Fingir muerte* y la cinemática de *The Lich King*). |
| **Wipe de la Banda** | `-5 RP` | Confirmado tras 120 segundos para evitar falsos positivos. |

### Jerarquía de Rangos
1. 🥉 **Bronce:** `0 RP`
2. 🥈 **Plata:** `500 RP`
3. 🥇 **Oro:** `1,500 RP`
4. 💠 **Platino:** `3,500 RP`
5. 💎 **Diamante:** `7,000 RP`
6. 👑 **Maestro:** `12,000 RP`
7. 🔥 **Gran Maestro:** `20,000 RP`

---

## 📥 Instalación

1. Descarga la última versión del repositorio (botón verde **Code** $\rightarrow$ **Download ZIP**).
2. Extrae el contenido del archivo comprimido.
3. Asegúrate de que la carpeta principal se llame exactamente `RaiderPoints` (sin `-main` o `-master` al final) y contenga los archivos `.toc` y `.lua` directamente en su interior.
4. Copia la carpeta `RaiderPoints` dentro de tu directorio de addons de World of Warcraft:
   ```text
   World of Warcraft/Interface/AddOns/RaiderPoints
   ```
5. Reinicia el juego (o escribe `/reload` si ya estabas conectado) y asegúrate de tenerlo activado en la pantalla de selección de personajes.

---

## ⌨️ Comandos Disponibles

Puedes utilizar cualquiera de los siguientes alias en el chat: **`/rp`**, **`/raiderpoints`** o **`/grp`**.

| Comando | Descripción |
| :--- | :--- |
| `/rp` | Abre o cierra la ventana principal del addon. |
| `/rp perfil` | Abre directamente la pestaña de **Perfil**. |
| `/rp progreso` | Abre directamente la pestaña de **Progreso**. |
| `/rp ranking` | Abre directamente la pestaña de **Ranking**. |
| `/rp historial` | Abre directamente la pestaña de **Historial**. |
| `/rp opciones` | Abre directamente la pestaña de **Opciones**. |
| `/rp ver <jugador>` | Muestra en el chat los RP, rango y progreso guardado de un jugador específico. |
| `/rp sync` | Fuerza una sincronización inmediata con tu grupo/banda, hermandad y canal global. |
| `/rp ids` | Lista en el chat tus IDs de banda activos, tiempo para el reinicio y jefes derrotados. |
| `/rp gritos` | Muestra los gritos de victoria aprendidos automáticamente en tu servidor. |
| `/rp estado` | Muestra el estado actual del detector de encuentros y temporizadores de wipe. |
| `/rp minimapa` | Muestra u oculta el botón alrededor del minimapa. |
| `/rp debug` | Activa o desactiva los mensajes técnicos de depuración en el chat. |

---

## 🤝 Contribuciones y Soporte

¿Encontraste un error en algún encuentro o tienes una sugerencia para mejorar el addon?
* Abre un **Issue** detallando el problema, el nombre del jefe y el servidor en el que juegas.
* Los **Pull Requests** son siempre bienvenidos.