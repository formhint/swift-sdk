#if compiler(>=5.5)
import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// The client's methods with async/await. They throw a FormhintError, and a cancelled Swift task cancels its call.
@available(macOS 10.15, iOS 13, tvOS 13, watchOS 6, *)
extension Formhint {
    /// Streets whose name starts with the typed words, biggest first, 8 at most. With a city and an empty query,
    /// the city's streets.
    public func searchStreets(
        country: String, query: String, number: String? = nil, city: String? = nil, postcode: String? = nil
    ) async throws -> [StreetSuggestion] {
        return try await answer {
            self.searchStreets(country: country, query: query, number: number, city: city, postcode: postcode, completion: $0)
        }
    }

    /// Cities, towns and districts whose name starts with the typed words, biggest first, 8 at most.
    public func searchCities(country: String, query: String) async throws -> [CitySuggestion] {
        return try await answer { self.searchCities(country: country, query: query, completion: $0) }
    }

    /// The towns of a postcode, or of the postcodes that start with what was typed, 8 at most.
    public func searchPostcodes(country: String, query: String) async throws -> [CitySuggestion] {
        return try await answer { self.searchPostcodes(country: country, query: query, completion: $0) }
    }

    /// House numbers of one street (a StreetSuggestion's id, from the same day), 8 at most, those that start with
    /// the query first.
    public func houseNumbers(streetId: Int, query: String = "") async throws -> [NumberSuggestion] {
        return try await answer { self.houseNumbers(streetId: streetId, query: query, completion: $0) }
    }

    /// Whether the parts of a finished address fit together, with a correction where one is known.
    public func checkAddress(
        country: String, city: String, street: String? = nil, number: String? = nil, postcode: String? = nil
    ) async throws -> AddressCheck {
        return try await answer {
            self.checkAddress(country: country, city: city, street: street, number: number, postcode: postcode, completion: $0)
        }
    }

    /// The codes of the countries and territories the address index holds.
    public func countries() async throws -> [String] {
        return try await answer { self.countries(completion: $0) }
    }

    /// How a country writes an address. An unknown country code fails with `.notFound`.
    public func addressFormat(country: String) async throws -> AddressFormat {
        return try await answer { self.addressFormat(country: country, completion: $0) }
    }

    /// A country's states, provinces or regions for a picker; empty where the data lists none.
    public func states(country: String) async throws -> [State] {
        return try await answer { self.states(country: country, completion: $0) }
    }

    /// The country the call comes from, by its IP address, or nil: in an app the user's, on a server the server's.
    public func locate() async throws -> String? {
        return try await answer { self.locate(completion: $0) }
    }

    /// The streets nearest to a point, nearest first: 5 at most, within about 5 km.
    public func nearbyStreets(latitude: Double, longitude: Double) async throws -> [NearbyStreet] {
        return try await answer { self.nearbyStreets(latitude: latitude, longitude: longitude, completion: $0) }
    }

    /// Whether an email address can receive mail. No mail is sent.
    public func checkEmail(_ email: String) async throws -> EmailCheck {
        return try await answer { self.checkEmail(email, completion: $0) }
    }

    /// Whether a phone number can be in use, and the number written the standard ways. `country` is that of a
    /// number typed without its +code.
    public func checkPhone(_ phone: String, country: String? = nil) async throws -> PhoneCheck {
        return try await answer { self.checkPhone(phone, country: country, completion: $0) }
    }

    /// Whether an IBAN can exist, with its bank and BIC where they are known.
    public func checkIban(_ iban: String) async throws -> IbanCheck {
        return try await answer { self.checkIban(iban, completion: $0) }
    }

    /// Whether form fields hold junk: keyboard mash, a test entry, a placeholder name.
    public func checkJunk(_ fields: JunkFields) async throws -> JunkCheck {
        return try await answer { self.checkJunk(fields, completion: $0) }
    }

    /// Cleans up records of a customer database, 1 to 100 a call, answered in the order sent: each value written
    /// properly, and apart from it what was most likely meant. Each record counts towards the quota as one call,
    /// however many values it has. It needs a key with no sites.
    public func correctRecords(_ records: [CustomerRecord]) async throws -> [CorrectedRecord] {
        return try await answer { self.correctRecords(records, completion: $0) }
    }

    /// A place's time zone, currency, languages and formats. Give both coordinates or neither.
    public func locale(
        country: String, latitude: Double? = nil, longitude: Double? = nil
    ) async throws -> PlaceLocale {
        return try await answer {
            self.locale(country: country, latitude: latitude, longitude: longitude, completion: $0)
        }
    }

    /// The days a date field leaves out, and the working day for a delivery estimate.
    ///
    /// - Parameters:
    ///   - state: A region's code or name, to count in the holidays only it has.
    ///   - start: Written 2027-01-04; without one, today in the country.
    ///   - end: Without one, a year after the start.
    ///   - days: How many working days after the start the workday is, up to 100; without it, the start itself or
    ///     the first working day after it.
    public func publicHolidays(
        country: String, state: String? = nil, start: String? = nil, end: String? = nil, days: Int? = nil
    ) async throws -> PublicHolidays {
        return try await answer {
            self.publicHolidays(country: country, state: state, start: start, end: end, days: days, completion: $0)
        }
    }

    /// What the service can answer now. It doesn't count towards the quota.
    public func health() async throws -> Health {
        return try await answer { self.health(completion: $0) }
    }

    private func answer<Value>(
        _ start: (@escaping Completion<Value>) -> URLSessionTask
    ) async throws -> Value {
        let call = Call()
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                call.started(start { continuation.resume(with: $0) })
            }
        } onCancel: {
            call.cancel()
        }
    }
}

/// The running call of a Swift task, which can be cancelled before the call has started.
private final class Call: @unchecked Sendable {
    private let lock = NSLock()
    private var task: URLSessionTask?
    private var cancelled = false

    func started(_ task: URLSessionTask) {
        lock.lock()
        self.task = task
        let cancelled = self.cancelled
        lock.unlock()
        if cancelled { task.cancel() }
    }

    func cancel() {
        lock.lock()
        cancelled = true
        let task = self.task
        lock.unlock()
        task?.cancel()
    }
}
#endif
