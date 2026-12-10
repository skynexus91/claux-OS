# ClauxOS 0.3 Preview

ClauxOS pornește într-o sesiune Xfce cu launcher Qt6/QML. Launcherul are interfață în română și engleză, profiluri offline, bibliotecă configurabilă, diagnostic și acces la clienți și pagini oficiale. Aceasta este o etapă de validare locală.

## Stadiu verificat

ClauxOS 0.3 este în stadiu de preview. Șase teste unitare și testele Qt, lansare Linux și lansare Windows prin UMU-Proton au trecut în Debian 13 pe WSL 2. A trecut și încărcarea launcherului din sistemul de fișiere amd64 pregătit pentru imagine. Bootul Live, instalarea pe disc virtual și repornirea rămân criterii de validare. Matricea din [VALIDARE.md](VALIDARE.md) consemnează rezultatele pe fiecare flux.

## Construire și verificare

Gazdă de build Debian 13 amd64, acces root și director de build pe un sistem de fișiere Linux. În WSL 2, folosește un director sub `/var/tmp` pentru build. Sursa și destinația ISO pot fi pe NTFS. Scriptul folosește arhivele semnate Debian ale ediției alese. Pachetele din acele arhive se actualizează în timp, deci conținutul imaginilor poate varia între builduri.

```sh
sudo apt install live-build debootstrap xorriso squashfs-tools grub-pc-bin \
  grub-efi-amd64-bin isolinux syslinux-common qemu-system-x86 ovmf
sudo bash scripts/build-iso.sh /var/tmp/claux-amd64 "$PWD/build" amd64
sudo bash scripts/build-iso.sh /var/tmp/claux-i386 "$PWD/build" i386
(cd build && sha256sum -c *.iso.sha256)
bash scripts/boot-vm.sh build/ClauxOS-0.3-preview-amd64.iso bios
bash scripts/boot-vm.sh build/ClauxOS-0.3-preview-amd64.iso uefi
bash scripts/boot-vm.sh build/ClauxOS-0.3-preview-i386.iso i386
```

Imaginea amd64 folosește Debian 13 și include boot Live pentru BIOS și UEFI. Imaginea i386 folosește Debian 12, rulează în mod BIOS și vizează procesoare i686 cu PAE. Pentru un test pe i3-6100U, folosește imaginea amd64. Compară SHA-256 înainte să scrii ISO-ul ca imagine pe un stick USB, verifică unitatea selectată și pornește mai întâi sesiunea Live. Instalarea și repornirea trebuie verificate pe un disc virtual nou înainte de instalarea pe hardware real.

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

## PlayStation

Secțiunea include RetroArch pentru PS1 și opțiunile PCSX-R, DuckStation, PCSX2, RPCS3, PPSSPP și Vita3K unde emulatorul este instalat. Fiecare emulator are cerințe proprii de platformă, GPU, jocuri și firmware.

- PlayStation Plus Cloud Streaming folosește clientul PC oficial pentru Windows și abonamentul Premium în regiunile acceptate. Scurtătura duce la documentația Sony. Streamingul pe ClauxOS rămâne nevalidat. [Suport PlayStation Plus](https://www.playstation.com/en-us/support/subscriptions/)
- Remote Play redă de pe propria consolă PS4 sau PS5. Clientul oficial de desktop este pentru Windows și macOS. Scurtătura duce la ghidul Sony. [Suport Remote Play](https://www.playstation.com/en-us/support/games/playstation-remote-play-on-pc-and-mac/)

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

Detaliile de verificare și condițiile de promovare sunt în `VALIDARE.md`. Sursele și documentația sunt publicate pe GitHub ca preview. Release-ul de producție și imaginile distribuibile rămân condiționate de validare.
