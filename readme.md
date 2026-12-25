<p align="center">
  <img src="logo.png" alt="RaiderPoints" width="200">
</p>

<h1 align="center">RaiderPoints</h1>

Puntúa tu trayectoria en bandas (RP) y mazmorras (DP) con reglas iguales para todos. Se sincroniza entre jugadores, sin servidores ni administradores.

![versión](https://img.shields.io/badge/versión-6.5.0-blue) ![WoW](https://img.shields.io/badge/WoW-3.3.5a-orange) ![idioma](https://img.shields.io/badge/idioma-español-green)

> [!NOTE]
> Esta página describe la versión **6.5.0**. Los archivos de este repositorio son todavía de la **3.1.1**, que no tiene todas estas funciones. La nueva se subirá pronto.

<p align="center">
  <img src="captura.png" alt="RaiderPoints en el juego" width="900">
</p>

## Funciones

### Puntos de banda (RP)

- Las 9 bandas de Wrath of the Lich King, por jefe y dificultad.
- Cada jefe puntúa una vez por modo en cada bloqueo.
- Reconoce jefes que se rinden, a Valithria, la Batalla de Naves y los Campeones.
- Aprende los gritos de victoria de tu servidor.

### Puntos de mazmorra (DP)

- Puntos por cada jefe de mazmorra; el último vale doble.

### Ranking y medallas

- Ranking con comparación entre jugadores e insignias para los 10 primeros.
- 18 medallas.
- Información al pasar el ratón sobre otro jugador.

### Tus personajes

- Todos los personajes de tu cuenta en una página.
- `Buscar cuentas.cmd` reúne los de tus otras cuentas de este equipo. Solo lee los datos de RaiderPoints.

### Sincronización

- Por grupo, banda, hermandad y canal oculto, sin susurros.
- Recupera jefes que tu addon no registró, con los datos de tus compañeros.

### Protección

- Fichas firmadas y bóveda que comprueba tus datos.
- Nadie puede borrar los puntos de otro.

## Reglas de puntuación

| Acción | Puntos |
|---|---|
| Derrotar a un jefe | Base del jefe × dificultad: 10 Normal ×1, 25 Normal ×1,5, 10 Heroico ×2, 25 Heroico ×3 |
| Primera vez en ese modo | +50 % |
| Sartharion con dragones | +25 % por cada dragón vivo |
| Tiempo en banda | +1 cada 5 minutos |
| Morir en un jefe | −2 |
| Derrota de la banda | −5 |

## Rangos

| Rango | RP | Rango | RP |
|---|---|---|---|
| Madera | 0 | Diamante | 10 000 |
| Piedra | 250 | Maestro | 15 000 |
| Hierro | 600 | Gran Maestro | 22 000 |
| Bronce | 1 000 | Héroe | 30 000 |
| Plata | 2 000 | Dragón | 40 000 |
| Oro | 3 500 | Leyenda | 55 000 |
| Platino | 6 000 | | |

## Comandos

| Comando | Qué hace |
|---|---|
| `/rp`, `/raiderpoints`, `/grp` | Abre o cierra la ventana |
| `/rp perfil, progreso, mazmorras, ranking, historial, medallas, cuenta, opciones` | Abre esa página |
| `/rp ver <jugador>` | Puntos guardados de un jugador |
| `/rp sync` | Sincroniza ahora |
| `/rp recuperar` | Pide a tus compañeros lo que no registraste |
| `/rp ids` | Tus bloqueos y jefes derrotados |
| `/rp boveda` | Estado de la protección |
| `/rp guardar` | Guarda ya tu progreso (recarga) |
| `/rp guardar auto` | Lo ofrece tras cada jefe |
| `/rp gritos` | Gritos aprendidos |
| `/rp estado` | Estado del detector |
| `/rp minimapa` | Muestra u oculta el botón |
| `/rp debug` | Mensajes técnicos |

## Instalación

1. Descarga el ZIP de la [última versión](https://github.com/kiljaiden/RaiderPoints/releases/latest) y descomprímelo.
2. Copia la carpeta en `World of Warcraft/Interface/AddOns`:
   - `RaiderPoints`
3. Reinicia el juego y activa el addon en la pantalla de personajes.

## Versión Lite

También habrá una versión Lite (1.2.0), más sencilla y ligera, en la carpeta `RaidPoints`.

## Más addons de la Comunidad Wargames

Cada addon es independiente y funciona por separado.

[Centinela Suite](https://github.com/kiljaiden/CentinelaSuite) · [Arsenal BiS](https://github.com/kiljaiden/ArsenalBiS) · [Casa de Subastas](https://github.com/kiljaiden/CasaDeSubastas) · [Raid Roll Remix](https://github.com/kiljaiden/RaidRollRemix) · [Campañas de Guerra](https://github.com/kiljaiden/Campanasdeguerrra)

Todos los addons están en el [perfil de KilJaiden](https://github.com/kiljaiden).

## Licencia

Desde la 6.5.0, todos los derechos reservados: puedes instalarlo y usarlo gratis, y hace falta permiso escrito del autor para modificarlo, redistribuirlo o venderlo. La versión 3.1.1 se publicó aquí como MIT y conserva esa licencia.

---

**Creado por Don Arequipa** (KilJaiden), líder de la Comunidad Wargames. [Canal de YouTube](https://www.youtube.com/@Comunidad-Wargames)

<sub>Proyecto de fans, no oficial. World of Warcraft pertenece a Blizzard Entertainment.</sub>
