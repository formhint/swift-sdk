import XCTest
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
@testable import Formhint

final class ClientTests: XCTestCase {
    func testSearchStreets() async throws {
        let client = try FakeServer.recorded("streets")
        let streets = try await client.searchStreets(
            country: "sk", query: "hlavná & kos+", number: "12", city: "Košice", postcode: "040 01"
        )
        XCTAssertEqual(
            FakeServer.url,
            "https://api.formhint.com/api/streets?cc=sk&q=hlavn%C3%A1%20%26%20kos%2B&number=12"
                + "&city=Ko%C5%A1ice&zip=040%2001&key=pk_test"
        )
        XCTAssertEqual(FakeServer.asked?.value(forHTTPHeaderField: "User-Agent"), "formhint-swift/\(Formhint.version)")
        XCTAssertEqual(FakeServer.asked?.timeoutInterval, 10)
        let street = try XCTUnwrap(streets.first)
        XCTAssertGreaterThan(street.id, 0)
        XCTAssertEqual([street.street, street.city, street.postcode], ["Hlavná", "Košice", "040 01"])
        XCTAssertEqual(street.state, "Košický kraj")
        XCTAssertEqual(street.lat, 48.72159)
    }

    func testLeavesOutWhatWasNotGiven() async throws {
        let client = try FakeServer.recorded("streets-us")
        let streets = try await client.searchStreets(country: "us", query: "")
        XCTAssertTrue(FakeServer.url.hasSuffix("/api/streets?cc=us&q=&key=pk_test"), FakeServer.url)
        XCTAssertEqual(streets.first?.stateCode, "NY")
    }

    func testCitiesPostcodesAndHouseNumbers() async throws {
        let cities = try await FakeServer.recorded("cities").searchCities(country: "sk", query: "kosice")
        XCTAssertEqual(cities.first?.city, "Košice")
        XCTAssertTrue(FakeServer.url.contains("/api/cities?cc=sk&q=kosice&"), FakeServer.url)
        let postcodes = try await FakeServer.recorded("postcodes").searchPostcodes(country: "sk", query: "040")
        XCTAssertEqual(postcodes.first?.postcode, "040 01")
        XCTAssertTrue(FakeServer.url.contains("/api/postcodes?cc=sk&q=040&"), FakeServer.url)
        let numbers = try await FakeServer.recorded("numbers").houseNumbers(streetId: 2305, query: "1")
        XCTAssertEqual(numbers.first?.number, "10/14")
        XCTAssertTrue(FakeServer.url.contains("/api/numbers?id=2305&q=1&"), FakeServer.url)
    }

    func testCheckAddress() async throws {
        let check = try await FakeServer.recorded("check").checkAddress(
            country: "sk", city: "Kosice", street: "Hlavna", number: "12", postcode: "81101"
        )
        XCTAssertTrue(
            FakeServer.url.contains("/api/check?cc=sk&city=Kosice&street=Hlavna&number=12&zip=81101&"),
            FakeServer.url
        )
        XCTAssertTrue(check.postcodeMismatch && check.hasWarnings)
        XCTAssertFalse(check.cityUnknown || check.streetUnknown || check.numberUnknown)
        XCTAssertEqual(check.suggestion?.street, "Hlavná")
        XCTAssertEqual(check.suggestion?.postcode, "040 01")
        let fine = try await FakeServer.recorded("check-ok").checkAddress(country: "sk", city: "Košice")
        XCTAssertFalse(fine.hasWarnings)
        XCTAssertNil(fine.suggestion)
    }

    func testCountriesFormatsAndStates() async throws {
        let countries = try await FakeServer.recorded("countries").countries()
        XCTAssertTrue(countries.contains("sk"))
        let format = try await FakeServer.recorded("format").addressFormat(country: "us")
        XCTAssertEqual(format.lines[3], ["city", "state", "postcode"])
        XCTAssertEqual(format.labels["postcode"], "zip")
        XCTAssertNotNil("95014".range(of: "^(?:\(format.postcodePattern))$", options: .regularExpression))
        let japan = try await FakeServer.recorded("format-jp").addressFormat(country: "jp")
        XCTAssertFalse(japan.latinLines.isEmpty)
        let states = try await FakeServer.recorded("states").states(country: "ca")
        XCTAssertEqual(states[1].code, "BC")
        XCTAssertEqual(states[1].otherNames, ["Colombie-Britannique"])
    }

