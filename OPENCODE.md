# ClauxOS X — PRD și predare pentru OpenCode

## Scop și bază de lucru

ClauxOS 0.3 Developer Preview este un sistem Live USB pentru gaming, cu interfață de consolă, profiluri locale și instalator grafic. Produsul vizează PC-uri x64 și x86 compatibile. Modurile de consolă și desktop pun accent pe accesibilitate cu controllerul și, respectiv, tastatură și mouse. Hardware-ul comercial CLAUX poate primi preseturi OEM separate. Ramura principală publică sursele, launcherul, configurația Live, scripturile, testele și documentația de preview. Commitul 5446a2c reprezintă baza de implementare. Stadiul de mai jos reflectă dovezile disponibile la 10 decembrie 2026.

Lucrează numai în repo-ul ClauxOS, aflat local în subfolderul ClauxOS din proiectul-gazdă. Lasă fișierele Meridian și celelalte proiecte intacte. Verifică mai întâi starea Git și a proceselor de build existente. Păstrează schimbările realizate în paralel. Pentru fiecare problemă reprodusă, aplică o corecție țintită, păstrează compatibilitatea cu datele existente și rulează din nou testul afectat. Confirmă întregul flux înainte de livrare.

## Cerințe de produs și criterii de acceptare

| Domeniu | Cerințe și criterii |
| --- | --- |
| Sistem Live | Debian 13 amd64, Xfce, launcher Qt6/QML fullscreen, română și engleză. În QEMU verifică BIOS și UEFI, USB emulat, sesiunea grafică, limba, launcherul și instalarea Calamares pe disc virtual gol. Scoate mediul Live și confirmă pornirea de pe disc. Separat, Debian 12 i386 cu nucleu i686 PAE și BIOS. |
| Hardware | Pe PC-uri reprezentative și pe fiecare model comercial identificat verifică pornirea de pe stick, video, audio, rețea, Bluetooth și consum. Califică Intel, AMD și NVIDIA pe configurații concrete. Înregistrează modelul, driverul și rezultatul. |
| Interfață și profiluri | În pornirea implicită afișează launcherul fullscreen cu jocurile recente, relansarea ultimului titlu și rute rapide către bibliotecă, magazine, social și setări. Pentru o bibliotecă goală oferă adăugare și acces la magazine. Folosește ilustrația furnizată local și păstrează o compoziție de rezervă fără jocuri fictive. Oferă acces clar la Xfce și întoarcere din bara de activități sau Alt+Tab. Cont local offline, schimbare și eliminare cont, setări per cont și per joc, păstrarea setărilor după repornire. Aplică paleta doar după ce referința vizuală poate fi identificată fără ambiguitate. |
| Gamepad | Navigare completă, remapare și asignare jucători. Probează USB, Bluetooth și receptor de 2,4 GHz, reconectare și doi jucători simultan. |
| Performanță | Claux X pentru 2c/4t și 4c/8t, limită reglabilă 30–60 FPS. X Pro pentru configurații peste 4c/8t și sub 6 nuclee, limită 60 FPS. X Pro X pentru 6+ nuclee, cu valori peste 60 FPS și opțiune nelimitată. Înregistrează comportamentul configurațiilor de margine. |
| AutoPilot și resurse | Eco, Balanced, Performance, Maximum FPS și Auto. Preferința manuală per joc are prioritate. În Maximum FPS, limitează launcherul la 30 FPS cât este vizibil și suspendă randarea cât este ascuns. Preview-ul ascunde fereastra în timpul procesului urmărit. Limitarea la 30 FPS cât fereastra este vizibilă și suspendarea efectivă a randării cer implementare sau măsurători suplimentare. Măsoară CPU/GPU/RAM, temperatură și baterie, folosind PSI, zram și cgroups unde sunt disponibile. Confirmă prioritatea jocului și funcționarea serviciilor esențiale. |
| Grafică per joc | Califică scalarea Gamescope FSR 1 pe un GPU Vulkan acceptat, FSR/XeSS din titluri compatibile și funcționarea fără compositor. ANR FG beta cere instalare oficială manuală și GPU acceptat. Verifică separat ANR SR/RR când sunt disponibile de la Apex. |
| Jocuri și magazine | Verifică un joc nativ, UMU-Proton, Steam și câte un titlu deținut în Epic și GOG prin clienții potriviți. Confirmă argumentele, prefixurile separate per profil/joc și salvările după repornire. Califică separat emulatoarele și fiecare core/titlu i386. |
| BIOS Manager | Identificare SHA-256, confirmare, refuz la modificare sau suprascriere, import local/USB și din volume de rețea. Califică separat accesul prin serviciile cloud aprobate și verifică folosirea fișierului în emulator. Distribuie numai conținut permis. |
| Servicii | Cloud gaming, Remote Play, sincronizarea salvărilor și achievements prin servicii aprobate. Probează autentificarea, salvările și revenirea la joc. În Maximum FPS validează un apel Discord și mesageria. Facebook și X folosesc destinații oficiale. Telemetria externă necesită opțiune explicită. |
| Actualizare și recuperare | După instalare, verifică APT și repornirea. Într-un mediu de test verifică o restaurare din backup și recuperarea din Live. Înregistrează rezultatul pentru fiecare arhitectură și mod de boot testat. |

