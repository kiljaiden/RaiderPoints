# Campañas de Guerra (WoW 3.3.5a)

**Campañas de Guerra** es un addon para World of Warcraft: Wrath of the Lich King (3.3.5a) que fusiona temporizadores de campos de batalla (basados en *Capping*) con un sistema completo de campañas JcJ en mundo abierto (inspirado en *Overlord*), sincronizado entre jugadores sin requerir modificaciones en el servidor.

---

## Características Principales

### Frentes, Captura y Recursos
* **58 Frentes Conquistables:** Abarca todas las zonas exteriores con una red de nodos conectados entre capitales.
* **Mecánica de Captura Dinámica:** Activa el JcJ, desmonta y permanece dentro del círculo para capturar. La velocidad escala hasta un **+50%** según la superioridad numérica y es compatible con grupos de facciones cruzadas.
* **Tiempos Base por Objetivo:**
  * Punto normal: `2 minutos`
  * Avanzada: `5 minutos` *(controlarla retrasa 30 segundos las capturas enemigas en ese frente)*
  * Capital: `8 minutos`
  * Fortaleza: `10 minutos` *(las 5 fortalezas quedan registradas a nombre de la hermandad conquistadora)*
* **Economía de Guerra:**
  * **104 Minas:** Obtén **Monedas de guerra** (máx. 100) para acelerar tus capturas o reforzar defensas.
  * **16 Aserraderos:** Recolecta **Madera** (máx. 500) para donar **+1% de dominación semanal** a tu facción.

### Dinámica Social y Progresión
* **Combate Activo:** Incluye un frente destacado diario (con doble puntuación y monedas), radar de actividad reciente, alertas de *"Llamada a las armas"* y líderes de frente (**Generales**) visibles directamente en el mapa.
* **Sistema de Caza y Némesis:** Alcanzar rachas de 10 bajas te marca con una recompensa en el mapa enemigo. Los 5 mejores cazadores semanales obtienen el título de **Némesis**, alertando automáticamente a los rivales cercanos.
* **Rangos y Clasificación:**
  * **15 rangos permanentes** (desde *Recluta* hasta *Señor de la Guerra*).
  * Salón de la Fama y hoja de servicio exportable.
  * Clasificaciones semanales de jugadores y hermandades (con reinicio automático los miércoles a las `04:00`).

### Interfaz y Campos de Batalla
* **Interfaz Temática:** Diseño en dorado y carmesí integrado en el mapa del mundo y minimapa, HUD de captura en tiempo real, guía interactiva de 10 páginas y panel de configuración completo.
* **Temporizadores de Campos de Batalla:** Barras de tiempo en un marco dorado para *Cuenca de Arathi (AB), Valle de Alterac (AV), Garganta Grito de Guerra (WSG), Ojo de la Tormenta (EotS), Isla de la Conquista* y *Conquista del Invierno*.

---

## Instalación

1. Descarga la última versión del repositorio (o haz clic en **Code > Download ZIP**).
2. Extrae la carpeta principal dentro de tu directorio de addons de World of Warcraft:
   ```text
   World of Warcraft/Interface/AddOns/
   ```
3. Asegúrate de que el nombre de la carpeta coincida exactamente con el archivo `.toc` principal.
4. Reinicia el juego o escribe `/reload` en el chat dentro de tu personaje.

---

## Comandos

Puedes utilizar el comando principal `/campanas` (o los alias `/cdg`, `/capping`, `/ov`) seguido de cualquiera de los siguientes subcomandos:

| Comando | Descripción |
| :--- | :--- |
| `/campanas mando` | Abre el panel principal de mando y estado de la guerra. |
| `/campanas lb` | Muestra las tablas de clasificación (Leaderboard) de jugadores y hermandades. |
| `/campanas guia` | Abre la guía interactiva de 10 páginas del addon. |
| `/campanas fama` | Muestra el Salón de la Fama histórico. |
| `/campanas exportar` | Genera una cadena exportable con tu hoja de servicio y estadísticas. |
| `/campanas estado` | Muestra un resumen rápido del estado del frente actual en el chat. |
| `/campanas sync` | Fuerza una sincronización de datos con los jugadores cercanos. |
| `/campanas general` | Postula o gestiona el liderazgo (General) del frente actual. |
| `/campanas llamada` | Envía una alerta de *Llamada a las armas* en tu zona. |
| `/campanas mapa` | Alterna los iconos y marcadores de frentes en el mapa del mundo. |
| `/campanas barras` | Muestra u oculta las barras de temporizadores de campos de batalla. |
| `/campanas pos` | Desbloquea o bloquea la posición del HUD y las barras en pantalla. |

---

## Sincronización P2P
El addon utiliza canales ocultos de comunicación entre clientes (`SendAddonMessage`) para compartir estados de captura, posiciones de Generales, recompensas y tablas de clasificación en tiempo real, sin necesidad de parches ni scripts del lado del servidor.