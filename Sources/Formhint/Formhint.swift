import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Client of the formhint API (https://formhint.com/docs/). Create one and share it: it is safe to use from many
/// threads. A country is always an ISO 3166-1 alpha-2 code in any case: sk, de, us.
///
/// Each method calls `completion` once, on a queue of the URLSession, and returns the task so that you can cancel
/// it. With Swift 5.5 or newer the same methods exist with async/await.
public final class Formhint {
    public static let version = "1.2.0"
    public static let defaultBaseURL = URL(string: "https://api.formhint.com")!

    public typealias Completion<Value> = (Result<Value, FormhintError>) -> Void

    private let apiKey: String
    private let baseURL: URL
    private let timeout: TimeInterval
    private let session: URLSession
    private let lock = NSLock()
    private var lastQuota: Quota?
    private var lastNotice = ""

    /// - Parameters:
    ///   - apiKey: A key with no sites, from https://formhint.com/dashboard/.
    ///   - timeout: Seconds one call may wait for data.
    ///   - session: Your own session: a proxy, a test. The URLs it gets carry the API key.
    public init(
        apiKey: String, timeout: TimeInterval = 10, session: URLSession = .shared,
        baseURL: URL = Formhint.defaultBaseURL
    ) {
        self.apiKey = apiKey
        self.timeout = timeout
        self.session = session
        self.baseURL = baseURL
    }

    /// The key's quota as the last answer told it; nil before the first one.
    public var quota: Quota? {
        lock.lock()
        defer { lock.unlock() }
        return lastQuota
    }

    /// formhint's notice to its API clients, from the last answer: a coming change, say. Empty as a rule.
    public var notice: String {
        lock.lock()
        defer { lock.unlock() }
        return lastNotice
    }

    /// Streets whose name starts with the typed words, biggest first, 8 at most. With a city and an empty query,
    /// the city's streets.
    @discardableResult
    public func searchStreets(
        country: String, query: String, number: String? = nil, city: String? = nil, postcode: String? = nil,
        completion: @escaping Completion<[StreetSuggestion]>
    ) -> URLSessionTask {
        let parameters = [("cc", country), ("q", query), ("number", number), ("city", city), ("zip", postcode)]
        return get("streets", parameters, completion)
    }

    /// Cities, towns and districts whose name starts with the typed words, biggest first, 8 at most.
    @discardableResult
    public func searchCities(
        country: String, query: String, completion: @escaping Completion<[CitySuggestion]>
    ) -> URLSessionTask {
        return get("cities", [("cc", country), ("q", query)], completion)
    }

    /// The towns of a postcode, or of the postcodes that start with what was typed, 8 at most.
    @discardableResult
    public func searchPostcodes(
        country: String, query: String, completion: @escaping Completion<[CitySuggestion]>
    ) -> URLSessionTask {
        return get("postcodes", [("cc", country), ("q", query)], completion)
    }

    /// House numbers of one street (a StreetSuggestion's id, from the same day), 8 at most, those that start with
    /// the query first.
    @discardableResult
    public func houseNumbers(
        streetId: Int, query: String = "", completion: @escaping Completion<[NumberSuggestion]>
    ) -> URLSessionTask {
        return get("numbers", [("id", String(streetId)), ("q", query)], completion)
    }

    /// Whether the parts of a finished address fit together, with a correction where one is known.
    @discardableResult
    public func checkAddress(
        country: String, city: String, street: String? = nil, number: String? = nil, postcode: String? = nil,
        completion: @escaping Completion<AddressCheck>
    ) -> URLSessionTask {
        let parameters = [("cc", country), ("city", city), ("street", street), ("number", number), ("zip", postcode)]
        return get("check", parameters, completion)
    }

    /// The codes of the countries and territories the address index holds.
    @discardableResult
    public func countries(completion: @escaping Completion<[String]>) -> URLSessionTask {
        return get("countries", [], completion)
    }

    /// How a country writes an address. An unknown country code fails with `.notFound`.
    @discardableResult
    public func addressFormat(country: String, completion: @escaping Completion<AddressFormat>) -> URLSessionTask {
        return get("format", [("cc", country)], completion)
    }

    /// A country's states, provinces or regions for a picker; empty where the data lists none.
    @discardableResult
    public func states(country: String, completion: @escaping Completion<[State]>) -> URLSessionTask {
        return get("states", [("cc", country)], completion)
    }

    /// The country the call comes from, by its IP address, or nil: in an app the user's, on a server the server's.
    @discardableResult
    public func locate(completion: @escaping Completion<String?>) -> URLSessionTask {
        return get("locate", []) { (result: Result<Location, FormhintError>) in
            completion(result.map { $0.cc })
        }
    }

    /// The streets nearest to a point, nearest first: 5 at most, within about 5 km.
    @discardableResult
    public func nearbyStreets(
        latitude: Double, longitude: Double, completion: @escaping Completion<[NearbyStreet]>
    ) -> URLSessionTask {
        return get("reverse", [("lat", String(latitude)), ("lon", String(longitude))], completion)
    }

    /// Whether an email address can receive mail. No mail is sent.
    @discardableResult
    public func checkEmail(_ email: String, completion: @escaping Completion<EmailCheck>) -> URLSessionTask {
        return get("email", [("email", email)], completion)
    }

    /// Whether a phone number can be in use, and the number written the standard ways. `country` is that of a
    /// number typed without its +code.
    @discardableResult
    public func checkPhone(
        _ phone: String, country: String? = nil, completion: @escaping Completion<PhoneCheck>
    ) -> URLSessionTask {
        return get("phone", [("phone", phone), ("cc", country)], completion)
    }

    /// Whether an IBAN can exist, with its bank and BIC where they are known.
    @discardableResult
    public func checkIban(_ iban: String, completion: @escaping Completion<IbanCheck>) -> URLSessionTask {
        return get("iban", [("iban", iban)], completion)
    }

    /// Whether form fields hold junk: keyboard mash, a test entry, a placeholder name.
    @discardableResult
    public func checkJunk(_ fields: JunkFields, completion: @escaping Completion<JunkCheck>) -> URLSessionTask {
        let parameters = [
            ("name", fields.name), ("first_name", fields.firstName), ("last_name", fields.lastName),
            ("company", fields.company), ("street", fields.street), ("city", fields.city),
        ]
        return get("junk", parameters, completion)
    }

    /// Cleans up records of a customer database, 1 to 100 a call, answered in the order sent: each value written
    /// properly, and apart from it what was most likely meant. Each record counts towards the quota as one call,
    /// however many values it has. It needs a key with no sites.
    @discardableResult
    public func correctRecords(
        _ records: [CustomerRecord], completion: @escaping Completion<[CorrectedRecord]>
    ) -> URLSessionTask {
        var request = URLRequest(url: address("correct"), timeoutInterval: timeout)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        // Texts only, so there is nothing that could not be encoded.
        request.httpBody = try? JSONEncoder().encode(Batch(records: records))
        return send(request, completion)
    }

    /// A place's time zone, currency, languages and formats. Give both coordinates or neither.
    @discardableResult
    public func locale(
        country: String, latitude: Double? = nil, longitude: Double? = nil,
        completion: @escaping Completion<PlaceLocale>
    ) -> URLSessionTask {
        let point = [("lat", latitude.map { String($0) }), ("lon", longitude.map { String($0) })]
        return get("locale", [("cc", country)] + point, completion)
    }

    /// The days a date field leaves out, and the working day for a delivery estimate.
    ///
    /// - Parameters:
    ///   - state: A region's code or name, to count in the holidays only it has.
    ///   - start: Written 2027-01-04; without one, today in the country.
    ///   - end: Without one, a year after the start.
    ///   - days: How many working days after the start the workday is, up to 100; without it, the start itself or
    ///     the first working day after it.
    @discardableResult
    public func publicHolidays(
        country: String, state: String? = nil, start: String? = nil, end: String? = nil, days: Int? = nil,
        completion: @escaping Completion<PublicHolidays>
    ) -> URLSessionTask {
        let count = days.map { String($0) }
        let parameters = [("cc", country), ("state", state), ("start", start), ("end", end), ("days", count)]
        return get("holidays", parameters, completion)
    }

    /// What the service can answer now. It doesn't count towards the quota.
    @discardableResult
    public func health(completion: @escaping Completion<Health>) -> URLSessionTask {
        return get("health", [], completion)
    }

    // A nil value leaves its parameter out.
    private func get<Value: Decodable>(
        _ endpoint: String, _ parameters: [(String, String?)], _ completion: @escaping Completion<Value>
    ) -> URLSessionTask {
        return send(URLRequest(url: url(endpoint, parameters), timeoutInterval: timeout), completion)
    }

    private func send<Value: Decodable>(
        _ request: URLRequest, _ completion: @escaping Completion<Value>
    ) -> URLSessionTask {
        var request = request
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("formhint-swift/\(Formhint.version)", forHTTPHeaderField: "User-Agent")
        let task = session.dataTask(with: request) { data, response, error in
            guard let answer = response as? HTTPURLResponse, error == nil else {
                completion(.failure(Formhint.connectionError(error)))
                return
            }
            completion(self.read(data ?? Data(), answer))
        }
        task.resume()
        return task
    }

    private func address(_ endpoint: String) -> URL {
        return baseURL.appendingPathComponent("api").appendingPathComponent(endpoint)
    }

    private func url(_ endpoint: String, _ parameters: [(String, String?)]) -> URL {
        // Only unreserved characters stay as they are: URLComponents would leave a + in, which arrives as a space.
        let unreserved = CharacterSet(
            charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._~"
        )
        let query = (parameters + [("key", apiKey)]).compactMap { name, value in
            value?.addingPercentEncoding(withAllowedCharacters: unreserved).map { "\(name)=\($0)" }
        }
        var components = URLComponents(url: address(endpoint), resolvingAgainstBaseURL: false)!
        components.percentEncodedQuery = query.joined(separator: "&")
        return components.url!
    }

    private func read<Value: Decodable>(_ data: Data, _ response: HTTPURLResponse) -> Result<Value, FormhintError> {
        let decoder = JSONDecoder()
        remember(response, notice: (try? decoder.decode(Notice.self, from: data))?.motd)
        guard response.statusCode == 200 else {
            let detail = (try? decoder.decode(Failure.self, from: data))?.detail.text ?? ""
            return .failure(
                .answer(
                    status: response.statusCode,
                    message: detail.isEmpty ? "formhint answered with HTTP \(response.statusCode)" : detail,
                    retryAfter: Formhint.whole(response, "Retry-After")
                )
            )
        }
        guard let answer = try? decoder.decode(Answer<Value>.self, from: data) else {
            return .failure(.server(message: "formhint sent an answer that is not its JSON", status: 200))
        }
        return .success(answer.data)
    }

    private func remember(_ response: HTTPURLResponse, notice: String?) {
        let limit = Formhint.whole(response, "X-Quota-Limit")
        let remaining = Formhint.whole(response, "X-Quota-Remaining")
        lock.lock()
        defer { lock.unlock() }
        if let limit = limit, let remaining = remaining {
            lastQuota = Quota(limit: limit, remaining: remaining)
        }
        if let notice = notice {
            lastNotice = notice
        }
    }

    // Only the reason is passed on: the error of URLSession holds the URL, and the URL the API key.
    private static func connectionError(_ error: Error?) -> FormhintError {
        guard let error = error as NSError? else {
            return .connection(message: "formhint did not answer")
        }
        if error.domain == NSURLErrorDomain && error.code == NSURLErrorCancelled {
            return .cancelled
        }
        return .connection(message: "formhint did not answer: \(error.localizedDescription)")
    }

    private static func whole(_ response: HTTPURLResponse, _ header: String) -> Int? {
        // value(forHTTPHeaderField:) needs macOS 10.15; the names' case depends on the platform.
        for (name, value) in response.allHeaderFields {
            if let name = name as? String, name.lowercased() == header.lowercased(), let text = value as? String {
                return Int(text)
            }
        }
        return nil
    }
}

private struct Batch: Encodable {
    let records: [CustomerRecord]
}

private struct Notice: Decodable {
    let motd: String
}

private struct Answer<Value: Decodable>: Decodable {
    let data: Value
}

private struct Failure: Decodable {
    let detail: Detail

    /// A text, or for a wrong parameter a list of {loc: ["query", "cc"], msg}.
    struct Detail: Decodable {
        let text: String

        struct Problem: Decodable {
            let msg: String
            let loc: [Step]?
        }

        // A name, or a position in a list.
        struct Step: Decodable {
            let text: String

            init(from decoder: Decoder) throws {
                let container = try decoder.singleValueContainer()
                text = try (try? container.decode(String.self)) ?? String(container.decode(Int.self))
            }
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.singleValueContainer()
            if let text = try? container.decode(String.self) {
                self.text = text
                return
            }
            text = try container.decode([Problem].self).map { problem in
                let path = (problem.loc ?? []).dropFirst().map { $0.text }.joined(separator: ".")
                return (path.isEmpty ? "" : path + ": ") + problem.msg
            }.joined(separator: "; ")
        }
    }
}

#if compiler(>=5.5)
// Its mutable state is behind the lock.
extension Formhint: @unchecked Sendable {}
#endif
