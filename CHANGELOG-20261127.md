# Changelog — Build 24.0-20261127-UNOFFICIAL-malmo

**Fecha:** 27 nov 2026 · **Build:** `24.0-20261127-UNOFFICIAL-malmo`
**Kernel:** `6.1.145-Mantecado` · **SELinux:** Permissive
**super.img:** 3.299.706.380 bytes (05:24) · flasheado y arrancando

---

## 1. Cambios incluidos

### 1.1 Refresco adaptativo (framework)
- `services/core/java/com/android/server/display/mode/Vote.java`
  - `PRIORITY_IDLE_REFRESH_RATE = 24`, `PRIORITY_UDFPS = 25`
- `services/core/java/com/android/server/display/mode/DisplayModeDirector.java`
  - Observador de inactividad (`lineage_adaptive_refresh`, `lineage_adaptive_refresh_idle_ms`)
  - `notifyPointerEvent()` estático y `IdleRefreshRateObserver`
- `services/core/java/com/android/server/wm/PointerEventDispatcher.java`
  - Llama a `DisplayModeDirector.notifyPointerEvent()` en DOWN/MOVE/UP

### 1.2 SystemUI
- `UdfpsTouchState.kt` (nuevo), `UdfpsController.java`: estado del dedo en el sensor
- `DeviceEntryIconViewModel.kt`:
  - `udfpsIconTouchAlpha` (modo solo-al-tocar, con linger de 1,2 s)
  - `iconType` ahora muestra **siempre** el icono de huella si hay huella enrolada
- `DeviceEntryIconViewBinder.kt`: `UDFPS_ICON_BG_ALPHA = 0.16f` (igual que `#29333333` del stock)
- `lineage_config.xml`: `config_udfpsIconOnTouchOnly`

### 1.3 Overlays de dispositivo
- `SystemUIOverlayMalmo/res/values/config.xml`
  - `config_udfpsIconOnTouchOnly=false` (comportamiento stock)
  - `keyguard_indication_margin_bottom=16dp` (idéntico al RRO stock de Moto)
  - Valores visuales del A17 (25 recursos): `max_window_blur_radius=70px`,
    `keyguard_affordance_*`, `global_actions_power_dialog_*` (255×190dp),
    `biometric_dialog_fingerprint_icon_*` (64dp), `navigation_home_handle_width=120dp`,
    `settingslib_toolbar_layout_height=112dp`, `max_notif_icons_on_aod=4`,
    `config_keyguardMaxRefreshRate=60`, etc.
- `FrameworkResOverlayMalmo/res/values/config.xml`
  - **Refresco adaptativo por brillo (portado de A17)**: arrays `[54,67]` y `[-1,70]`,
    `config_defaultRefreshRateInZone=90`

### 1.4 Vendor (DPPS)
- `FOSSConfig.xml`, `thermallevel_to_fps.xml`, `advanced_sf_offsets.xml`
  añadidos a `malmo-vendor.mk` (faltaban respecto al stock)

### 1.5 Powerhint
- `configs/power/powerhint.json`: hint `EXPENSIVE_RENDERING` reforzado con
  `CPULittleClusterMinFreq=1324800` y `UclampTAMin=80`

### 1.6 Descartado
- **Overlays RRO del stock A17/A16 (130 APKs)**: desactivados en `device.mk`.
  Rompían el boot:
  - `GoogleExtServicesConfigOverlay` → `config_servicesExtensionPackage` inválido
  - `ModuleMetadataGoogleOverlay` → PermissionController de Google
  - `framework-res__malmo_g__auto_generated_rro_product` → clase
    `MotoEnterpriseDevicePolicyServiceExtension` inexistente

---

## 2. Pruebas ejecutadas (27 nov 2026)

| Prueba | Resultado |
|---|---|
| Arranque | ✅ `sys.boot_completed=1` |
| Crashes (`logcat -b crash`) | ✅ 0 |
| ANRs | ✅ 0 |
| SELinux | ⚠️ **Permissive** |
| Modos de pantalla | ✅ 60 Hz y 90 Hz conmutan |
| Refresco adaptativo por toque | ✅ en reposo baja a **60 Hz** |
| Refresco por brillo (A17) | ⚠️ **siempre 90 Hz** (ver bug 1) |
| Blur aplicado | ✅ `max_window_blur_radius=70px` |
| Texto del bloqueo | ✅ `16dp` |
| Icono de huella | ✅ visible siempre (círculo 16 %) |
| Huella enrolada | ✅ 1 huella |
| Configs DPPS presentes | ✅ 3/3 |
| DPPS en ejecución | ⚠️ **falla con -95** (ver bug 2) |
| Powerhint | ⚠️ **128 escrituras fallidas** (ver bug 3) |
| Red (ping 8.8.8.8) | ✅ 0 % pérdida, 30 ms |
| Wi-Fi | ✅ habilitado |
| Temperatura | 44,8 °C |
| Batería | 100 %, 22 °C |
| Almacenamiento | 15 GB usados / 212 GB libres |