## Dovezi din testare

| Probă | Rezultat observat |
| --- | --- |
| Debian, testele Python | 11/11 pe Debian și Windows în sursele curente. Sunt incluse cinci cazuri de rutare și compatibilitate grafică. Acoperă clasificarea hardware/limitele FPS, prioritatea preferințelor, persistența JSON, integritatea BIOS și evitarea suprascrierii, intrările native/Steam și separarea prefixurilor UMU. |
| Debian, testul Qt și lansarea nativă | Scriptul scripts/test-linux.sh a ieșit cu succes. Marcajul CLAUX_NATIVE_SMOKE_OK confirmă lansarea unui proces nativ real. |
| Verificare vizuală | Identitatea CLAUX și biblioteca cu imagini au fost verificate din aplicația rulată la 720p și 1080p, în română și engleză. Turul local are 22 de capturi. Au fost testate navigarea între jocuri, adăugarea și deschiderea profilului de joc. |
| Executabil Windows prin UMU | Chatul de implementare consemnează o rulare reușită în WSL, cu prefix distinct și marcaj de succes. Calificarea grafică și autentificarea în magazine rămân deschise. |
| QEMU și Calamares | Uneltele QEMU, OVMF și pachetul de configurare Calamares au fost identificate. Există o captură UEFI preliminară. Preview-ul de bază amd64 a ajuns la launcher în BIOS și UEFI de pe USB emulat. Calamares a finalizat instalarea de bază pe un disc virtual BIOS de 32 GiB. VM a pornit fără ISO până la ecranul LightDM. Debian 12 i386 a ajuns la launcher în BIOS pe KVM, cu long mode dezactivat. |
| Build Live amd64/i386 | Launcherul a trecut testul offscreen din chroot-ul amd64. În i386, instalarea explicită a modulului QtQuick 6.4 a rezolvat eroarea de încărcare, iar fereastra a raportat starea FullScreen. Bootul și instalarea se urmăresc în matricea de validare. |
| Git | Sursele și rezultatele verificate sunt publicate pe main ca preview. Un release de producție cere trecerea criteriilor din matricea de validare. |

## Eșecuri, avertismente și sugestii de depanare

