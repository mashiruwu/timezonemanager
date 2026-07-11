import Foundation

struct TimeZoneLocation: Equatable {
    let city: String
    let country: String
    let countryCode: String?
}

class CountryService {
    static let shared = CountryService()

    private let countryToCode: [String: String] = [
        "Japan": "JP",
        "Brazil": "BR",
        "Cameroon": "CM",
        "Camarões": "CM",
        "United States": "US",
        "United Kingdom": "GB",
        "Germany": "DE",
        "France": "FR",
        "Italy": "IT",
        "Canada": "CA",
        "Australia": "AU",
        "India": "IN",
        "China": "CN",
        "Russia": "RU",
        "South Korea": "KR",
        "Spain": "ES",
        "Mexico": "MX",
        "Indonesia": "ID",
        "Netherlands": "NL",
        "Saudi Arabia": "SA",
        "Turkey": "TR",
        "Switzerland": "CH",
        "Argentina": "AR",
        "Sweden": "SE",
        "Poland": "PL",
        "Belgium": "BE",
        "Thailand": "TH",
        "Iran": "IR",
        "Austria": "AT",
        "Norway": "NO",
        "United Arab Emirates": "AE",
        "Nigeria": "NG",
        "Israel": "IL",
        "South Africa": "ZA",
        "Ireland": "IE",
        "Denmark": "DK",
        "Malaysia": "MY",
        "Singapore": "SG",
        "Philippines": "PH",
        "Colombia": "CO",
        "Finland": "FI",
        "Chile": "CL",
        "Pakistan": "PK",
        "Egypt": "EG",
        "Vietnam": "VN",
        "Portugal": "PT",
        "New Zealand": "NZ",
        "Peru": "PE",
        "Greece": "GR",
        "Iraq": "IQ",
        "Qatar": "QA",
        "Algeria": "DZ",
        "Romania": "RO",
        "Kazakhstan": "KZ",
        "Hungary": "HU",
        "Kuwait": "KW",
        "Morocco": "MA",
        "Ukraine": "UA",
        "Ecuador": "EC",
        "Kenya": "KE"
    ]

    private let timeZoneOverrides: [String: TimeZoneLocation] = [
        "Africa/Douala": TimeZoneLocation(city: "Douala", country: "Cameroon", countryCode: "CM"),
        "America/Argentina/Buenos_Aires": TimeZoneLocation(city: "Buenos Aires", country: "Argentina", countryCode: "AR"),
        "America/Bogota": TimeZoneLocation(city: "Bogotá", country: "Colombia", countryCode: "CO"),
        "America/Chicago": TimeZoneLocation(city: "Chicago", country: "United States", countryCode: "US"),
        "America/Denver": TimeZoneLocation(city: "Denver", country: "United States", countryCode: "US"),
        "America/Los_Angeles": TimeZoneLocation(city: "Los Angeles", country: "United States", countryCode: "US"),
        "America/Mexico_City": TimeZoneLocation(city: "Mexico City", country: "Mexico", countryCode: "MX"),
        "America/New_York": TimeZoneLocation(city: "New York", country: "United States", countryCode: "US"),
        "America/Phoenix": TimeZoneLocation(city: "Phoenix", country: "United States", countryCode: "US"),
        "America/Sao_Paulo": TimeZoneLocation(city: "São Paulo", country: "Brazil", countryCode: "BR"),
        "Asia/Dubai": TimeZoneLocation(city: "Dubai", country: "United Arab Emirates", countryCode: "AE"),
        "Asia/Hong_Kong": TimeZoneLocation(city: "Hong Kong", country: "China", countryCode: "CN"),
        "Asia/Jakarta": TimeZoneLocation(city: "Jakarta", country: "Indonesia", countryCode: "ID"),
        "Asia/Kolkata": TimeZoneLocation(city: "Kolkata", country: "India", countryCode: "IN"),
        "Asia/Seoul": TimeZoneLocation(city: "Seoul", country: "South Korea", countryCode: "KR"),
        "Asia/Shanghai": TimeZoneLocation(city: "Shanghai", country: "China", countryCode: "CN"),
        "Asia/Singapore": TimeZoneLocation(city: "Singapore", country: "Singapore", countryCode: "SG"),
        "Asia/Tokyo": TimeZoneLocation(city: "Tokyo", country: "Japan", countryCode: "JP"),
        "Australia/Melbourne": TimeZoneLocation(city: "Melbourne", country: "Australia", countryCode: "AU"),
        "Australia/Sydney": TimeZoneLocation(city: "Sydney", country: "Australia", countryCode: "AU"),
        "Europe/Amsterdam": TimeZoneLocation(city: "Amsterdam", country: "Netherlands", countryCode: "NL"),
        "Europe/Berlin": TimeZoneLocation(city: "Berlin", country: "Germany", countryCode: "DE"),
        "Europe/London": TimeZoneLocation(city: "London", country: "United Kingdom", countryCode: "GB"),
        "Europe/Madrid": TimeZoneLocation(city: "Madrid", country: "Spain", countryCode: "ES"),
        "Europe/Paris": TimeZoneLocation(city: "Paris", country: "France", countryCode: "FR"),
        "Europe/Rome": TimeZoneLocation(city: "Rome", country: "Italy", countryCode: "IT"),
        "UTC": TimeZoneLocation(city: "UTC", country: "Coordinated Universal Time", countryCode: nil)
    ]

    func location(for timeZoneIdentifier: String) -> TimeZoneLocation {
        if let override = timeZoneOverrides[timeZoneIdentifier] {
            return override
        }

        let parts = timeZoneIdentifier.split(separator: "/").map { String($0).replacingOccurrences(of: "_", with: " ") }
        let city = parts.last ?? timeZoneIdentifier
        let country = countryForFallback(parts: parts)
        return TimeZoneLocation(city: city, country: country, countryCode: countryToCode[country])
    }

    func getFlag(country: String) -> String {
        flag(forCountryCode: countryToCode[country])
    }

    func flag(for timeZoneIdentifier: String) -> String {
        flag(forCountryCode: location(for: timeZoneIdentifier).countryCode)
    }

    func flag(forCountryCode code: String?) -> String {
        guard let code, code.count == 2 else { return "🏳️" }

        let base: UInt32 = 127397
        var flag = ""
        for value in code.uppercased().unicodeScalars {
            guard let scalar = UnicodeScalar(base + value.value) else { return "🏳️" }
            flag.unicodeScalars.append(scalar)
        }
        return flag
    }

    private func countryForFallback(parts: [String]) -> String {
        guard let first = parts.first else { return "Unknown" }
        switch first {
        case "Africa": return "Unknown African Country"
        case "America": return "Unknown American Country"
        case "Antarctica": return "Antarctica"
        case "Arctic": return "Arctic"
        case "Asia": return "Unknown Asian Country"
        case "Atlantic": return "Atlantic"
        case "Australia": return "Australia"
        case "Europe": return "Unknown European Country"
        case "Indian": return "Indian Ocean"
        case "Pacific": return "Pacific"
        default: return first
        }
    }
}
