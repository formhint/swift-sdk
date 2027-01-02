// What the API answers with. Fields this version doesn't know are left out.

/// A street from searchStreets().
public struct StreetSuggestion: Codable, Hashable {
    /// For houseNumbers(). It changes when the index is rebuilt (weekly), so don't store it.
    public let id: Int
    public let street: String
    /// The city, town or district the street belongs to.
    public let city: String
    /// The street's most common postcode, or the matched house number's.
    public let postcode: String
    /// The matched house number when one was asked for, else empty.
    public let number: String
    /// State, province or region in the local language; empty where the data names none.
    public let state: String
    /// ISO 3166-2 code without the country (NY, QC); empty where the data has none.
    public let stateCode: String
    /// Latitude of the street's middle.
    public let lat: Double?
    /// Longitude of the street's middle.
    public let lon: Double?

    enum CodingKeys: String, CodingKey {
        case id
        case street
        case city
        case postcode
        case number
        case state
        case stateCode = "state_code"
        case lat
        case lon
    }
}

/// A town from searchCities() or searchPostcodes().
public struct CitySuggestion: Codable, Hashable {
    public let city: String
    /// From searchCities() the city's postcode when it has exactly one, else empty.
    public let postcode: String
    /// State, province or region; empty where the data names none.
    public let state: String
    /// ISO 3166-2 code without the country (NY, QC); empty where the data has none.
    public let stateCode: String
    public let lat: Double?
    public let lon: Double?

    enum CodingKeys: String, CodingKey {
        case city
        case postcode
        case state
        case stateCode = "state_code"
        case lat
        case lon
    }
}

/// A house number from houseNumbers().
public struct NumberSuggestion: Codable, Hashable {
    /// As written: 12, 12A, 2088/19.
    public let number: String
    /// The postcode of that house.
    public let postcode: String

    enum CodingKeys: String, CodingKey {
        case number
        case postcode
    }
}

/// The checked address as the index writes it. A part the index can't settle keeps what was entered.
public struct AddressSuggestion: Codable, Hashable {
    public let street: String
    public let city: String
    public let postcode: String
    public let state: String
    public let stateCode: String

    enum CodingKeys: String, CodingKey {
        case street
        case city
        case postcode
        case state
        case stateCode = "state_code"
    }
}

/// A state, province or region from states().
public struct State: Codable, Hashable {
    /// ISO 3166-2 code without the country (NY, QC, 13); empty where it has none.
    public let code: String
    /// The name in the country's main language.
    public let name: String
    /// Other names and languages (Colombie-Britannique).
    public let otherNames: [String]

    enum CodingKeys: String, CodingKey {
        case code
        case name
        case otherNames = "other_names"
    }
}

/// How a country writes an address and what its forms ask for. Field names: name, organization, address,
/// sublocality, city, state, postcode and sorting_code.
public struct AddressFormat: Codable, Hashable {
    public let cc: String
    /// The fields line by line, in envelope order.
    public let lines: [[String]]
    /// The same order with the country's separators, one line per \n: {postcode} {city}.
    public let template: String
    /// The order in Latin letters where it differs from the local one, else empty.
    public let latinLines: [[String]]
    /// The template for latinLines, else empty.
    public let latinTemplate: String
    /// The fields the country's addresses need.
    public let required: [String]
    /// The fields written in capitals on the envelope.
    public let uppercase: [String]
    /// What the country calls a field: postcode postal, zip, eircode or pin; state province, state, county.
    public let labels: [String: String]
    /// A regular expression for the whole postcode in capitals; empty where there is none.
    public let postcodePattern: String
    public let postcodeExamples: [String]

    enum CodingKeys: String, CodingKey {
        case cc
        case lines
        case template
        case latinLines = "latin_lines"
        case latinTemplate = "latin_template"
        case required
        case uppercase
        case labels
        case postcodePattern = "postcode_pattern"
        case postcodeExamples = "postcode_examples"
    }
}

/// What checkEmail() found.
public struct EmailCheck: Codable, Hashable {
    /// The address trimmed, with the domain in lower case.
    public let email: String
    /// False when the address can't receive mail; reason says why.
    public let valid: Bool
    /// Empty when valid; else syntax, domain (no such domain) or no_mail (the domain takes no mail).
    public let reason: String
    /// Whether the domain has a mail server; nil when it wasn't looked up or the DNS didn't answer.
    public let mx: Bool?
    /// A throwaway mailbox service.
    public let disposable: Bool
    /// A mailbox of a role rather than a person: info@, sales@, noreply@.
    public let role: Bool
    /// A free mailbox anyone can open.
    public let free: Bool
    /// The address with the domain most likely meant. It can be set when valid is true, too.
    public let suggestion: String?

