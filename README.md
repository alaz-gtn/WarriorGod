# WarriorGod

Addon de mejoras para guerreros en WoW Forever, hermano de HunterGod y MageGod, con la misma ventana de opciones en el color del guerrero (#C69B6D). En CurseForge es el proyecto 1832577; el código está en github.com/alaz-gtn/WarriorGod. La 1.0.0 hace esto:

- **Abrumar, Revancha, Ejecutar y Victory Rush disponibles**: su icono sale en grande en el centro en cuanto se pueden usar, con un destello detrás, y se queda mientras se pueda (o solo aparece y se desvanece). Lo dice el propio juego con `C_Spell.IsSpellUsable`, que según la documentación de Forever no es secreto en combate. Su propia reutilización lo esconde; la global no (como el aviso de Traslación de MageGod).
- **Cooldowns grandes que vuelven** (`Cooldowns.lua`, el aviso de Traslación de MageGod para una lista): Shield Wall, Last Stand, Recklessness, Retaliation, Death Wish, Challenging Shout e Intimidating Shout (Bloodrage y Berserker Rage, apagados). Solo los que conoces, cada uno con su opción; nunca por el global; si vuelven varios, en cola.
- **Tus efectos en el objetivo** (`Debuffs.lua`): Sunder Armor (con sus cargas), Rend, Thunder Clap, Demoralizing Shout, Hamstring, Mortal Strike y Deep Wounds (12162). Un `AuraContainer` por hechizo en "target" `HARMFUL|PLAYER` (si no lo acepta, `HARMFUL`), y el juego pone el icono (`SetIcon`), los segundos (`SetDurationText`) y las cargas (`SetApplicationCount`). Fila fija y movible: lo que dibuja el juego no se puede mover en combate, así que no sigue la placa del objetivo.
- **Interrumpir** (`Interrupt.lua`): si el objetivo lanza o canaliza algo y Zurrar o Golpe con escudo están listos (actitud, escudo e ira según `IsSpellUsable`, sin su propia reutilización, al alcance), su icono encima de la placa con ¡INTERRUMPE!. Lo que lanza puede ser secreto, pero `isTradeskill` (6.º valor de `UnitCastingInfo` y `UnitChannelInfo`) es `NeverSecret`: dice si lanza. `notInterruptible` (8.º y 7.º) si se puede leer.
- **Actitud equivocada** (`Stance.lua`, en la fila de avisos): Actitud defensiva sin escudo; o, con el rol elegido a mano en la pestaña Agro, no estar en Defensiva de tanque en grupo, o estar en Defensiva haciendo daño. Enseña la actitud a la que ir (la de ataque que usaste la última) y con un clic fuera de combate la pone.
- **Procs dibujados a tu alrededor** con un `AuraContainer`, como los de HunterGod: viento a los dos lados con Flurry (12966), brasas que suben detrás de ti con Enrage (12880), una diana a tus pies con Bloodthrill (1289681, "Overpower recently activated", 5 s), un halo rojo oscuro que late con Gore Drinker (1323969, 8 s) y luces verdes que suben con Blood Craze (16488, 6 s). Solo se vigilan los de los talentos que tienes (12319, 12317, 1289682, 1323967, 16487), o si su bufo se ha visto en ti; la prueba y "Mover avisos" enseñan solo esos. Fuera de combate aprende otros IDs con esos nombres.
- **Barras de golpe** de mano derecha y mano izquierda con `PLAYER_SWING` (un escudo no cuenta como arma). La de la mano derecha cambia de color con Golpe heroico o Rajar en cola (`C_Spell.IsCurrentSpell`, tampoco secreto). Oculta las del juego (`showSwingTimer`).
- **Barra de escudos** (`Shield.lua`, la de MageGod): el guerrero no tiene escudos propios en Forever (ninguno de sus talentos ni de sus 39 hechizos absorbe), así que es para las pociones de protección (fuego, escarcha, naturaleza, sombras, arcano y sagrado, 2 min, cada una del color de su escuela; por ID, porque otros bufos comparten nombre) y los escudos de un sacerdote: Power Word: Shield y Divine Aegis (431624, 12 s; talento de Disciplina en Forever que escuda al objetivo de una cura crítica). La tabla `SHIELDS` es la de MageGod entera (los escudos del mago no le caen a un guerrero, pero la lista es la misma en la familia). La poción la arranca al bebértela, también en combate; el escudo de un sacerdote solo se reconoce fuera de combate, por tus bufos. `UnitGetTotalAbsorbs` (secreto en combate) va a `SetMinMaxValues`, `SetValue` y `SetFormattedText`, que lo rellena el juego.
- **Grito de batalla**: en la fila de recordatorios, encima del personaje; gris si te falta, en color con sus segundos en los últimos 15. Sale en combate o con un enemigo seleccionado. En Forever dura 3 min. Con un clic gritas, fuera de combate.
- **Rastreo de recolección**: si eres herborista o minero y no llevas Buscar hierbas ni Buscar minerales, un icono más en la fila, solo en el mundo abierto y fuera de combate; con un clic pone el último que usaste. `Gathering.lua` es el mismo archivo que en MageGod. `/warriorgod recoleccion` lo quita o lo pone.
- **Reactivos bajos**: `Reagents.lua`, el mismo archivo que en MageGod. El guerrero no gasta ninguno en Forever, así que hoy no avisa de nada; sus filas irían bajo la de la comida, junto al chat, con su opción.
- **Bien alimentado** (+5 % de exp en Forever): un aviso pequeño junto al chat, y con un clic la lista de tu comida de exp, como en MageGod; si solo llevas un tipo, el clic la come sin abrir la lista.
- **Distancia**: cuerpo a cuerpo (o al alcance de tu arma según el juego), demasiado cerca para Cargar (menos de 8 yd), a tiro de Carga (Carga o Interceptar, 8-25 yd, con brillo) y fuera de alcance.
- **Agro en grupo**: haciendo daño, AGRO 92 % y ¡TIENES EL AGRO!; de tanque (en Actitud defensiva, o siempre si lo eliges), ¡SIN AGRO! cuando tu objetivo va a por otro.
- **Precio de reiniciar talentos** bajo la ventana del instructor.

- **Reparaciones y bolsas** (`Repair.lua`, común): equipo por debajo del 25 % y 2 huecos libres o menos, en la lista junto al chat, fuera de combate; un vendedor que repara lo dice en el chat. Porcentaje y huecos en las opciones.
- **Bufos de grupo** (`GroupBuffs.lua`, común, conectado en `GroupIcon.lua`): el guerrero no tiene bufos de grupo en Forever, así que hoy no sale nada; los iconos irían en la fila, con cuántos faltan, y el clic llevaría `unit` (la fila ya acepta a quién va el clic).

`Respec.lua`, `Gathering.lua`, `Reagents.lua`, `GroupBuffs.lua` y `Repair.lua` son archivos comunes de la familia, copiados tal cual de MageGod: no se editan aquí, se cambian en el original. `Respec.lua` saca la clase del nombre del addon y el color de `ns.ACCENT` (al principio de `Init.lua`).

## Lo que cambia Forever del guerrero (Wowhead, datos dv=34, 2026-11-26)

- Grito de batalla dura 3 min.
- Bloodthrill (Armas): los golpes de mano derecha contra un enemigo con tu Desgarrar tienen un 15-20 % de abrir Abrumar; te pone el bufo 1289681 durante 5 s.
- Enrage: 30 % de probabilidad al recibir daño de +10 % de daño físico 12 s. Flurry: +30 % de velocidad en 3 golpes. Cada talento usa un solo ID para todos sus rangos.
- Nuevos: Reckless Swings, Gore Drinker, Spearing Strike, Weaponmaster, Vanguard (Carga en Actitud defensiva), Lingering Rage, Master of Defense. Slam tiene 15 s de reutilización; Revancha y Abrumar, 5 s.
- Victory Rush (402927) no es talento, pero se aprende a nivel 20 (está en la lista de habilidades del guerrero del mismo JSON). Sudden Death no sale en ninguna lista del guerrero.
- Procs con bufo en ti: Bloodthrill (Armas), Flurry, Enrage, Blood Craze y Gore Drinker (Furia). Protección no tiene ninguno. Deep Wounds, Weaponmaster o la ira al bloquear no dejan aura, así que no se pueden dibujar.

## Carpetas

- `WarriorGod/`: el addon tal como se instala en `_forever_\Interface\AddOns`. En este PC esa carpeta es una unión (junction) a esta, así que los cambios llegan al juego sin copiar nada: con `/reload` basta, salvo los archivos nuevos, que piden reiniciar el juego.
- `tools/`: `test_addon.py` (pruebas con lupa), `make_procs.py` (texturas de los procs; el viento y la diana son los de HunterGod, las brasas son nuevas), `make_glow.py` (el brillo de la distancia), `build_zip.py` (el zip) y `publish.py` (la subida a CurseForge). El logo y el icono los dibuja `ClassGods\make_logos.py`.
- `curseforge/`: el logo, la descripción de la página y las notas de cada versión.
- `release/`: los zips, que no van al repositorio.

## Probar

`python -I tools/test_addon.py WarriorGod enUS` y lo mismo con `esES`.

En el juego: `/warriorgod abrumar` dice qué responde el juego de Abrumar, Revancha y Ejecutar; `/warriorgod procs`, qué hechizos vigila; `/warriorgod swinglog`, cada `PLAYER_SWING`; `/warriorgod rango`, cada comprobación de distancia; `/warriorgod bufos`, lo que ve del Grito de batalla y la comida.

## Sacar una versión nueva

El proyecto de CurseForge es el **1832577** (`## X-Curse-Project-ID` en el TOC) y el repositorio, alaz-gtn/WarriorGod. La subida necesita la clave de CurseForge en el secreto `CF_API_KEY` del repositorio, que pone el usuario.

1. Cambia `## Version:` en `WarriorGod/WarriorGod.toc` y añade su entrada en `curseforge/changelog.md`.
2. Pasa las pruebas en los dos idiomas.
3. Haz commit, crea la etiqueta `v<versión>` y súbela (`git push origin main v<versión>`). GitHub Actions (`.github/workflows/release.yml`) prueba el addon y lo sube a CurseForge con su nota de cambios. Para ver el zip sin subirlo: `python -I tools/build_zip.py` o `python -I tools/publish.py --dry-run`.

La descripción de la página de CurseForge (`curseforge/description.md`) no la sube `publish.py`: se pega a mano.
