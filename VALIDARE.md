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

## Probe pe snapshoturile intermediare x64

- `731e5bc`, USB emulat BIOS, alegerea Romana. S-a confirmat `LANG=ro_RO.UTF-8`, launcherul în română, trecerea la Xfce și revenirea. Calamares a afișat româna ca limbă selectată și a tradus pașii. Mesajele Debian și unele butoane Qt din launcher au rămas în engleză.
- `cf2e646`, USB emulat UEFI, alegerea English. S-a confirmat `LANG=en_US.UTF-8`, launcherul și Calamares în engleză. Thwaite a pornit din launcher prin RetroArch/FCEUmm și a răspuns la Start trimis de tastatură. Jocul a afișat meniul de jucători. QEMU a prezentat discul de test gol de 32 GiB ca `/dev/vda`, separat de USB-ul emulat.
- În chroot-ul amd64, comenzile de versiune sau ajutor au pornit RetroArch, Dolphin, DOSBox, MAME, Mednafen, Mupen64Plus, DeSmuME CLI, Stella și PCSX-R. Această probă stabilește pornirea binarului. Jocurile de pe fiecare platformă necesită o probă separată.

## Emulatoare pentru imaginea x64

Direcția actuală pentru livrare este Debian 13 amd64 cu Xfce. Tabelul separă pachetele Debian configurate pentru build de emulatorul cerut atunci când există o alternativă. Verificarea unui pachet instalat, deschiderea lui și rularea unui joc se raportează individual.

| Sisteme | Pachet Debian configurat sau candidat | Excepții |
| --- | --- | --- |
| NES, SNES | FCEUmm, Nestopia și bsnes-mercury | FCEUmm a încărcat Thwaite în RetroArch, în chroot. Snes9x are termeni necomerciali. |
| Nintendo 64 | Mupen64Plus cu pluginurile SDL, RSP HLE și Glide64mk2 | Compatibilitatea pe joc necesită probe. |
| Game Boy, GBC, GBA | RetroArch cu mGBA | Fără BIOS distribuit. |
| DS, 3DS | DeSmuME CLI pentru DS | melonDS și Azahar rămân de integrat. |
| GameCube, Wii | Dolphin | Wii U și Switch necesită validarea separată a unui emulator. Cemu nu este în lista Debian folosită. |
| Xbox, Xbox 360 | xemu și Xenia sunt ținte | Necesită pachete validate. Xenia pe Linux sau Proton rămâne experimental. |
| PlayStation | PCSX-R pentru PS1 | DuckStation, PCSX2 x64, RPCS3 și shadPS4 nu sunt incluse prin lista Debian configurată. shadPS4 este experimental. |
| Sega | Mednafen pentru Genesis și Saturn | Genesis Plus GX, PicoDrive și Flycast nu sunt incluse prin lista de pachete. SG-1000, Master System, Game Gear, Sega CD, 32X și Dreamcast necesită validare distinctă. |
| Arcade, Neo Geo, Atari, PC Engine, DOS | MAME, Stella, Mednafen și DOSBox | MAME pentru Neo Geo depinde de ROM-uri și BIOS compatibile. FBNeo și nucleele Beetle dedicate rămân de integrat. |

[Licențele nucleelor Libretro](https://docs.libretro.com/development/licenses/) · [Modulele Mednafen](https://mednafen.github.io/documentation/).

Cele cinci jocuri aprobate sunt Tobu Tobu Girl, Thwaite, RetroArch 2048 și edițiile Android SuperTuxKart și Mindustry. MIT și CC BY 4.0 se aplică sursei, respectiv activelor Tobu Tobu Girl. Thwaite v0.04 este GPL-3.0-or-later. Core-ul 2048 este publicat cu Unlicense. Thwaite și 2048 au trecut 360 de cadre și au produs capturi din RetroArch în chroot-ul amd64. Au fost testate ecranele de pornire. ROM-ul oficial Tobu Tobu Girl a fost verificat prin SHA-256 și a rulat 360 de cadre în RetroArch cu mGBA pe amd64, până la genericul de introducere. Pentru o ediție Android, trebuie verificate ABI-ul APK, sesiunea Wayland, driverul binder, accelerarea și intrarea de la controller. Mindustry 8-fdroid-160.8 declară ABI x86_64. Gazda WSL de test nu expune dispozitive binder, iar Waydroid și niciun APK nu au fost validate în acest preview. [Tangram Games](https://github.com/SimonLarsen/tobutobugirl) · [Thwaite](https://github.com/pinobatch/thwaite-nes/tree/v0.04) · [Libretro 2048](https://github.com/libretro/libretro-2048) · [Waydroid pe Debian](https://docs.waydro.id/usage/install-on-desktops) · [Mindustry în F-Droid](https://f-droid.org/packages/io.anuke.mindustry/).

## Matrice pentru validarea de producție

| Flux | Verificare cerută |
| --- | --- |
| Debian 13 amd64 Live | BIOS și UEFI, apoi Live USB pe PC-uri x64 reprezentative. Confirmă launcherul, GPU, rețeaua și audio. |
| Calamares | Instalează exclusiv pe un disc virtual gol. Scoate ISO-ul, repornește și validează autentificarea, Xfce și launcherul. Repetă pe BIOS și UEFI pentru amd64. |
| Actualizare și recuperare | După instalare, verifică actualizarea APT și repornirea. Verifică restaurarea fișierelor dintr-un backup pe disc virtual și accesul de recuperare din Live. |
| Magazin și jocuri | Joc Linux local, executabil Windows de test prin UMU, câte un titlu deținut în Steam, Epic și GOG. Validează prefixul, rularea și salvarea după repornire. |
| Controllere | Testează USB, Bluetooth și receptor 2,4 GHz, reconectare, remapare și doi jucători. |
| Desktop și controller | Validează trecerea din launcher în Xfce și revenirea. Repetă navigarea cu tastatură, mouse și controller. |
| Grafică per joc | Verifică Gamescope FSR 1 pe Vulkan disponibil și pornirea directă când lipsește. Probează FSR/XeSS în jocurile care le expun. Probează ANR FG pe GPU acceptat și confirmă că ANR SR/RR sunt indisponibile în preview. |
| Performanță | Verifică manual prioritatea per joc și cont, limita FPS a jocului, temperatura și comportamentul pe baterie. În Maximum FPS măsoară plafonul de 30 FPS al launcherului vizibil și suspendarea randării când este ascuns. Măsoară cu un titlu real și activează un apel Discord în Maximum FPS. |
| BIOS | Verifică recunoașterea hash, refuzul modificării și importul de pe USB și volume de rețea, apoi utilizarea corectă în emulator. |
| Servicii și publicare | Autentificări ale serviciilor aprobate, sincronizare salvări, achievements unde este permis, telemetrie opțională și validarea licențelor. |

Testele unitare verifică topologia, opțiunile FPS, precedența preferințelor, persistența, protecția la suprascrierea BIOS, argumentele jocurilor și prefixurile UMU. Testul Qt încarcă QML și lansează un proces local real prin biblioteca launcherului.

Funcții rămase pentru producție includ administrarea completă a controllerelor din interfață, profilarea și managementul activ CPU/GPU/RAM pe hardware, integrările de autentificare și salvări, achievements, telemetrie opt-in, recuperare validată și testul de apel Discord în Maximum FPS. Paleta provizorie rămâne până la identificarea unei fotografii de referință fără ambiguitate.
