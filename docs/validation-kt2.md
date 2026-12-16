# Evidencija provera · Kontrolna tačka 2

David Zejbeki, IT27/2024 · 16.12.2026.

| Provera | Rezultat |
| --- | --- |
| `flutter pub get --offline` | Zavisnosti razrešene iz lokalnog keša. |
| `flutter analyze --no-pub` | Nema prijavljenih problema. |
| `flutter test --no-pub` | Prolazi svih 8 testova, uključujući prijavu sa Početne. |
| `flutter build apk --debug --no-pub` | Debug APK je izgrađen i instaliran na Android emulator. Provereno je da dugme **Prijava** na početnoj otvara ekran sa opcijama **Kupac** i **Administrator**. |
| Flutter prikazi | Sačuvano je 18 snimaka, uključujući svetlu temu na 320 dp i tekst uvećan 1,7 puta. |
| Objedinjeni PDF KT1 i KT2 | Vizuelno pregledano svih 16 strana. GitHub link je klikabilan i nalazi se na poslednjoj strani. |

Widget testovi prolaze kroz prijavu sa Početne, pretragu i kombinovanje filtera, registraciju i izmenu profila, nastavak radnje posle prijave, omiljeno, količinu i zbir u korpi, validaciju dostave, simulirano odbijanje i uspeh kartice, istoriju porudžbina, administraciju i pamćenje teme. Jedinični testovi proveravaju granice zaliha, izolaciju naloga i kreiranje porudžbine pouzećem.

## Ponovna izrada dokumenta

Pokreni `python docs/tools/build_kt2_document.py` iz glavnog direktorijuma uz pakete iz `docs/tools/requirements.txt`. Skripta čita sačuvane snimke Flutter ekrana iz `docs/images/kt2/` i generiše PDF u `output/kt1-kt2/`.
