# Matrice de validare ClauxOS 0.3

| Flux | Verificare cerută |
| --- | --- |
| Debian 13 amd64 Live | BIOS, UEFI și stick pe Intel Core i3-6100U. Confirmă launcherul, GPU, rețeaua și audio. |
| Debian 12 i386 Live | VM cu procesor i686 fără long mode, apoi hardware i386 real cu PAE. Confirmă Xfce, Qt6 și arhitectura pachetelor. |
| Calamares | Instalează exclusiv pe un disc virtual gol. Scoate ISO-ul, repornește și validează autentificarea, Xfce și launcherul. Repetă pe BIOS și UEFI pentru amd64. |
| Actualizare și recuperare | După instalare, verifică actualizarea APT și repornirea. Verifică restaurarea fișierelor dintr-un backup pe disc virtual și accesul de recuperare din Live. |
| Magazin și jocuri | Joc Linux local, executabil Windows de test prin UMU, câte un titlu deținut în Steam, Epic și GOG. Validează prefixul, rularea și salvarea după repornire. |
| i386 și jocuri | Validează un titlu nativ i386 și un titlu de test cu un core RetroArch disponibil. Califică separat fiecare core și titlu. |
| Controllere | Testează USB, Bluetooth și receptor 2,4 GHz, reconectare, remapare și doi jucători. |
| Performanță | Verifică manual prioritatea per joc și cont, limita FPS, temperatura și comportamentul pe baterie. Măsoară cu un titlu real și activează un apel Discord în Maximum FPS. |
| BIOS | Verifică recunoașterea hash, refuzul modificării și importul de pe USB și volume de rețea, apoi utilizarea corectă în emulator. |
| Servicii și publicare | Autentificări ale serviciilor aprobate, sincronizare salvări, achievements unde este permis, telemetrie opțională și validarea licențelor. |

Testele unitare verifică topologia, opțiunile FPS, precedența preferințelor, persistența, protecția la suprascrierea BIOS, argumentele jocurilor și prefixurile UMU. Testul Qt încarcă QML și lansează un proces local real prin biblioteca launcherului.

Funcții rămase pentru producție includ administrarea completă a controllerelor din interfață, profilarea și managementul activ CPU/GPU/RAM pe hardware, integrările de autentificare și salvări, achievements, telemetrie opt-in, recuperare validată și testul de apel Discord în Maximum FPS. Paleta provizorie rămâne până la identificarea unei fotografii de referință fără ambiguitate.
