# Matrice de validare ClauxOS 0.3

## Rezultate locale din 10–11 decembrie 2026

| Verificare | Rezultat observat |
| --- | --- |
| Teste unitare | 11 din 11 au trecut în Debian 13 pe WSL 2 și în Windows. Cele cinci probe noi acoperă flagurile Gamescope, pornirea directă și validarea ANR. |
| Qt6/QML și biblioteca locală | Încărcare QML, persistența profilului per joc și lansare reală a unui proces Linux. Scurtăturile PlayStation Plus și Remote Play au fost verificate ca destinații Sony. |
| Launcher reproiectat | Verificat în 1280×720 și 800×480. Testul QML a verificat focus prin săgeți, semnalele folosite de SDL pentru Bibliotecă, Adaugă, Magazine, Setări, Înapoi și Desktop, plus minimizare și revenire. |
| Windows prin UMU | Un executabil Windows compilat pentru test a rulat prin launcher cu UMU 1.4.4 și UMU-Proton 11.0-2e, a creat prefixul separat și a scris marcajul de succes. Runtime-ul a raportat avertismente grafice în WSL, deci această verificare acoperă executarea programului de test. |
| Debian 13 amd64 | Launcherul a trecut testul offscreen din chroot-ul imaginii. SquashFS a fost generat. Bootul de pe USB emulat a ajuns la launcher în BIOS și UEFI. Calamares a încheiat instalarea pe discul virtual BIOS de 32 GiB. Pornirea fără ISO a ajuns la LightDM. |
| Debian 12 i386 | Chroot-ul raportează i386. Modulul QtQuick 6.4 a trebuit adăugat explicit pe Debian 12. După instalare, launcherul a raportat fereastra vizibilă în FullScreen, cu un avertisment Qt legat de proprietățile ferestrei. Bootul de pe USB emulat a ajuns la launcher în KVM, cu long mode oprit. A trecut comutarea la Xfce și înapoi. În TCG cu modelul Atom N270, s-a observat un avertisment console-setup și pornirea a rămas în live-config pe durata probei. |
| Servicii externe | Autentificarea în magazine, PlayStation Cloud Streaming, Remote Play și apelul Discord așteaptă verificare în condițiile necesare. |

Pregătirea mediului a inclus Debian WSL 2, QEMU cu KVM și OVMF. O interogare WSL a expirat în timpul buildurilor concurente. Mediul a redevenit accesibil și buildurile au continuat. Fotografia de referință nu a putut fi identificată în materialul salvat, iar paleta rămâne provizorie.

## Launcher cu identitatea CLAUX și imagini bilingve

Snapshotul pentru imagini este `731e5bc69928d0eebb2892748636986f08071edc`. Au trecut 11 teste, lansarea unui proces Linux și proba de navigare Qt prin semnalele folosite de SDL. Turul conține 22 de capturi din aplicația rulată, cu prima pornire, profilul Demo, limba română și engleză, precum și cadre la 720p și 1080p. Navigarea la SuperTuxKart a schimbat imaginea principală. Testele QEMU din tabelul anterior aparțin imaginilor de bază.

## Matrice pentru validarea de producție

| Flux | Verificare cerută |
| --- | --- |
| Debian 13 amd64 Live | BIOS și UEFI, apoi Live USB pe PC-uri x64 reprezentative. Confirmă launcherul, GPU, rețeaua și audio. |
| Debian 12 i386 Live | VM cu procesor i686 fără long mode, apoi hardware i386 real cu PAE. Confirmă Xfce, Qt6 și arhitectura pachetelor. |
| Calamares | Instalează exclusiv pe un disc virtual gol. Scoate ISO-ul, repornește și validează autentificarea, Xfce și launcherul. Repetă pe BIOS și UEFI pentru amd64. |
| Actualizare și recuperare | După instalare, verifică actualizarea APT și repornirea. Verifică restaurarea fișierelor dintr-un backup pe disc virtual și accesul de recuperare din Live. |
| Magazin și jocuri | Joc Linux local, executabil Windows de test prin UMU, câte un titlu deținut în Steam, Epic și GOG. Validează prefixul, rularea și salvarea după repornire. |
| i386 și jocuri | Validează un titlu nativ i386 și un titlu de test cu un core RetroArch disponibil. Califică separat fiecare core și titlu. |
| Controllere | Testează USB, Bluetooth și receptor 2,4 GHz, reconectare, remapare și doi jucători. |
| Desktop și controller | Validează trecerea din launcher în Xfce și revenirea. Repetă navigarea cu tastatură, mouse și controller. |
| Grafică per joc | Verifică Gamescope FSR 1 pe Vulkan disponibil și pornirea directă când lipsește. Probează FSR/XeSS în jocurile care le expun. Probează ANR FG pe GPU acceptat și confirmă că ANR SR/RR sunt indisponibile în preview. |
| Performanță | Verifică manual prioritatea per joc și cont, limita FPS a jocului, temperatura și comportamentul pe baterie. În Maximum FPS măsoară plafonul de 30 FPS al launcherului vizibil și suspendarea randării când este ascuns. Măsoară cu un titlu real și activează un apel Discord în Maximum FPS. |
| BIOS | Verifică recunoașterea hash, refuzul modificării și importul de pe USB și volume de rețea, apoi utilizarea corectă în emulator. |
| Servicii și publicare | Autentificări ale serviciilor aprobate, sincronizare salvări, achievements unde este permis, telemetrie opțională și validarea licențelor. |

Testele unitare verifică topologia, opțiunile FPS, precedența preferințelor, persistența, protecția la suprascrierea BIOS, argumentele jocurilor și prefixurile UMU. Testul Qt încarcă QML și lansează un proces local real prin biblioteca launcherului.

Funcții rămase pentru producție includ administrarea completă a controllerelor din interfață, profilarea și managementul activ CPU/GPU/RAM pe hardware, integrările de autentificare și salvări, achievements, telemetrie opt-in, recuperare validată și testul de apel Discord în Maximum FPS. Paleta provizorie rămâne până la identificarea unei fotografii de referință fără ambiguitate.