    func testPlaces() async throws {
        let country = try await FakeServer.recorded("locate").locate()
        XCTAssertNil(country)
        let streets = try await FakeServer.recorded("reverse").nearbyStreets(latitude: 48.7209, longitude: 21.258)
        XCTAssertEqual(streets.first?.street, "Hlavné námestie")
        XCTAssertEqual(streets.first?.cc, "sk")
        XCTAssertEqual(streets.first?.distance, 44)
        XCTAssertTrue(FakeServer.url.contains("/api/reverse?lat=48.7209&lon=21.258&"), FakeServer.url)
        let place = try await FakeServer.recorded("locale").locale(country: "sk", latitude: 48.7209, longitude: 21.258)
        XCTAssertEqual(place.timezone, "Europe/Bratislava")
        XCTAssertEqual(place.utcOffset, "+01:00")
        XCTAssertEqual(place.clock, 24)
        XCTAssertTrue(FakeServer.url.contains("/api/locale?cc=sk&lat=48.7209&lon=21.258&"), FakeServer.url)
        let states = try await FakeServer.recorded("locale-us").locale(country: "us")
        XCTAssertNil(states.timezone)
        XCTAssertNil(states.dst)
        XCTAssertTrue(FakeServer.url.hasSuffix("/api/locale?cc=us&key=pk_test"), FakeServer.url)
    }

    func testPublicHolidays() async throws {
        let bavaria = try await FakeServer.recorded("holidays").publicHolidays(
            country: "de", state: "Bayern", start: "2027-01-04", end: "2027-01-31", days: 3
        )
        let query = "?cc=de&state=Bayern&start=2027-01-04&end=2027-01-31&days=3&key=pk_test"
        XCTAssertTrue(FakeServer.url.hasSuffix("/api/holidays" + query), FakeServer.url)
        XCTAssertEqual(bavaria.state, "BY")
        XCTAssertEqual(bavaria.workday, "2027-01-08")
        XCTAssertEqual(bavaria.weekend, ["saturday", "sunday"])
        XCTAssertEqual(bavaria.states.first, HolidayRegion(code: "BB", name: "Brandenburg"))
        let epiphany = Holiday(date: "2027-01-06", name: "Heilige Drei Könige", nameEn: "Epiphany", estimated: false)
        XCTAssertEqual(bavaria.holidays, [epiphany])
        let hungary = try await FakeServer.recorded("holidays-hu").publicHolidays(country: "hu")
        XCTAssertTrue(FakeServer.url.hasSuffix("/api/holidays?cc=hu&key=pk_test"), FakeServer.url)
        XCTAssertNil(hungary.state)
        XCTAssertEqual(hungary.states, [])
        XCTAssertEqual(hungary.weekendWorkdays, ["2026-08-08"])
    }

    func testChecks() async throws {
        let email = try await FakeServer.recorded("email").checkEmail("jan+shop@gmial.com")
        XCTAssertEqual(email.suggestion, "jan.novak@gmail.com")
        XCTAssertTrue(FakeServer.url.contains("email=jan%2Bshop%40gmial.com&"), FakeServer.url)
        let wrong = try await FakeServer.recorded("email-syntax").checkEmail("jan.novak")
        XCTAssertFalse(wrong.valid)
        XCTAssertEqual(wrong.reason, "syntax")
        XCTAssertNil(wrong.mx)
        let phone = try await FakeServer.recorded("phone").checkPhone("0905 123 456", country: "sk")
        XCTAssertEqual(phone.e164, "+421905123456")
        XCTAssertEqual(phone.callingCode, 421)
        XCTAssertTrue(FakeServer.url.contains("/api/phone?phone=0905%20123%20456&cc=sk&"), FakeServer.url)
        let noPhone = try await FakeServer.recorded("phone-bad").checkPhone("abc")
        XCTAssertNil(noPhone.cc)
        let iban = try await FakeServer.recorded("iban").checkIban("SK08 0900 0000 0001 2312 3123")
        XCTAssertEqual(iban.bankCode, "0900")
        XCTAssertEqual(iban.bic, "GIBASKBX")
        let fields = JunkFields(firstName: "asdf", lastName: "Test", city: "Košice")
        let junk = try await FakeServer.recorded("junk").checkJunk(fields)
        XCTAssertTrue(junk.junk)
        XCTAssertEqual(junk.fields, ["first_name": ["keyboard"], "last_name": ["test"], "city": []])
        XCTAssertTrue(
            FakeServer.url.contains("/api/junk?first_name=asdf&last_name=Test&city=Ko%C5%A1ice&key="), FakeServer.url
        )
        let health = try await FakeServer.recorded("health").health()
        XCTAssertEqual(health.status, "ok")
    }