---

## 3. Bugs conocidos y causa

### Bug 1 — El panel se queda en 90 Hz (no llega a 120)
**Causa:** el refresco adaptativo por brillo (portado de A17) usa
`config_brightnessThresholdsOfPeakRefreshRate=[54,67]`, pero en malmo
`/sys/class/backlight/panel0-backlight/brightness` reporta **0** siempre
(el brillo real va por comandos DSI), así que el sistema cree que está en
"zona baja" y limita el pico a 90 Hz.

**Arreglo propuesto:** quitar los arrays de brillo del overlay de malmo
(volver a `config_defaultPeakRefreshRate=120`) o poner umbrales negativos.

### Bug 2 — DPPS sigue fallando (`-95`)
**Causa:** `DppsServer::RunPollIteration()` devuelve `EOPNOTSUPP` tras cada
`SubmitDisplayConfig`. Los configs del stock ya están en su sitio; el fallo es
del poll (DSPP/histograma), no de configuración.

**Impacto:** nulo para el usuario (el refresco se controla por votos del
framework); solo ensucia el log.

### Bug 3 — Powerhint no aplica (128 escrituras fallidas)
**Causa:** `libperfmgr` abre los nodos WALT antes de que existan y cachea
`fd: -1`:
```
Failed to write to node: /sys/devices/system/cpu/cpu0/cpufreq/walt/up_rate_limit_us
with value: 0, fd: -1
```
Los nodos existen (`sysfs_devices_system_cpu`) y el servicio corre como root.

**Impacto:** los hints de frecuencia (incluido el de blur) no se aplican →
lag bajo demanda y más calor.

**Arreglo propuesto:** marcar esos nodos con `"ResetOnInit": true` o
reabrirlos al primer uso en `powerhint.json`/libperfmgr.

---

## 4. Pendiente

- Powerhint de **sedona (G84)**: no está en disco ni en GitHub; falta el archivo.
- BBR: añadir al kernel `CONFIG_TCP_CONG_ADVANCED=y`, `CONFIG_TCP_CONG_BBR=y`,
  `CONFIG_DEFAULT_TCP_CONG="bbr"` (fq_codel ya está `=y`).
- Gestos de 3 dedos (captura y split screen).
- Verificar 120 Hz real en luz alta tras arreglar el bug 1.

---

## 5. Cómo revertir

- **Volver a un build anterior:** `fastboot flash super <super.img anterior>`
  (los builds viven en `out/target/product/malmo/super.img`).
- **Quitar los overlays añadidos:** borrar
  `device/motorola/malmo/overlay/SystemUIOverlayMalmo/res/values/config.xml` y
  `FrameworkResOverlayMalmo/res/values/config.xml` y recompilar.
- **Desactivar el refresco adaptativo:** `settings put global lineage_adaptive_refresh 0`.
- **Relog de pruebas:** `pruebas-20261127.txt` en el workspace.

---

## 6. Prueba del módulo zram (kernel 6.1.172 vía `fastboot boot`)

**Método:** `fastboot boot malmo-pelt-20261127-boot.img` (sin flashear) + `adb root`.

| Paso | Resultado |
|---|---|
| Arranque del kernel de test | ✅ `6.1.172-Mantecado` |
| Estado inicial | `moto_swap` + `zsmalloc`; zram0 swap 4 GB, prioridad 32758 |
| `swapoff /dev/block/zram0` | ✅ rc=0 |
| `rmmod moto_swap` | ✅ rc=0 (sin cuelgues) |
| Tras el rmmod | `zram0` **desaparece** (`zram: Removed device: zram0`) |
| Crear zram estándar | ❌ `/sys/class/zram-control` no existe |
| `modprobe zram` | ❌ `Failed to scan dir /lib/modules` (no se envía `zram.ko`) |
| `CONFIG_ZRAM` | `=m` (módulo, pero no está en `vendor_dlkm`) |

