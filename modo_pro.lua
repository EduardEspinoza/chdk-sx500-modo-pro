--[[
  MODO PRO v4 - PowerShot SX500 IS (CHDK 1.6)
  Foto RAW | Timelapse | Exposicion larga - con temporizador, ISO y apertura

@title Modo Pro SX500

  USO:
   1) Entra en <ALT> (pulsacion corta de [reproducir])
   2) MENU -> "Load script from file..." -> modo_pro.lua -> SET
   3) Pulsa el obturador (foto completa) para abrir el menu del script

  FLUJO EN DOS PASOS (evita errores):
   Paso 1 (pantalla de ajustes): eleges valores
     - [basura] cicla la APERTURA (f) - si el port la soporta
     - [set] pasa a la pantalla de lanzamiento
   Paso 2 (pantalla de lanzamiento):
     - [arr][aba] temporizador 0-60s (cuenta regresiva visible,
       cancelable con obturador/DISP)
     - [izq][der] ISO (auto/100/200/400/800/1600)
     - [set] ARRANCA tras la cuenta regresiva

  Menu principal:
     [izq] Foto RAW   [der] Timelapse   [arr] Exposicion larga
     [set] Test de teclas   [aba] Salir

  NOTAS:
   - Volver al menu: DISP o boton de basura u obturador (el que exista
     en el port; usa el TEST para descubrirlo)
   - RAW: activalo UNA vez en MENU CHDK -> RAW parameters -> Save RAW.
     El visor de la camara nunca muestra el RAW (par IMG_x.CR2 en la PC)
   - La apertura por override puede ser clampeada por la camara
     (la SX500 no tiene modo Av nativo): probar valores reales
--]]

-- limpiar consola solo si la libreria console existe en esta build
function cclear()
    if console then
        console.clear()
    end
end

-- is_key seguro: nombres de tecla inexistentes no abortan el script
function isk(nombre)
    local ok, res = pcall(is_key, nombre)
    if ok then
        return res
    end
    return false
end

-- deteccion de "volver" con las teclas que puedan existir en el port
function volver_pulsado()
    if isk("disp") then return true end
    if isk("erase") then return true end
    if isk("shoot_half") then return true end
    if isk("shoot_full") then return true end
    if isk("video") then return true end
    return false
end

-- ===== ajustes globales de la sesion =====
-- apertura (av96 = 96*log2(f)); 0 = sin override
local av_str = { "auto", "3.4", "4.0", "4.5", "5.0", "5.6", "8.0" }
local av_val = { 0, 169, 192, 208, 223, 239, 288 }
-- ISO real; 0/indice 1 = sin override
local iso_str = { "auto", "100", "200", "400", "800", "1600" }
local iso_val = { 0, 100, 200, 400, 800, 1600 }
g_av = 1
g_iso = 2  -- por defecto ISO 100 (mejor para expo larga y series)

function aplicar_ajustes()
    if g_iso > 1 then
        pcall(function() set_iso_real(iso_val[g_iso]) end)
    end
    if g_av > 1 then
        pcall(function() set_av_direct(av_val[g_av]) end)
    end
end

-- pantalla de lanzamiento: temporizador + ISO; devuelve timer (-1 = cancelar)
function pre_arranque(titulo, resumen)
    local timer = 5
    while true do
        cclear()
        print(titulo.." - LISTO")
        print(resumen)
        print("[arr][aba] temporizador  [izq][der] ISO")
        print("[set] ARRANCAR   [obturador] cancelar")
        print("temporizador="..timer.."s   ISO="..iso_str[g_iso])
        wait_click()
        if isk("up") then
            timer = timer + 1
        elseif isk("down") then
            if timer > 0 then timer = timer - 1 end
        elseif isk("left") then
            g_iso = g_iso - 1
            if g_iso < 1 then g_iso = #iso_str end
        elseif isk("right") then
            g_iso = g_iso + 1
            if g_iso > #iso_str then g_iso = 1 end
        elseif isk("set") then
            local n = timer
            local cancela = false
            while n > 0 do
                print("ARRANQUE en "..n.."s (obturador cancela)")
                local t = 1000
                repeat
                    wait_click(250)
                    t = t - 250
                    if volver_pulsado() then cancela = true end
                until (t <= 0) or cancela
                if cancela then return -1 end
                n = n - 1
            end
            return timer
        elseif volver_pulsado() then
            return -1
        end
        if timer > 60 then timer = 60 end
    end
end

function show_menu()
    cclear()
    print("=== MODO PRO SX500 ===")
    print("")
    print("[izq]  Foto RAW")
    print("[der]  Timelapse")
    print("[arr]  Exposicion larga")
    print("[set]  Test de teclas")
    print("[aba]  Salir")
end

function test_teclas()
    cclear()
    print("TEST DE TECLAS")
    print("pulsa teclas para ver su nombre real")
    print("[aba] salir del test")
    local salir = false
    while not salir do
        wait_click()
        local nombre = "?"
        local lista = {
            "up", "down", "left", "right", "set", "disp", "erase",
            "video", "shoot_half", "shoot_full", "zoom_in", "zoom_out",
            "flash", "macro", "mf", "print", "power", "playback", "menu"
        }
        for i, k in ipairs(lista) do
            if isk(k) then
                nombre = k
            end
        end
        if nombre == "down" then
            salir = true
        else
            print("-> tecla: "..nombre)
        end
    end
    cclear()
    print("fin del test")
    sleep(1000)
end

