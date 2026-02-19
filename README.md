# LogoFaktura

<img src="docs/logo.png" alt="LogoFaktura" width="128"/>

Aplikacja macOS do generowania i wysylania rachunkow do [ifirma.pl](https://www.ifirma.pl) na podstawie danych wizyt pacjentow importowanych z plikow CSV lub XLSX.

![Zrzut ekranu](docs/screenshot.png)

## Funkcje

- Import danych wizyt pacjentow z arkuszy CSV lub XLSX
- Dopasowywanie pacjentow do kontrahentow w ifirma.pl
- Podglad i wybor rachunkow do wyslania
- Wysylanie rachunkow bezposrednio do ifirma.pl przez API

## Wymagania

- macOS 13+
- Konto w [ifirma.pl](https://www.ifirma.pl) z kluczami API

## Konfiguracja

1. Sklonuj repozytorium i otworz `LogoFaktura.xcodeproj` w Xcode
2. Zbuduj i uruchom aplikacje
3. Otworz **Ustawienia** i wprowadz nazwe uzytkownika ifirma.pl oraz klucze API (rachunek, faktura, abonent)

Klucze API sa przechowywane lokalnie w UserDefaults i nie opuszczaja Twojego urzadzenia.

## Licencja

Apache License 2.0 - patrz [LICENSE](LICENSE)