    func testCorrectRecords() async throws {
        let client = try FakeServer.recorded("correct")
        let sent = [
            CustomerRecord(id: "123", country: "sk", street: "Hlvaná 1", city: "Kosice", firstName: "JÁN"),
            CustomerRecord(country: "sk", company: "asdf"),
        ]
        let records = try await client.correctRecords(sent)
        XCTAssertEqual(FakeServer.url, "https://api.formhint.com/api/correct")
        XCTAssertEqual(FakeServer.asked?.httpMethod, "POST")
        XCTAssertEqual(FakeServer.asked?.value(forHTTPHeaderField: "Authorization"), "Bearer pk_test")
        XCTAssertEqual(FakeServer.asked?.value(forHTTPHeaderField: "Content-Type"), "application/json")
        let body = try JSONDecoder().decode([String: [[String: String]]].self, from: FakeServer.sent)
        XCTAssertEqual(body, ["records": [
            ["id": "123", "cc": "sk", "street": "Hlvaná 1", "city": "Kosice", "first_name": "JÁN"],
            ["cc": "sk", "company": "asdf"],
        ]])
        let first = try XCTUnwrap(records.first)
        XCTAssertEqual(first.id, "123")
        XCTAssertEqual(first.address, AddressCorrection(
            status: "suggested",
            value: AddressValue(street: "Hlvaná", number: "1", postcode: "040 01", city: "Košice"),
            suggestion: AddressValue(street: "Hlavná", number: "1", postcode: "040 01", city: "Košice"),
            fixes: ["number_split", "accents", "format", "typo"], reasons: ["street_unknown"]
        ))
        XCTAssertEqual(first.email?.suggestion, "jan.novak@gmail.com")
        XCTAssertEqual(first.firstName?.value, "Ján")
        XCTAssertNil(first.company)
        XCTAssertNil(records[1].id)
        XCTAssertEqual(records[1].company?.reasons, ["keyboard"])
        let refusing = try FakeServer.recorded("error-422-body", status: 422)
        do {
            _ = try await refusing.correctRecords([CustomerRecord()])
            XCTFail("not refused")
        } catch {
            let message = "records.0.emial: Extra inputs are not permitted"
            XCTAssertEqual(error as? FormhintError, .invalidRequest(message: message))
        }
    }

    func testErrors() async throws {
        let wrong = "cc: String should match pattern '^[A-Za-z]{2}$'; q: Field required"
        let expected: [(String, Int, FormhintError)] = [
            ("error-401", 401, .authentication(message: "unknown API key")),
            ("error-403", 403, .accessDenied(message: "this API key is not allowed on this site")),
            ("error-404", 404, .notFound(message: "no address format for this country")),
            ("error-414", 414, .invalidRequest(message: "query string too long")),
            ("error-422", 422, .invalidRequest(message: wrong)),
            ("error-422-text", 422, .invalidRequest(message: "lat and lon go together")),
        ]
        for (fixture, status, error) in expected {
            let failure = await failure(of: try FakeServer.recorded(fixture, status: status))
            XCTAssertEqual(failure, error)
        }
    }

    func testRateLimitSaysWhenToRetryAndKeepsTheQuota() async throws {
        let client = try FakeServer.recorded(
            "error-429", status: 429,
            headers: ["Retry-After": "3600", "X-Quota-Limit": "50000", "X-Quota-Remaining": "0"]
        )
        XCTAssertNil(client.quota)
        let failure = await failure(of: client)
        XCTAssertEqual(failure, .rateLimit(message: "daily quota of this API key used up", retryAfter: 3600))
        XCTAssertEqual(failure?.localizedDescription, "daily quota of this API key used up")
        XCTAssertEqual(client.quota, Quota(limit: 50000, remaining: 0))
    }

    func testNoticeAndUnknownFields() async throws {
        let client = FakeServer.client(
            #"{"motd":"v2 is coming","data":[{"number":"1","postcode":"","new":{"a":1}}],"extra":true}"#
        )
        XCTAssertEqual(client.notice, "")
        let numbers = try await client.houseNumbers(streetId: 1)
        XCTAssertEqual(numbers.first?.number, "1")
        XCTAssertEqual(client.notice, "v2 is coming")
    }

    func testAnswersThatAreNotTheApis() async {
        let gateway = await failure(of: FakeServer.client("<html>Bad gateway</html>", status: 502))
        XCTAssertEqual(gateway, .server(message: "formhint answered with HTTP 502", status: 502))
        for body in ["<html></html>", #"{"motd":""}"#, #"{"motd":"","data":{"a":1}}"#] {
            let failure = await failure(of: FakeServer.client(body))
            XCTAssertEqual(failure, .server(message: "formhint sent an answer that is not its JSON", status: 200))
        }
    }

    func testNoAnswerDoesNotShowTheKey() async {
        let client = Formhint(apiKey: "pk_secret", baseURL: URL(string: "http://127.0.0.1:9")!)
        guard case .connection(let message)? = await failure(of: client) else {
            return XCTFail("not a connection error")
        }
        XCTAssertFalse(message.contains("pk_secret"), message)
    }

    func testCancelling() async throws {
        let client = try FakeServer.recorded("countries")
        FakeServer.silent = true
        let call = Task { try await client.countries() }
        try await Task.sleep(nanoseconds: 100_000_000)
        call.cancel()
        let result = await call.result
        XCTAssertThrowsError(try result.get()) { XCTAssertEqual($0 as? FormhintError, .cancelled) }
    }

    func testCompletionHandler() throws {
        let client = try FakeServer.recorded("states")
        let answered = expectation(description: "answered")
        client.states(country: "ca") { result in
            XCTAssertEqual((try? result.get())?.first?.code, "AB")
            answered.fulfill()
        }
        wait(for: [answered], timeout: 5)
    }

    private func failure(of client: Formhint) async -> FormhintError? {
        do {
            _ = try await client.countries()
            return nil
        } catch {
            return error as? FormhintError
        }
    }
}