function foto_raw()
    cclear()
    print("FOTO RAW")
    print("[set] preparar disparo")
    print("[obturador/DISP] volver")
    while true do
        wait_click()
        if isk("set") then
            local t2 = pre_arranque("FOTO RAW", "disparo simple   f="..av_str[g_av])
            if t2 >= 0 then
                aplicar_ajustes()
                print("Disparando...")
                shoot()
                print("Listo. El RAW se guarda solo si")
                print("'Save RAW' esta ON en menu CHDK")
                sleep(2000)
            end
            break
        elseif volver_pulsado() then
            break
        end
    end
end

function timelapse()
    local shots = 10
    local interval = 5
    while true do
        cclear()
        print("TIMELAPSE")
        print("[arr][aba] fotos   [izq][der] segundos")
        print("[basura] apertura   [set] siguiente paso")
        print("[obturador/DISP] volver")
        local paso2 = false
        while not paso2 do
            print("fotos="..shots.."   intervalo="..interval.."s   f="..av_str[g_av])
            wait_click()
            if isk("up") then
                shots = shots + 5
            elseif isk("down") then
                if shots > 5 then shots = shots - 5 end
            elseif isk("right") then
                interval = interval + 1
            elseif isk("left") then
                if interval > 0 then interval = interval - 1 end
            elseif isk("erase") then
                g_av = g_av + 1
                if g_av > #av_str then g_av = 1 end
            elseif isk("set") then
                paso2 = true
            elseif volver_pulsado() then
                return
            end
        end
        local t2 = pre_arranque("TIMELAPSE", "fotos="..shots.."  intervalo="..interval.."s")
        if t2 >= 0 then
            aplicar_ajustes()
            cclear()
            print("TIMELAPSE en marcha")
            print("cancela con obturador o DISP")
            local cancelado = false
            local i = 1
            while i <= shots do
                print("foto "..i.."/"..shots)
                shoot()
                if i == 1 then
                    -- la primera foto calibra el enfoque; lo bloqueamos para
                    -- que las siguientes no repitan el autofoco
                    pcall(function() set_aflock(1) end)
                end
                if i < shots then
                    local t = interval * 1000
                    repeat
                        wait_click(250)
                        t = t - 250
                        if volver_pulsado() then cancelado = true end
                    until (t <= 0) or cancelado
                end
                if cancelado then break end
                i = i + 1
            end
            pcall(function() set_aflock(0) end)
            cclear()
            if cancelado then
                print("CANCELADO")
            else
                print("TERMINADO: "..shots.." fotos")
            end
            if g_iso > 1 then
                print("(ISO fijo "..iso_str[g_iso].." queda activo hasta salir)")
            end
            sleep(1500)
        end
    end
end

function expo_larga()
    -- tv96 = 96*log2(segundos), valores precalculados (CHDK Lua es solo-entera)
    local tv96_tab = {
        [1]=0,   [2]=96,  [3]=152, [4]=192, [5]=223, [6]=248, [7]=270, [8]=288,
        [9]=304, [10]=319,[11]=332,[12]=344,[13]=355,[14]=366,[15]=375,[16]=384,
        [17]=392,[18]=400,[19]=408,[20]=415,[21]=422,[22]=428,[23]=434,[24]=440,
        [25]=446,[26]=451,[27]=456,[28]=462,[29]=466,[30]=471,[31]=476,[32]=480,
        [33]=484,[34]=488,[35]=492,[36]=496,[37]=500,[38]=504,[39]=507,[40]=511,
        [41]=514,[42]=518,[43]=521,[44]=524,[45]=527,[46]=530,[47]=533,[48]=536,
        [49]=539,[50]=542,[51]=545,[52]=547,[53]=550,[54]=552,[55]=555,[56]=558,
        [57]=560,[58]=562,[59]=565,[60]=567,[61]=569,[62]=572,[63]=574,[64]=576
    }
    local secs = 10
    while true do
        cclear()
        print("EXPOSICION LARGA")
        print("[arr][aba] +/-1s   [izq][der] +/-5s")
        print("[basura] apertura   [set] siguiente paso")
        print("[obturador/DISP] volver")
        local paso2 = false
        while not paso2 do
            print("tiempo="..secs.."s   f="..av_str[g_av])
            wait_click()
            if isk("up") then
                secs = secs + 1
            elseif isk("down") then
                if secs > 1 then secs = secs - 1 end
            elseif isk("right") then
                secs = secs + 5
            elseif isk("left") then
                if secs > 5 then secs = secs - 5 else secs = 1 end
            elseif isk("erase") then
                g_av = g_av + 1
                if g_av > #av_str then g_av = 1 end
            elseif isk("set") then
                paso2 = true
            elseif volver_pulsado() then
                return
            end
            if secs > 64 then secs = 64 end
            if secs < 1 then secs = 1 end
        end
        local t2 = pre_arranque("EXPO LARGA", "tiempo="..secs.."s   f="..av_str[g_av])
        if t2 >= 0 then
            aplicar_ajustes()
            cclear()
            print("Disparando "..secs.." segundos")
            print("no muevas la camara")
            local tv = tv96_tab[secs]
            pcall(function() set_tv96_direct(-tv) end)
            shoot()
            pcall(function() set_tv96_direct(0) end)
            cclear()
            print("Exposicion completada")
            if g_iso > 1 then
                print("(ISO fijo "..iso_str[g_iso].." queda activo hasta salir)")
            end
            sleep(2000)
        end
    end
end

function restore()
    pcall(function() set_tv96_direct(0) end)
    pcall(function() set_aflock(0) end)
end

-- ===== bucle principal =====
show_menu()
while true do
    wait_click()
    if isk("left") then
        foto_raw()
        show_menu()
    elseif isk("right") then
        timelapse()
        show_menu()
    elseif isk("up") then
        expo_larga()
        show_menu()
    elseif isk("set") then
        test_teclas()
        show_menu()
    elseif isk("down") then
        cclear()
        print("Modo PRO cerrado")
        break
    end
end
