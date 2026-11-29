#!/usr/bin/env bash
# debloat-malmo.sh — deja SOLO Moto Camera 5 y Screenshot Editor entre las apps Moto.
#
# Uso:  ./debloat-malmo.sh
# Es idempotente: si el paquete ya no está, lo dice y sigue.
# Reversible por paquete con:  adb shell cmd package install-existing <paquete>

set -u

KEEP="com.motorola.camera5 com.motorola.screenshoteditor"

PKGS="
com.motorola.batterycare
com.motorola.securityhub
com.motorola.securityhubext
com.motorola.livewallpaper3
com.motorola.securevault
com.motorola.motosecurecore
com.motorola.motosignature.app
com.motorola.motosignature2.app
com.motorola.android.providers.settings
com.motorola.launcher3
com.motorola.launcherconfig
com.motorola.launcherconfig.overlay.amxmx
com.motorola.android.launcher.overlay.retail.global
com.motorola.launcher3.auto_generated_rro_product__
"

echo "== debloat malmo: se conservan camera5 y screenshoteditor =="
for p in $PKGS; do
    case " $KEEP " in *" $p "*) continue ;; esac
    if adb shell "pm path $p" 2>/dev/null | grep -q 'package:'; then
        printf '%-52s ' "$p"
        adb shell "pm uninstall --user 0 $p" 2>&1 | tail -1
    else
        printf '%-52s ya ausente\n' "$p"
    fi
done

echo
echo "== paquetes Moto restantes =="
adb shell 'pm list packages 2>/dev/null | grep -i motorola | sed "s/package://"'
