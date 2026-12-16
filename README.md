# Respawn

Respawn je mobilna prodavnica gaming opreme za predmet Mobilne informacione tehnologije. Autor je David Zejbeki, IT27/2024.

[GitHub repozitorijum](https://github.com/Z3ba/respawn)

## Šta radi KT2

- Gost može da pregleda osam probnih proizvoda, pretražuje katalog, filtrira po kategoriji, brendu, ceni i dostupnosti i sortira rezultate.
- Kupac može da uredi prikazno ime, sačuva omiljeno, izabere količinu, uredi korpu i potvrdi porudžbinu pouzećem ili simuliranom kartičnom uplatom. Odbijanje kartice čuva korpu i adresu. Potvrđena porudžbina pojavljuje se u istoriji kupca.
- Administrator može da izmeni cenu i zalihu proizvoda, preimenuje kategoriju, filtrira korisnike i promeni status porudžbine.
- Registracija kreira lokalni nalog sa nadimkom i adresom na domenu `example.test`. Katalog, sesija, porudžbine, omiljeno i korpa vraćaju se na početno stanje prilikom ponovnog pokretanja. Izabrana tema se pamti.

Izaberi dugme **Prijava** na početnoj ili u profilu. Odaberi **Kupac** ili **Administrator**, pa potvrdi dugmetom **Prijavi se**. Za dostavu možeš da koristiš **Popuni primerom adrese**. Porudžbine se čuvaju lokalno, a kartično plaćanje se simulira. Povezivanje sa Firebase Authentication-om, Cloud Firestore-om, Express CRUD rutama i Stripe PaymentSheet-om pripada završnoj fazi.

## Pokretanje na Windows-u

Razvojno okruženje je provereno uz Flutter 3.47.9, Dart 3.13.7, Temurin JDK 21 i Android SDK. Lokalne instalacije su u `.tools/flutter`, `.tools/jdk21` i `.tools/android`. Postojeće skripte koriste taj raspored i prihvataju eksplicitnu putanju kada se alati nalaze na drugom mestu.

```powershell
.\scripts\use-android.ps1 -UseWindowsTrustStore
.\scripts\flutter.ps1 pub get
.\scripts\flutter.ps1 analyze --no-pub
.\scripts\flutter.ps1 test --no-pub
.\scripts\flutter.ps1 devices
.\scripts\flutter.ps1 run -d <ANDROID_DEVICE_ID>
.\scripts\flutter.ps1 build apk --debug --no-pub
```

Za novu instalaciju Android SDK-a, uz lokalni JDK, koristi `scripts/setup-android.ps1` sa parametrima `-JavaHome`, `-AcceptSdkLicense` i opciono `-IncludeEmulator`. Debug APK se generiše u `mobile/build/app/outputs/flutter-apk/app-debug.apk`. Web pregled može da se pokrene komandom `flutter run -d chrome` iz `mobile/`.

Posle podešavanja okruženja na ovom računaru, postojeći emulator se pokreće komandom `& "$env:ANDROID_HOME\emulator\emulator.exe" -avd Respawn_KT2_API35`.

## Struktura

- `mobile/lib/models` i `mobile/lib/repositories` obuhvataju modele, interfejse i demonstracione podatke. Repo adapteri se prosleđuju u `RespawnApp`.
- `mobile/lib/providers` objedinjuje stanja kataloga i naloga, korpe, omiljenog i porudžbina. `mobile/lib/screens` i `mobile/lib/widgets` sadrže ekrane i deljene Flutter komponente.
- `backend/` sadrži početni Express servis sa `GET /health`. Node.js 22 ili noviji omogućava `npm ci`, `npm test` i `npm start` iz tog direktorijuma.

## Dokumentacija i provere

- [Objedinjeni dokument KT1 i KT2](docs/KT2-IT27-2024.md) i [PDF za predaju](output/kt1-kt2/KT2-IT27-2024.pdf).
- [Evidencija KT2 provera](docs/validation-kt2.md) i [Flutter prikazi](docs/images/kt2/).
- [KT1 dokument](docs/KT1-IT27-2024.md) i [lokalni KT1 prototip](docs/design/index.html).

Slike osam izmišljenih proizvoda generisane su ugrađenim ImageGen alatom iz jednog studijskog prikaza sa četiri kolone i dva reda. Lokalne pločice su u `mobile/assets/products/`. Prikazi ekrana za PDF renderovani su iz stvarne Flutter aplikacije.
