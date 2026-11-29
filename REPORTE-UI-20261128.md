# Diagnóstico de fluidez UI — malmo (28-nov-2026)

Dispositivo: moto g85 5G · Android 17 · kernel **6.1.145-Mantecado** (build #6, 22-nov)

## 1. Medición de la grabación

Grabación `ui_jank.mp4` (18 s de scroll en Launcher3 con `input swipe`):

| Métrica | Valor |
|---|---|
| Frames decodificados | 782 (~43 fps efectivos por VFR del encoder) |
| Frames duplicados (freeze visual) | **3 (0.4 %)** — ninguna racha > 4 frames |
| `gfxinfo` Launcher3 | 647 frames, **janky 21 (3.25 %)** |
| Percentiles | p50 **8 ms**, p90 12 ms, p95 15 ms, p99 **22 ms** |

→ El scroll no muestra congelamientos largos; el jank medido es bajo/medio. No es “UI rota”.

## 2. Pantalla atrapada a 60 Hz

- Panel: 1080×2400, modos 120/90/60 Hz (`defaultModeId=1`, 120 Hz).
- Estado real: `mActiveModeId=3` (**60 Hz**), `mDisplayModeSpecs primary=(60,60)`.
- `settings get system peak_refresh_rate` = **120**, pero SurfaceFlinger reporta
  `peak-refresh-rate: 60.00 Hz`.
- Forzar `min_refresh_rate=120` no cambia nada.

→ La política de refresco queda clavada en 60 Hz (overlay/ROM o DisplayModeDirector),
no es algo que el kernel decida.

## 3. Hilo de Dolby al 100 % de CPU (desde el arranque)

```
TID 4779  audioserver  R  100%  Dolby Pregain H  android.hardware.audio.service
TIME+ 3:20 en 4 min de uptime
```

- Persiste tras `pm disable-user co.aospa.dolby`, `am force-stop` y reiniciar audioserver.
- El efecto Dolby (Effect ID 11, “Dolby Laboratories”, sesión 0) se carga desde el HAL
  de audio y procesa en bucle.
- Un núcleo al 100 % explica calor, consumo y parte del jank; el loadavg era 3.29.

## 4. Señales del kernel

- Frecuencias normales y escalando (A55 691 MHz–1.8 GHz, A78 hasta 2.3 GHz), governor `walt`.
- GPU en 266 MHz en reposo (msm-adreno-tz).
- Sin throttling térmico en dmesg; backlight normal.
- `dmesg`: fallo conocido de GNSS (`vendor.samsung.hardware.gnss`), no relacionado.
- El dispositivo se reinició durante la prueba de modo de pantalla (`bootreason=reboot,shell`).

## 5. Veredicto

**No parece el kernel.** Los dos problemas medibles son de userspace:

1. **Efecto Dolby** girando al 100 % en `audioserver` (bug del port Dolby/audio HAL).
2. **Política de refresco a 60 Hz** pese a panel de 120 Hz y setting en 120.

El kernel 6.1.145-Mantecado escala bien y no throttlea; su única carga extra es la que
genera el hilo de Dolby.

## 6. Siguiente paso

1. Quitar/desactivar el efecto Dolby en `/vendor/etc/audio_effects.xml` (o el toggle de la
   ROM) y verificar que el hilo desaparece → debería bajar temperatura y mejorar fluidez.
2. Arreglar el 120 Hz (overlay `config_peakRefreshRate` o ajuste de DisplayModeDirector).
3. A/B con kernel stock: `fastboot boot` del boot.img de stock con los mismos módulos;
   si el hilo Dolby y los 60 Hz persisten, queda confirmado que no es el kernel.