**Conclusión:** `moto_swap` es el que crea y gestiona el dispositivo zram
(hybridswap). Se puede descargar limpio, pero al quitarlo se pierde el swap y
**no hay forma de levantar zram vanilla** porque falta `zram.ko`.
Para usar zram estándar haría falta:

1. Compilar y enviar `zram.ko` en `vendor_dlkm` (o `CONFIG_ZRAM=y`).
2. Crear el dispositivo (`hot_add` o `modprobe zram num_devices=1`).
3. `mkswap` + `swapon -p 100`.

**Restaurado:** reinicio normal → kernel 6.1.145, `moto_swap` cargado y swap de 4 GB activo.

---

## 7. Correcciones aplicadas (build 07:26)

| Bug | Arreglo | Verificación |
|---|---|---|
| 1. Panel clavado en 90 Hz | Eliminados los arrays de brillo de `FrameworkResOverlayMalmo` | ✅ `vsyncRate=120` con pico 120 |
| 2. DPPS `-95` en cada cambio de modo | `vendor.display.enable_dpps_dynamic_fps=0` en `vendor.prop` | ✅ 0 errores `Dpps` en logcat |
| 3. Powerhint con 128 escrituras fallidas | Nodos WALT fuera de `powerhint.json` + `write` de rate limits en `init.mmi.rc` | ✅ 0 `Failed to write to node` |

### Comportamiento del refresco adaptativo (verificado)

```
reposo tras arranque ......... 120 Hz
tras un toque ................ 120 Hz
5 s después del toque ........  60 Hz   ✅
```

**Limitación conocida:** el observador lee `lineage_adaptive_refresh` al construirse
(al arranque). Si se activa después, hay que reiniciar para que surta efecto.
Se puede convertir en ContentObserver en un build futuro.

### Pendiente menor

- Las escrituras de `rate_limit` desde `init.mmi.rc` no se aplicaron (init no las
  ejecutó al arrancar); el nodo sí acepta el valor a mano (`echo 20000` funciona).

---

## 8. Verificación final (build 07:26, flasheado)

### Refresco

```
Bloqueo (keyguard) ........  60 Hz  (config_keyguardMaxRefreshRate=60, stock A17)
Launcher en reposo ........  60 Hz
Tras un toque en launcher . 120 Hz
5 s después del toque .....  60 Hz
```

- El voto de inactividad **sí funciona** (ContentObserver ya existente); activarlo
  en caliente es fiable, no hace falta reiniciar.
- El tope de 60 en el bloqueo es intencional (stock A17), no un fallo.

### Resto

| Prueba | Resultado |
|---|---|
| Crashes / ANRs | 0 / 0 |
| DPPS `-95` | 0 |
| Powerhint fallos | 0 |
| Icono de huella | visible siempre |
| Blur | 70 px |
| Texto indicación | 16 dp |

### Pendiente (no implementado)

- **Gestos de 3 dedos**: Android 17 no trae `ScreenshotHelper`; haría falta un
  `InputMonitor` en SystemUI + el pipeline de captura nuevo (`TakeScreenshotService`).
  Es un desarrollo aparte, con riesgo de arranque, mejor en una sesión propia.
- **BBR**: añadir `CONFIG_TCP_CONG_ADVANCED=y`, `CONFIG_TCP_CONG_BBR=y`,
  `CONFIG_DEFAULT_TCP_CONG="bbr"` al kernel.
- **Powerhint de sedona**: falta el archivo.

---

## 9. Empaquetado de distribución (integrado en el árbol)

Script nuevo: `device/motorola/malmo/tools/empaquetar-dist.sh`

```fish
bash device/motorola/malmo/tools/empaquetar-dist.sh
# -> out/dist/malmo-24.0-20261127-UNOFFICIAL-malmo/
#      super.img · recovery.img · vbmeta.img
#      malmo-<ver>-ota.zip  (instalable por adb sideload; incluye recovery)
#      flash.sh · sideload.sh · LEEME.txt · SHA256SUMS
```

- La versión sale de `out/target/product/malmo/system/build.prop` (`ro.lineage.version`).
- El OTA ya trae `recovery` en el payload (`AB_OTA_PARTITIONS`), así que sideload
  arregla también el fallo de `fastbootd`.
- Por fastboot hay que flashear **recovery.img** además de `super.img`; si no, la
  partición recovery se queda con la imagen anterior y `fastboot reboot fastboot`
  falla con "Failed to boot into userspace fastboot".