    enum CodingKeys: String, CodingKey {
        case email
        case valid
        case reason
        case mx
        case disposable
        case role
        case free
        case suggestion
    }
}

/// What checkPhone() found.
public struct PhoneCheck: Codable, Hashable {
    /// Whether the country's numbering plan has such a number.
    public let valid: Bool
    /// Empty when valid; else not_a_number, invalid_country_code, too_short, too_long, invalid_length or
    /// invalid.
    public let reason: String
    /// The number's country, lower case; nil for numbers of no country (+800).
    public let cc: String?
    public let callingCode: Int?
    /// The number to store and dial: +421905123456. Empty where no number could be read.
    public let e164: String
    /// +421 905 123 456
    public let international: String
    /// 0905 123 456
    public let national: String
    /// mobile, fixed_line, fixed_line_or_mobile, toll_free, premium_rate, voip, … or unknown.
    public let type: String

    enum CodingKeys: String, CodingKey {
        case valid
        case reason
        case cc
        case callingCode = "calling_code"
        case e164
        case international
        case national
        case type
    }
}

/// What checkIban() found.
public struct IbanCheck: Codable, Hashable {
    /// Whether the IBAN can exist. It doesn't tell whether the account is open.
    public let valid: Bool
    /// Empty when valid; else syntax, country, length, structure, checksum or bank_checksum.
    public let reason: String
    /// The IBAN to store: capitals, no spaces.
    public let iban: String
    /// The IBAN for print, in groups of four.
    public let formatted: String
    /// The IBAN's country, lower case.
    public let cc: String?
    public let bankCode: String
    public let branchCode: String
    public let account: String
    /// The bank's BIC (SWIFT code), where the register knows the bank.
    public let bic: String?
    /// The bank's name, where the register knows it.
    public let bank: String?
    /// Whether the country is in the Single Euro Payments Area.
    public let sepa: Bool

    enum CodingKeys: String, CodingKey {
        case valid
        case reason
        case iban
        case formatted
        case cc
        case bankCode = "bank_code"
        case branchCode = "branch_code"
        case account
        case bic
        case bank
        case sepa
    }
}

/// The local ways of a place, from locale().
public struct PlaceLocale: Codable, Hashable {
    public let cc: String
    /// IANA time zone; nil where the country has several and no point was given.
    public let timezone: String?
    /// All the country's time zones, the most populous first.
    public let timezones: [String]
    /// The time zone's offset at the moment of the call: +01:00.
    public let utcOffset: String?
    /// Whether summer time is on at the moment of the call.
    public let dst: Bool?
    /// BCP 47 tag of the country's main language: sk-SK.
    public let locale: String?
    /// The official languages, the most spoken first.
    public let languages: [String]
    /// ISO 4217 code.
    public let currency: String?
    public let currencySymbol: String?
    public let callingCode: Int?
    /// A date in figures as a CLDR pattern: d. M. y.
    public let dateFormat: String?
    /// dmy, mdy or ymd.
    public let dateOrder: String?
    /// 12 or 24.
    public let clock: Int?
    /// The first day of the week: monday.
    public let firstDay: String?
    /// The decimal separator.
    public let decimal: String?
    /// The thousands separator.
    public let group: String?

    enum CodingKeys: String, CodingKey {
        case cc
        case timezone
        case timezones
        case utcOffset = "utc_offset"
        case dst
        case locale
        case languages
        case currency
        case currencySymbol = "currency_symbol"
        case callingCode = "calling_code"
        case dateFormat = "date_format"
        case dateOrder = "date_order"
        case clock
        case firstDay = "first_day"
        case decimal
        case group
    }
}

/// A public holiday of publicHolidays().
public struct Holiday: Codable, Hashable {
    /// 2027-01-06.
    public let date: String
    /// In the country's main language. Two on one day are joined with "; ".
    public let name: String
    public let nameEn: String
    /// The day follows the moon and isn't announced yet, so it may move by a day or two (Eid al-Fitr).
    public let estimated: Bool

    enum CodingKeys: String, CodingKey {
        case date
        case name
        case nameEn = "name_en"
        case estimated
    }
}

/// A state or region that has holidays of its own.
public struct HolidayRegion: Codable, Hashable {
    /// ISO 3166-2 code without the country (BY).
    public let code: String
    public let name: String
}

