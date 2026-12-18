#!/bin/bash
# Verifica completa unica sul risultato unito di un'ondata (git bash).
#
# Fa, in quest'ordine, e si ferma se la build e' rotta:
#   1. build pulita di tutti i progetti, Release, Win32 e Win64 (build.bat all Release both clean)
#   2. Debug Win32 di cinque giochi (ReportMemoryLeaksOnShutdown, rami {$IFDEF DEBUG})
#   3. tutte le suite DUnitX a 32 e 64 bit (build.bat tests Release both): esecuzioni, test, falliti, errori, perdite
#   4. golden di parita' del motore: 88 (Doom, Heretic, Hexen, Strife) + 10 (Radix, Speed), modi 8 e 32 bit,
#      piu' i golden dell'automap (Tests\Data\Parity\Automap: 3 copioni per gioco, 18 esecuzioni, issue #246 e #271)
#   5. script F02 del motore di Doom contro il "prima" (la prova si fa con il commit di partenza: vedi sotto)
#   6. salvataggi di Heretic, Hexen, Strife e Doom contro il worktree di riferimento
#   7. Quake3Server headless a 32 e 64 bit
#   8. prova dei percorsi PK3 (un gioco alla volta)
# Le impronte OpenGL non ci sono: si fanno a parte con Tools\Verifica\opengl\Compila.ps1 e Impronte.ps1
# (vedi docs\PARITA_MOTORE.md), con -OldTree uno worktree del commit pubblicato prima.
#
# Uso:  bash Tools/Verifica/Verifica-Completa.sh <etichetta> > risultato.txt
#       <etichetta> = prefisso dei file nella cartella temporanea (es. w52)
# Prerequisiti: `C:\Progetti\DelphiDoom-ref` = worktree del commit di riferimento gia' costruito a Win32 Release
# (exe e DLL in bin\Win32\Release), `C:\ddparity_266_f02\prima-Doom` = uscite dello script F02 del commit di partenza,
# i dati di gioco in bin\<Gioco> e Reference\openarena.

cd "$(dirname "$0")/../.." || exit 2
N=${1:-verifica}
T=$(cygpath -u "$TEMP")
PS='powershell -NoProfile -ExecutionPolicy Bypass -File'
R='C:\Progetti\DelphiDoom-ref\bin\Win32\Release'

cmd //c "Tools\\build.bat all Release both clean" > "$T/${N}_all.txt" 2>&1
echo "all=$? fallite=$(grep -c FALLITA "$T/${N}_all.txt")"
if grep FALLITA "$T/${N}_all.txt" | grep -qv Quake3Server; then
  grep -E "error [EF]" "$T/${N}_all.txt" | sed -E 's/ \[C:.*//' | sort -u | head -15 | cut -c1-220
  echo "FINE (build rotta)"
  exit 1
fi

$PS Tools/Compila-Interbloccato.ps1 -Progetti Doom32,Heretic32,Hexen32,Strife32,GLDoom32 -Configurazione Debug 2>&1 | grep -E "uscita [1-9]|falliti"

cmd //c "Tools\\build.bat tests Release both" < /dev/null > "$T/${N}_tests.txt" 2>&1
echo "tests=$? fallite=$(grep -c FALLITA "$T/${N}_tests.txt")"
awk -F: '/Tests Found/{f+=$2; n++} /Tests Failed/{x+=$2} /Tests Errored/{e+=$2} /Tests Leaked/{l+=$2} END{printf "esecuzioni=%d test=%d falliti=%d errori=%d leak=%d\n", n, f, x, e, l}' "$T/${N}_tests.txt"

$PS Tools/Verifica/185/Confronta-Golden.ps1 -Game Doom,Heretic,Hexen,Strife > "$T/${N}_golden.txt" 2>&1
echo "golden=$? $(tail -1 "$T/${N}_golden.txt")"; grep -E "DIVERS" "$T/${N}_golden.txt" | head -3
$PS Tools/Verifica/185/Confronta-Golden.ps1 -Game Radix,Speed > "$T/${N}_golden2.txt" 2>&1
echo "golden-radix-speed=$? $(tail -1 "$T/${N}_golden2.txt")"
$PS Tools/Verifica/246/Confronta-Automap.ps1 -Game Doom,Heretic,Hexen,Strife > "$T/${N}_automap.txt" 2>&1
echo "golden-automap=$? $(tail -1 "$T/${N}_automap.txt")"; grep -E "STATO|FOTOGRAMMA|FALLITA" "$T/${N}_automap.txt" | head -3

$PS Tools/Verifica/266/Prova-ScriptF02.ps1 -Exe "$(cygpath -w "$PWD/bin/Win32/Release/Doom/Doom32.exe")" -Tag dopo > /dev/null 2>&1
echo "script Doom: $($PS Tools/Verifica/266/Prova-ScriptF02.ps1 -Compare prima,dopo 2>&1 | tr '\n' ' ')"

$PS Tools/Verifica/40/Prova-Salvataggi.ps1 -Picks 1 -AllLoads -RefExe "Doom=$R\\Doom\\Doom32.exe;Heretic=$R\\Heretic\\Heretic32.exe;Hexen=$R\\Hexen\\Hexen32.exe;Strife=$R\\Strife\\Strife32.exe" > "$T/${N}_save.txt" 2>&1
echo "salvataggi=$? $(grep -E '^(Doom|Heretic|Hexen|Strife) +:' "$T/${N}_save.txt" | tr -s ' ' | tr '\n' ' ')"

for p in Win32 Win64; do
  rm -rf "$T/q3h"; mkdir -p "$T/q3h"
  timeout 200 "bin/$p/Release/Tools/Quake3Server.exe" -fs_basepath 'C:\Progetti\DelphiDoom\Reference\openarena\openarena-0.8.8' +set fs_homepath "$(cygpath -w "$T/q3h")" +set g_gametype 0 +set sv_maxclients 8 +map oa_dm1 +addbot Sarge 3 +addbot Major 3 -cgame -frames 300 > "$T/q3r.txt" 2>&1
  echo "Q3 $p uscita=$? $(grep -E '^Fatal' "$T/q3r.txt" | head -1)"
done

for g in Doom Heretic Hexen Strife; do
  $PS Tools/Verifica/48/Prova-Pk3.ps1 -Games $g > "$T/${N}_pk3_$g.txt" 2>&1
  echo "pk3 $g=$? $(tail -1 "$T/${N}_pk3_$g.txt")"
done
echo FINE
