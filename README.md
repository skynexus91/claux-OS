# ClauxOS 0.3 Preview

Acest ClauxOS 0.3 Preview vizează PC-uri x64 compatibile. Sesiunea Debian/Xfce pornește cu launcherul Qt6/QML pe tot ecranul pentru navigare cu controllerul. Alege Desktop pentru Xfce cu tastatură și mouse. Revino prin Alt+Tab sau prin butonul ClauxOS 0.3 din bara Xfce. Dacă ai închis launcherul, pornește-l din meniul Aplicații. Launcherul are interfață în română și engleză, profiluri offline, bibliotecă configurabilă, diagnostic și acces la clienți și pagini oficiale. Aceasta este o etapă de validare locală.

## Stadiu verificat

ClauxOS 0.3 este în stadiu de preview. Unsprezece teste unitare și testele Qt, lansare Linux și lansare Windows prin UMU-Proton au trecut în Debian 13 pe WSL 2. A trecut și încărcarea launcherului din sistemul de fișiere amd64 pregătit pentru imagine. ISO-ul amd64 de bază a ajuns la launcher de pe USB emulat în QEMU, în BIOS și UEFI. Buildurile ISO de bază, profilurile grafice și interfața reproiectată au rezultate de validare separate. Matricea din [VALIDARE.md](VALIDARE.md) consemnează rezultatele pe fiecare flux.

## Consolă și desktop

Acasă afișează ultimul joc lansat și istoricul profilului. Butonul Continuă jocul înseamnă relansarea titlului ales, iar încărcarea salvării rămâne în joc. Când nu există jocuri, ecranul oferă adăugarea primului joc și lista de magazine. Ilustrația este opțională și provine dintr-un fișier PNG, JPEG sau WebP ales de utilizator. Navighează cu D-pad sau săgeți. Folosește A sau Enter pentru deschidere și B sau Esc pentru închiderea meniurilor. Câmpurile de text folosesc tastatura. Desktop este vizibil în antet și poate fi deschis cu F3.

## Construire și verificare

Gazdă de build Debian 13 amd64, acces root și director de build pe un sistem de fișiere Linux. În WSL 2, folosește un director sub `/var/tmp` pentru build. Sursa și destinația ISO pot fi pe NTFS. Scriptul folosește arhivele semnate Debian ale ediției alese. Pachetele din acele arhive se actualizează în timp, deci conținutul imaginilor poate varia între builduri.

```sh
sudo apt install live-build debootstrap xorriso squashfs-tools grub-pc-bin \
  grub-efi-amd64-bin isolinux syslinux-common qemu-system-x86 qemu-utils ovmf python3
sudo bash scripts/build-iso.sh /var/tmp/claux-amd64 "$PWD/build" amd64
(cd build && sha256sum -c *.iso.sha256)
bash scripts/boot-vm.sh build/ClauxOS-0.3-preview-amd64.iso bios
bash scripts/boot-vm.sh build/ClauxOS-0.3-preview-amd64.iso uefi
```

Imaginea x64 folosește Debian 13 și include boot Live pentru BIOS și UEFI. Pentru probleme la pornirea Live, meniul Debian include intrarea fail-safe. Validarea UEFI din QEMU folosește OVMF fără Secure Boot. Aplicațiile și driverele pot cere extensii CPU, GPU ori firmware suplimentare. Pragurile RAM și de stocare pentru hardware fizic rămân de calificat. Compară SHA-256 înainte să scrii ISO-ul ca imagine pe un stick USB, verifică unitatea selectată și pornește mai întâi sesiunea Live. Instalarea și repornirea trebuie verificate pe un disc virtual nou înainte de instalarea pe hardware real.

Pentru boot de pe USB emulat adaugă `CLAUX_VM_MEDIA=usb`. Pentru instalare creează un disc virtual cu `qemu-img create -f qcow2 claux-test.qcow2 32G` și transmite-l ca al treilea argument scriptului VM. După instalare, înlocuiește calea ISO cu `-` pentru boot de pe disc. Pentru UEFI, păstrează același fișier NVRAM prin `CLAUX_OVMF_VARS`.