/// A country's days off and a working day, from publicHolidays(). Dates are written 2027-01-06.
public struct PublicHolidays: Codable, Hashable {
    public let cc: String
    /// The code of the region whose own holidays are counted in; nil for the country's alone.
    public let state: String?
    /// The regions that have holidays of their own.
    public let states: [HolidayRegion]
    public let start: String
    public let end: String
    /// The days off every week: saturday, sunday.
    public let weekend: [String]
    /// From start to end, both included.
    public let holidays: [Holiday]
    /// Weekend days that are worked, in exchange for a day off in the week.
    public let weekendWorkdays: [String]
    /// The working day asked for.
    public let workday: String

    enum CodingKeys: String, CodingKey {
        case cc
        case state
        case states
        case start
        case end
        case weekend
        case holidays
        case weekendWorkdays = "weekend_workdays"
        case workday
    }
}

/// What the service can answer, from health().
public struct Health: Codable, Hashable {
    public let status: String
    /// How many countries and territories the index holds.
    public let countries: Int
    /// Whether nearbyStreets() works.
    public let reverse: Bool
    /// Whether searchPostcodes() works.
    public let postcodes: Bool

    enum CodingKeys: String, CodingKey {
        case status
        case countries
        case reverse
        case postcodes
    }
}

/// A street from nearbyStreets(). Its number is always empty: the point is the street's, not a house's.
public struct NearbyStreet: Codable, Hashable {
    /// For houseNumbers(). It changes when the index is rebuilt (weekly), so don't store it.
    public let id: Int
    public let street: String
    /// The city, town or district the street belongs to.
    public let city: String
    /// The street's most common postcode, or the matched house number's.
    public let postcode: String
    /// The matched house number when one was asked for, else empty.
    public let number: String
    /// State, province or region in the local language; empty where the data names none.
    public let state: String
    /// ISO 3166-2 code without the country (NY, QC); empty where the data has none.
    public let stateCode: String
    /// Latitude of the street's middle.
    public let lat: Double?
    /// Longitude of the street's middle.
    public let lon: Double?
    /// The street's country, lower case.
    public let cc: String
    /// Metres from the point to the middle of the street.
    public let distance: Int

    enum CodingKeys: String, CodingKey {
        case id
        case street
        case city
        case postcode
        case number
        case state
        case stateCode = "state_code"
        case lat
        case lon
        case cc
        case distance
    }
}

/// What checkAddress() found. A warning is a hint to look again, never a reason to refuse an order: a newly
/// built house can be missing from the address data.
public struct AddressCheck: Codable, Hashable {
    /// No city and no street of that name in the country.
    public let cityUnknown: Bool
    /// The street isn't known in that city, or in that postcode.
    public let streetUnknown: Bool
    /// The street is known but has no such house number.
    public let numberUnknown: Bool
    /// The postcode doesn't belong to the city or street.
    public let postcodeMismatch: Bool
    /// The address as the index writes it, where it was recognised but written differently; else nil.
    public let suggestion: AddressSuggestion?

    /// Whether any part of the address doesn't fit. A suggestion can come without a warning.
    public var hasWarnings: Bool {
        return cityUnknown || streetUnknown || numberUnknown || postcodeMismatch
    }

    enum CodingKeys: String, CodingKey {
        case cityUnknown = "city_unknown"
        case streetUnknown = "street_unknown"
        case numberUnknown = "number_unknown"
        case postcodeMismatch = "postcode_mismatch"
        case suggestion
    }
}

/// The form fields checkJunk() looks at. Set the ones your form has.
public struct JunkFields: Hashable {
    /// A whole name in one field.
    public var name: String?
    public var firstName: String?
    public var lastName: String?
    public var company: String?
    public var street: String?
    public var city: String?

    public init(
        name: String? = nil, firstName: String? = nil, lastName: String? = nil, company: String? = nil,
        street: String? = nil, city: String? = nil
    ) {
        self.name = name
        self.firstName = firstName
        self.lastName = lastName
        self.company = company
        self.street = street
        self.city = city
    }
}

/// What checkJunk() found.
public struct JunkCheck: Codable, Hashable {
    /// Whether any field looks like junk.
    public let junk: Bool
    /// Each field that was sent, by its name in the API (name, first_name, last_name, company, street, city),
    /// with the reasons it looks like junk: no_letters, digits, too_short, test, placeholder, keyboard, repeated,
    /// no_vowels or same_names. Empty where it doesn't.
    public let fields: [String: [String]]
}

/// A record of your customer database, for correctRecords(). Fill in what it has, as it is stored: a house number may
/// sit in the street and a postcode in the city.
public struct CustomerRecord: Codable, Hashable {
    /// Your own id of the record, sent back unchanged.
    public var id: String?
    /// The country of the address, of the names and of a phone number without its +code.
    public var country: String?
    public var street: String?
    public var number: String?
    public var postcode: String?
    public var city: String?
    public var email: String?
    public var phone: String?
    public var iban: String?
    /// A whole name in one field.
    public var name: String?
    public var firstName: String?
    public var lastName: String?
    public var company: String?

