import Foundation

struct Rachunek: Encodable {
    let numer: String? = nil
    let dataWystawienia: String
    let dataSprzedazy: String
    let formatDatySprzedazy = "DZN"
    let sposobZaplaty = "ELE"
    let wpisDoKpir = "POZ"
    let zaplacono: Double
    var kontrahent: Kontrahent
    let pozycje: [Pozycja]

    struct Kontrahent: Encodable {
        let nazwa: String
        let osobaFizyczna = true
        var ulica: String
        var kodPocztowy: String
        var miejscowosc: String

        enum CodingKeys: String, CodingKey {
            case nazwa = "Nazwa"
            case osobaFizyczna = "OsobaFizyczna"
            case ulica = "Ulica"
            case kodPocztowy = "KodPocztowy"
            case miejscowosc = "Miejscowosc"
        }
    }

    struct Pozycja: Encodable {
        let nazwaPelna: String
        let ilosc = 1
        let jednostka = "szt"
        let cenaJednostkowa: Double

        enum CodingKeys: String, CodingKey {
            case nazwaPelna = "NazwaPelna"
            case ilosc = "Ilosc"
            case jednostka = "Jednostka"
            case cenaJednostkowa = "CenaJednostkowa"
        }
    }

    enum CodingKeys: String, CodingKey {
        case numer = "Numer"
        case dataWystawienia = "DataWystawienia"
        case dataSprzedazy = "DataSprzedazy"
        case formatDatySprzedazy = "FormatDatySprzedazy"
        case sposobZaplaty = "SposobZaplaty"
        case wpisDoKpir = "WpisDoKpir"
        case zaplacono = "Zaplacono"
        case kontrahent = "Kontrahent"
        case pozycje = "Pozycje"
    }
}