| Observație | Cum se continuă |
| --- | --- |
| Testul intrărilor native și Steam a eșuat inițial pe Windows cu o cale Linux fixă. După folosirea unei căi absolute generate de gazdă, toate cele șase teste unitare au trecut și pe Windows. | Pentru acceptarea launcherului și a jocurilor, rulează în Debian. |
| Inițial lipseau PySide6 și Pillow din mediul folosit pentru unele probe. Au existat și erori de invocare a pachetelor Qt/Calamares ca programe. | Refolosește lista de pachete Debian și instrucțiunile din README. Verifică importul în același Python în care rulezi testele. |
| Prima rulare UMU a semnalat lipsa runtime-ului, apoi l-a descărcat și verificat. O încercare a picat în bubblewrap din cauza sesiunii D-Bus absente. | Rulează ca utilizator obișnuit, cu sesiune D-Bus validă. Notează codul de ieșire și marcajul. Repetă cu grafică în Linux și cu jocuri deținute. |
| Captura Qt a întâlnit erori QML cu obiectul backend nul și AttributeError la grabWindow pe QWindow. O tentativă X11 separată a întâlnit un socket deja ocupat. | Verifică reproducerea în pornirea și închiderea normală. Corectează durata de viață a backendului dacă avertismentele persistă. Folosește o captură compatibilă cu tipul ferestrei și serverul grafic existent. |
| O probă de checksum a căutat smoke.iso cu CR final în nume. O probă QEMU preliminară a expirat. O inspecție timpurie nu găsea încă launcherul în chroot. | Verifică fișierele shell și argumentele pentru LF. Pentru imaginea finală, validează SHA-256, conținutul squashfs, launcherul și intrările BIOS/UEFI. Tratează expirarea QEMU ca test fără rezultat până la o reluare cu log. |
| Verificările WSL s-au lovit de Wsl/Service/WSAETIMEDOUT. | Identifică buildurile încă active și citește logurile și artefactele înainte de reluare. Evită oprirea globală a WSL cât timp poate găzdui un build activ. Folosește un director distinct pe un sistem de fișiere Linux dacă trebuie reluat. |

## Direcția curentă de livrare

Livrează un singur ISO x64 Debian 13 cu Xfce, USB BIOS și UEFI și alegere English/Romana. Proiectul păstrează traseul istoric i386. Folosește [matricea curentă](VALIDARE.md#emulatoare-pentru-imaginea-x64) pentru pachetele emulatoarelor, verificarea jocurilor și cerințele Waydroid. Separă conținutul verificat din ISO de țintele experimentale.

## Snapshotul preview pentru build

Buildul preview pornește de la `731e5bc69928d0eebb2892748636986f08071edc`. Include identitatea vizuală CLAUX, navigarea axată pe jocuri, limba inițială preluată de la sesiune și două intrări de limbă în meniul Live. Starea separată a verificărilor pentru acest snapshot este în [VALIDARE.md](VALIDARE.md).

## Reluarea verificărilor

1. Consultă [README](README.md) și [matricea de validare](VALIDARE.md). Verifică starea checkoutului și dacă sesiunile existente au produs între timp un ISO cu SHA-256.
2. Rulează **bash scripts/test-linux.sh** în Debian de la rădăcina repo-ului. Pentru proba Windows folosește **bash scripts/test-windows.sh**, după pregătirea UMU, D-Bus și MinGW. Păstrează ieșirea brută local.
3. Urmează comenzile de build din README pentru amd64 și i386. Verifică fiecare imagine cu **sha256sum -c** și **scripts/verify-iso.sh**. Verifică și configurația aplicată în imaginea extrasă.
4. Folosește **scripts/boot-vm.sh** și, unde este util, **scripts/check-vm.py**. Înregistrează separat BIOS, UEFI, USB emulat, Calamares și pornirea fără ISO după instalare. Repetă i386 într-un profil fără long mode.
5. După validarea VM, califică stickul pe PC-uri x86/x64 reprezentative și pe modelele CLAUX disponibile. Completează apoi verificările pentru magazine, controllere, performanță, cloud, recuperare și telemetrie. Pentru fiecare probă notează platforma, comanda, commitul, rezultatul și dovada.
6. Livrează codul verificat, raportul cu probe trecute, eșuate și în așteptare, plus imaginea și suma ei după validare. Păstrează capturile, ISO-urile, discurile virtuale, pachetele descărcate și datele de cont în afara codului publicat.

## Istoric și surse

- „Recomandări Linux console” este referința de produs. Discuția a stabilit revizia completă înaintea construirii imaginii finale și includerea funcțiilor convenite. Exportul HTML și transcrierea sunt în Downloads în mediul original, dacă mai sunt disponibile.
- „Construire și testare ClauxOS” documentează implementarea locală, pregătirea WSL, verificările Qt/Linux/UMU și primele builduri. [Deschide chatul Codex](thread://01a261ad-953d-7f20-af76-2acb643edcf9?hostId=local).
- Chatul de predare a retestat launcherul, a confirmat diferența Windows/Debian și a verificat commitul publicat. Acest PRD păstrează concluziile și pașii de reluare. [Commitul de bază](https://github.com/skynexus91/claux-OS/commit/5446a2c53477882ae78980939d51892ee3095d80).