    public init(
        id: String? = nil, country: String? = nil, street: String? = nil, number: String? = nil,
        postcode: String? = nil, city: String? = nil, email: String? = nil, phone: String? = nil,
        iban: String? = nil, name: String? = nil, firstName: String? = nil, lastName: String? = nil,
        company: String? = nil
    ) {
        self.id = id
        self.country = country
        self.street = street
        self.number = number
        self.postcode = postcode
        self.city = city
        self.email = email
        self.phone = phone
        self.iban = iban
        self.name = name
        self.firstName = firstName
        self.lastName = lastName
        self.company = company
    }

    enum CodingKeys: String, CodingKey {
        case id
        case country = "cc"
        case street
        case number
        case postcode
        case city
        case email
        case phone
        case iban
        case name
        case firstName = "first_name"
        case lastName = "last_name"
        case company
    }
}

/// An address with each part in its field.
public struct AddressValue: Codable, Hashable {
    public let street: String
    public let number: String
    public let postcode: String
    public let city: String
}

/// What correctRecords() made of an address.
public struct AddressCorrection: Codable, Hashable {
    /// ok: nothing to change. fixed: only written differently, take value. suggested: a guess to confirm, in
    /// suggestion. problem: something can't be right or isn't known, see reasons. unchecked: there was nothing to
    /// check it against.
    public let status: String
    /// The same address written properly, safe to store.
    public let value: AddressValue
    /// What was most likely meant, for a person to confirm; nil without a guess.
    public let suggestion: AddressValue?
    /// What was done: spaces, swapped, postcode_split, number_split, case, accents, punctuation and format are in
    /// value; typo, city and postcode only in suggestion.
    public let fixes: [String]
    /// What is wrong: city_unknown, street_unknown, number_unknown, postcode_mismatch or junk.
    public let reasons: [String]
}

/// What correctRecords() made of an email address, a phone number, an IBAN, a name or a company.
public struct TextCorrection: Codable, Hashable {
    /// ok: nothing to change. fixed: only written differently, take value. suggested: a guess to confirm, in
    /// suggestion. problem: something can't be right or isn't known, see reasons. unchecked: there was nothing to
    /// check it against.
    public let status: String
    /// The same value written properly, safe to store. What can't be right stays as it was sent.
    public let value: String
    /// What was most likely meant, for a person to confirm; nil without a guess.
    public let suggestion: String?
    /// What was done: spaces, case, title and format are in value; typo and accents only in suggestion.
    public let fixes: [String]
    /// What is wrong: the reasons of checkEmail() (and disposable), checkPhone(), checkIban() or checkJunk().
    public let reasons: [String]
}

/// A record as correctRecords() answers it: the values it had something in, the others are nil.
public struct CorrectedRecord: Codable, Hashable {
    /// The id you sent.
    public let id: String?
    public let address: AddressCorrection?
    public let email: TextCorrection?
    public let phone: TextCorrection?
    public let iban: TextCorrection?
    public let name: TextCorrection?
    public let firstName: TextCorrection?
    public let lastName: TextCorrection?
    public let company: TextCorrection?

    enum CodingKeys: String, CodingKey {
        case id
        case address
        case email
        case phone
        case iban
        case name
        case firstName = "first_name"
        case lastName = "last_name"
        case company
    }
}

/// The API key's daily quota, as an answer told it. A day ends at midnight UTC.
public struct Quota: Hashable {
    /// Calls the key may make a day.
    public let limit: Int
    /// Calls left today.
    public let remaining: Int
}

struct Location: Codable {
    let cc: String?
}

#if compiler(>=5.5)
extension StreetSuggestion: Sendable {}
extension CitySuggestion: Sendable {}
extension NumberSuggestion: Sendable {}
extension AddressSuggestion: Sendable {}
extension State: Sendable {}
extension AddressFormat: Sendable {}
extension EmailCheck: Sendable {}
extension PhoneCheck: Sendable {}
extension IbanCheck: Sendable {}
extension PlaceLocale: Sendable {}
extension Health: Sendable {}
extension NearbyStreet: Sendable {}
extension AddressCheck: Sendable {}
extension JunkFields: Sendable {}
extension JunkCheck: Sendable {}
extension CustomerRecord: Sendable {}
extension AddressValue: Sendable {}
extension AddressCorrection: Sendable {}
extension TextCorrection: Sendable {}
extension CorrectedRecord: Sendable {}
extension Quota: Sendable {}
#endif
