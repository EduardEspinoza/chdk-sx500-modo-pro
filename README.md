# Modo Pro — CHDK para Canon PowerShot SX500 IS

Script de Lua para [CHDK](https://chdk.fandom.com/wiki/CHDK) que convierte la Canon PowerShot SX500 IS en una cámara de "modo pro": menú propio en pantalla con **Foto RAW**, **Timelapse** y **Exposición larga**, flujo de disparo en dos pasos con **temporizador**, y control de **ISO** y **apertura**.

> CHDK es un firmware no oficial que **se carga en la RAM** de la cámara al arrancar: no modifica nada permanente y la cámara vuelve a ser 100% Canon al apagarse. No puede dañar la cámara (peor caso: cuelgue → quitar batería).

## Características del Modo Pro

| Modo | Descripción |
|---|---|
| **Foto RAW** | Disparo simple con ajustes pro y temporizador (útil también para autorretratos) |
| **Timelapse** | N fotos con intervalo ajustable; bloquea el autofoco tras la primera foto (calibración) para disparar mucho más rápido |
| **Exposición larga** | 1–64 s (tabla tv96 precalculada), ideal para estrellas, luz y agua sedosa |
| **Test de teclas** | Descubre los nombres reales de teclas del port (los ports *blind* no mapean todas) |

**Flujo de disparo en dos pasos** (evita errores):

1. **Pantalla de ajustes**: valores principales + **botón de basura** cicla la apertura (f/3.4–8.0 vía override)
2. **Pantalla de lanzamiento**: temporizador 0–60 s con **cuenta regresiva visible y cancelable**, e **ISO** (auto/100/200/400/800/1600). Con ISO fijo las series quedan consistentes entre fotos (sin parpadeo en el timelapse)

## Instalación

### 1. CHDK en la cámara

La SX500 IS (Digic IV, DryOS) tiene port **beta** en CHDK compatible con firmwares 1.00C/D/E:

1. Descarga la build oficial: [sx500is en el autobuild server](https://mighty-hoernsche.de/) (rama estable 1.6.1)
2. Copia el contenido del zip a la **raíz de la tarjeta SD** (FAT32, formateada en la cámara): `DISKBOOT.BIN`, `PS.FI2`, `CHDK/`
3. Carga CHDK: enciende la cámara **en modo reproducción**, `MENU` → **Firmware Update** → OK → logo de CHDK
4. (Opcional) Auto-arranque: con CHDK cargado → *Miscellaneous stuff* → *SD Card* → **Make Card Bootable**, apaga, bloquea la tarjeta (switch LOCK) y enciende normalmente. Para tomar fotos, desbloquea después del arranque (CHDK queda cargado)

### 2. El script

Copia `modo_pro.lua` a `CHDK/SCRIPTS/` en la tarjeta, luego:

1. Entra en modo **\<ALT\>** (pulsación corta del botón de reproducción)
2. `MENU` → **Load script from file…** → `modo_pro.lua` → SET
3. Pulsa el **obturador** (en modo foto) para abrir el menú del script

## Uso rápido

```
=== MODO PRO SX500 ===
[izq]  Foto RAW
[der]  Timelapse
[arr]  Exposicion larga
[set]  Test de teclas
[aba]  Salir
```

- **Volver** al menú: DISP, botón de basura u obturador (según qué tecla mapee el port — usa el Test de teclas para descubrirlo)
- El RAW debe activarse una sola vez en `MENU CHDK → RAW parameters → Save RAW`. El visor de la cámara **nunca muestra el RAW**: se guarda como par `IMG_xxxx.CR2` junto al JPG (visible solo en PC)
- Al terminar un timelapse, une las fotos en video en la PC (30 fotos = 1 s a 30 fps), p. ej. con ffmpeg

## Limitaciones conocidas del port (hallazgos propios)

El port de la SX500 IS es un *blind port* beta. Durante el desarrollo de este script se documentaron:

- **Librería `console` inexistente** en la build 1.6.1 r6355 (el script la usa solo si existe)
- **Lua solo-entera**: no admite literales decimales ni `math.*` completo (el script usa tablas precalculadas)
- **La tecla `disp` no existe** en el mapa del port → `is_key("disp")` lanza `unknown key`; todas las consultas van protegidas con `pcall`
- **Apertura por override**: la SX500 no tiene modo Av nativo; puede ser clampeada por la cámara (probar comparando brillo f/3.4 vs f/8)
- DNG sin calibrar en este port (preferir CR2)
- El período real entre fotos del timelapse = tiempo del disparo + intervalo (procesamiento JPG + escritura ≈ 2-3 s)

## Créditos

- [Proyecto CHDK](https://chdk.fandom.com/wiki/CHDK) y su comunidad ([foro](https://chdk.setepontos.com/), [autobuild](https://mighty-hoernsche.de/))
- Port SX500 IS: hilo oficial en el foro CHDK
- Script `modo_pro.lua`: desarrollo asistido, adaptado específicamente a las restricciones de este port

## Licencia

MIT para el script de este repo. CHDK es GPL — consulta su repositorio para los términos de los binarios oficiales.
