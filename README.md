# LogoFaktura

A macOS app for generating and sending invoices (rachunki) to [ifirma.pl](https://www.ifirma.pl) based on patient visit data imported from CSV or XLSX files.

## Features

- Import patient visit data from CSV or XLSX spreadsheets
- Match patients against ifirma.pl kontrahenci (clients)
- Preview and select which invoices to send
- Send rachunki directly to ifirma.pl via their API

## Requirements

- macOS 13+
- An [ifirma.pl](https://www.ifirma.pl) account with API keys

## Setup

1. Clone the repo and open `LogoFaktura.xcodeproj` in Xcode
2. Build and run
3. Open **Settings** and enter your ifirma.pl username and API keys (rachunek, faktura, abonent)

API keys are stored locally in UserDefaults and never leave your machine.

## License

Apache License 2.0 - see [LICENSE](LICENSE)
