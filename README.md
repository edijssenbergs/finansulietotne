# Abonementu sekotājs (Abono)

Mobilā lietotne regulāro abonementu uzskaitei. Lietotājs pievieno abonementus, redz ikmēneša izdevumus pa kategorijām un saņem atgādinājumus pirms nākamās norakstīšanas.

Servera (Laravel API) repozitorijs: https://github.com/edijssenbergs/abono-api

## Funkcijas

- Reģistrācija, pieteikšanās, paroles atjaunošana ar kodu e-pastā
- Abonementu saraksts, pievienošana, rediģēšana, dzēšana
- Atgādinājuma laika izvēle (1, 3, 7 vai 14 dienas pirms norakstīšanas)
- Atzīme "reti izmantots" un brīdinājumi par tuvojošiem maksājumiem
- Izdevumu grafiks pa kategorijām
- Datu lejupielāde un konta dzēšana (VDAR)
- Automātiska izrakstīšanās pēc 15 minūšu neaktivitātes

## Palaišana

1. Palaid serveri atbilstoši instrukcijai API repozitorijā (`php artisan serve`), un pārliecinies, ka darbojas MySQL.
2. Šajā mapē izpildi:

```
flutter pub get
flutter run -d chrome
```

Servera adrese ir norādīta failā `lib/services/api_client.dart` (`baseUrl`). Android emulatoram jālieto `http://10.0.2.2:8000/api`.

## Testi

```
flutter test
```

## Struktūra

- `lib/screens` ekrāni
- `lib/widgets` atkārtoti izmantojamie elementi
- `lib/models` datu modeļi
- `lib/services` sarunas ar serveri un neaktivitātes kontrole
- `lib/themes` krāsas un stils