Pentru testele launcherului pe Debian 13, instalează pachetele Qt/Python din `live/packages.list.chroot` și rulează `bash scripts/test-linux.sh`. Verifică imaginea finală cu `bash scripts/verify-iso.sh build/ClauxOS-0.3-preview-amd64.iso`. Verificarea UMU folosește MinGW și lansează un executabil Windows de test, compilat din `tests/windows-smoke.c` sub un cont fără privilegii root.

## Bibliotecă și Proton

Din Biblioteca locală poți adăuga jocuri Linux, Steam și Windows. Pentru Steam introdu AppID-ul. Pentru Linux și UMU selectează tipul și introdu calea executabilului. Fișierul de bibliotecă este `${XDG_CONFIG_HOME:-$HOME/.config}/clauxos/games.json`. Intrările au formatul de mai jos.

```json
[
  {"title": "Joc Linux", "executable": "/home/player/Games/linux/game", "args": []},
  {"title": "Joc Steam", "runner": "steam", "appid": "10"},
  {"title": "Joc Windows", "runner": "umu", "executable": "/home/player/Games/gog/Game.exe", "store": "gog"}
]
```

- Pentru Steam, instalează clientul, autentifică-te, instalează jocul și alege versiunea Proton în Steam pentru titlul Windows. ClauxOS trimite AppID-ul clientului.
- Pentru Epic, GOG și Amazon folosește Heroic. Lutris este o opțiune pentru alte biblioteci și instalatoare compatibile. Pe amd64 poți instala clienții prin Flatpak sau din sursele proiectelor lor. Launcherul caută întâi binarul din PATH, apoi aplicația Flatpak, apoi deschide pagina oficială.
- Pentru un executabil Windows local pe amd64, instalează separat [pachetele UMU pentru Debian 13](https://github.com/Open-Wine-Components/umu-launcher/releases). Pachetele UMU pentru Debian 13 cer biblioteci Debian i386 pe gazda amd64. Opțiunea `proton` din intrare permite un nume sau o cale acceptată de UMU. UMU poate descărca runtime-ul și Proton la prima rulare. Prefixurile sunt sub `${XDG_DATA_HOME:-$HOME/.local/share}/clauxos/prefixes`, cu un director distinct pentru fiecare combinație profil–joc.
- Suportul pentru un joc Windows depinde de tehnologiile grafice, de anti-cheat, de DRM, de client și de configurație. Varianta i386 vizează jocuri Linux i386 și emulare unde există pachete compatibile. UMU-Proton este disponibil în fluxul amd64.

## Grafică per joc

Din Biblioteca locală deschide profilul unui joc. Alege **Gamescope FSR 1** pentru un joc Linux sau un executabil Windows lansat direct prin UMU. Pe Debian 13, Gamescope este opțional din trixie-backports, cu aria contrib activată. Pe Debian 12 este disponibil în arhiva Bookworm. Instalează și vulkan-tools. Launcherul verifică sesiunea X11/Wayland, GPU-ul Vulkan raportat și opțiunile versiunii Gamescope înainte de a porni compositorul. Folosește o rezoluție de intrare de aproximativ două treimi din dimensiunile ecranului. Dacă verificarea preliminară eșuează, jocul pornește direct. Dacă Gamescope se închide cu eroare, poți relansa cu setarea grafică implicită. Pentru Steam, setează Gamescope în opțiunile fiecărui joc. [Valve Gamescope](https://github.com/ValveSoftware/gamescope) · [Pachete Debian Gamescope](https://packages.debian.org/search?keywords=gamescope)

Alegerea **FSR din joc** sau **XeSS din joc** se păstrează în profil. Activează apoi tehnologia din setările titlului, dacă jocul, placa video și driverul o expun. FSR 1 din Gamescope este scalare spațială. Suportul pentru generare de cadre se verifică separat, pe joc și GPU. [AMD FSR](https://gpuopen.com/fidelityfx-superresolution/) · [Intel XeSS](https://game.intel.com/us/xess-enabled-games/)

**Apex ANR FG** este beta și pornește dezactivat. Pentru un joc compatibil în UMU, urmează instalarea Apex separat și selectează în profil varianta dxgi sau winmm indicată de Apex. Launcherul cere un GPU din familiile acceptate, identificat prin PCI, și verifică existența fișierelor instalate local înainte de a seta override-ul numai pentru acel proces. Pe sisteme cu mai multe GPU-uri verifică placa folosită de joc. Pentru Steam folosește opțiunile de lansare indicate de Apex. ANR SR și RR apar ca indisponibile. [Apex Compute ANR](https://github.com/apex-compute/ANR)

## Niveluri, FPS și resurse

- Pe PC, nivelul este estimat din topologia CPU. Claux X acoperă configurațiile 2c/4t și 4c/8t, cu valori 30, 40, 45, 50 și 60 FPS. X Pro este nivelul pentru 5 nuclee sau 4 nuclee cu peste 8 fire, cu maxim 60 FPS. Celelalte topologii sub 6 nuclee folosesc nivelul X. X Pro X începe la 6 nuclee și adaugă 90, 120, 144 FPS și pornirea fără plafon adăugat de ClauxOS. Nivelul estimat nu identifică un model vândut. Un preset OEM explicit poate fi ales prin fișierul de sistem /etc/clauxos/model pentru hardware CLAUX calificat.
- Valoarea configurată se aplică prin Gamescope -r unde wrapperul funcționează, sau MangoHud unde poate fi injectat. În Gamescope mai vechi, -r configurează refresh-ul de joc, iar efectul se măsoară cu VSync. Pentru jocuri, clienți și API-uri care controlează singure ritmul, măsoară FPS și timpii de cadru în joc. 60+ este o setare disponibilă pe nivelul superior, nu o performanță garantată.
- Cu systemd user, D-Bus și cgroup v2, profilul rulează jocul în scope. Eco setează CPUWeight și IOWeight la 50/50, Performance la 200/150, Maximum FPS la 400/200. Balanced folosește valorile sistemului. Auto alege Eco pe baterie sau la o temperatură citită de cel puțin 85 °C și Balanced în rest. Preferința manuală per joc are prioritate asupra profilului. Fără prerechizitele scope-ului, jocul pornește direct.
- Jocul poate cere opțional MemoryHigh între 256 și 1.048.576 MiB din profilul avansat. MemoryHigh solicită recuperare și poate încetini procesul înaintea presiunii severe. Launcherul citește PSI, memoria disponibilă și prezența zram. Pachetul Debian furnizează zram. Diagnosticarea și preferința DRI_PRIME sunt implementate. Reglarea dinamică a frecvențelor, a zram sau redistribuirea automată a memoriei pe baza PSI rămân de calificat.
- În Maximum FPS, preview-ul ascunde fereastra cât rulează procesul urmărit și păstrează serviciile desktop. Plafonul aprobat de 30 FPS cât launcherul este vizibil și măsurarea suspendării randării când este ascuns rămân criterii de acceptare.

## PlayStation

Secțiunea include RetroArch pentru PS1 și opțiunile PCSX-R, DuckStation, PCSX2, RPCS3, PPSSPP și Vita3K unde emulatorul este instalat. Fiecare emulator are cerințe proprii de platformă, GPU, jocuri și firmware.

- PlayStation Plus Cloud Streaming folosește clientul PC oficial pentru Windows și abonamentul Premium în regiunile acceptate. Scurtătura duce la documentația Sony. Streamingul pe ClauxOS rămâne nevalidat. [Suport PlayStation Plus](https://www.playstation.com/en-us/support/subscriptions/)
- Remote Play redă de pe propria consolă PS4 sau PS5. Clientul oficial de desktop este pentru Windows și macOS. Scurtătura duce la ghidul Sony. [Suport Remote Play](https://www.playstation.com/en-us/support/games/playstation-remote-play-on-pc-and-mac/)

Pentru livrarea curentă se construiește imaginea x64 Debian 13. Configurația i386 rămâne în repository ca istoric de dezvoltare. Vezi [matricea emulatoarelor și a jocurilor aprobate](VALIDARE.md#emulatoare-pentru-imaginea-x64).

Pentru buildul cu jocuri, setează `CLAUX_GAME_DOWNLOADS` la un director cu fișierele upstream de mai jos. Buildul folosește GCC, make și antetele libc pe gazda Debian. `scripts/stage-games.sh` verifică SHA-256 înainte de compilare și include arhivele sursă, licențele și sumele binare în sistemul Live.

- `thwaite.nes` și `thwaite-source.tar.gz`. [ROM v0.04](https://github.com/pinobatch/thwaite-nes/releases/download/v0.04/thwaite.nes) · [Sursa exactă](https://codeload.github.com/pinobatch/thwaite-nes/tar.gz/ccd27ccbe3e201755b86c1b5f932b2e11ba74110)
- `2048-source.tar.gz`. [Sursa Libretro 2048](https://codeload.github.com/libretro/libretro-2048/tar.gz/39333f7b13dc4daea7c151d9c38d22b961246343)
- `fceumm-source.tar.gz`. [Sursa FCEUmm](https://codeload.github.com/libretro/libretro-fceumm/tar.gz/fb919fb6fa881aaa6279b765d480220579e5c606)

- `tobu-upstream.zip`, `tobu-source.tar.gz` și `CC-BY-4.0.txt`. [ROM oficial Tangram Games](https://tangramgames.itch.io/tobutobugirl) · [Sursa Tobu Tobu Girl](https://codeload.github.com/SimonLarsen/tobutobugirl/tar.gz/048a22c2d7ebbe25811322e8692803fa86bb643a) · [Licența CC BY 4.0](https://creativecommons.org/licenses/by/4.0/legalcode.txt)

## Launcher și limbă Live

Launcherul pornește pe ecran complet și afișează biblioteca și jocurile recente. Imaginea selectată urmează focusul, iar opțiunea de reducere a mișcării dezactivează tranzițiile. Comanda Desktop deschide accesul la Xfce. În meniul de pornire Live alege English sau Romana. La prima pornire launcherul ia limba din sesiune, iar apoi folosește preferința profilului. Probele Calamares sunt raportate separat în matrice.

## Profiluri, diagnostic și BIOS

Biblioteca cere un profil la prima lansare și permite schimbarea modului și limitei FPS după aceea. Preferințele sunt în `${XDG_CONFIG_HOME:-$HOME/.config}/clauxos/launcher.json`. Launcherul scrie limba și profilul ales. Pentru configurarea avansată, închide launcherul înainte de editare. Cheia `settings` conține setări după numele profilului. Configurația de mai jos folosește profilul implicit.

```json
{
  "settings": {
    "Player": {
      "games": {"Joc Windows": {"mode": "Maximum FPS", "fps": 45}},
      "controllers": {
        "GUID-SDL": {"player": 1, "buttons": {"0": "select", "1": "back", "11": "previous", "12": "next"}}
      }
    }
  }
}
```

- Auto ia în calcul bateria și temperatura disponibilă. Setarea manuală per joc are prioritate asupra profilului. Maximum FPS ascunde launcherul cât rulează procesul urmărit și încearcă să crească ponderea CPU și I/O într-un scope systemd. Limita jocului este aplicabilă când MangoHud se poate încărca în proces. Limita aprobată de 30 FPS pentru launcherul vizibil în Maximum FPS rămâne un criteriu de acceptare. Clienții care rulează separat pot necesita propriile setări per joc.
- Diagnosticul citește PSI, memoria disponibilă, zram, cgroup v2, temperatura, puterea raportată de baterie și driverele GPU când sursele există. Valorile absente sunt afișate ca indisponibile. Zram este furnizat prin pachetul Debian.
- SDL primește input de la dispozitivele expuse de Linux. Configurația GUID controlează navigarea din launcher. Cartografierea în joc depinde de joc, Steam Input sau emulator.
- BIOS Manager este disponibil din launcher și prin linia de comandă cu `python3 -m clauxos.bios FIȘIER --manifest manifest.json`. Manifestul local de încredere mapează SHA-256 la nume. Pentru import adaugă `--destination DIRECTOR --confirm SHA256`. Managerul verifică din nou conținutul și publică fișierul fără suprascriere. Acceptă o cale locală, USB sau volum montat. Folosește BIOS-uri pe care ai dreptul să le utilizezi. Imaginea nu include BIOS sau ROM.
- Din meniul Social, Discord se deschide în clientul instalat sau în pagina oficială, iar Facebook și X se deschid în browser. Comutarea între joc și aceste aplicații se face prin Xfce.

Detaliile de verificare și condițiile de promovare sunt în `VALIDARE.md`. Sursele și documentația sunt publicate pe GitHub ca preview. Imaginile 0.3 sunt preview. Calificarea pentru producție depinde de probele rămase în matrice.
