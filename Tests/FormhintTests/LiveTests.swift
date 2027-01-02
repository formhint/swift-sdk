import XCTest
@testable import Formhint

/// Calls the real API. Runs only with a key in FORMHINT_API_KEY.
final class LiveTests: XCTestCase {
    private func client(key: String? = nil) throws -> Formhint {
        let environment = ProcessInfo.processInfo.environment
        guard let given = environment["FORMHINT_API_KEY"], !given.isEmpty else {
            throw XCTSkip("FORMHINT_API_KEY is not set")
        }
        let baseURL = environment["FORMHINT_BASE_URL"].flatMap { URL(string: $0) } ?? Formhint.defaultBaseURL
        return Formhint(apiKey: key ?? given, timeout: 20, baseURL: baseURL)
    }

    func testEveryEndpoint() async throws {
        let client = try self.client()
        let streets = try await client.searchStreets(country: "sk", query: "hlavná", city: "Košice")
        let street = try XCTUnwrap(streets.first)
        XCTAssertEqual(street.street, "Hlavná")
        let numbers = try await client.houseNumbers(streetId: street.id, query: "1")
        XCTAssertFalse(numbers.isEmpty)
        let cities = try await client.searchCities(country: "sk", query: "kosice")
        XCTAssertEqual(cities.first?.city, "Košice")
        let postcodes = try await client.searchPostcodes(country: "sk", query: "040 01")
        XCTAssertEqual(postcodes.first?.city, "Košice")
        let check = try await client.checkAddress(
            country: "sk", city: "Kosice", street: "Hlavna", number: "12", postcode: "81101"
        )
        XCTAssertTrue(check.hasWarnings)
        XCTAssertEqual(check.suggestion?.postcode, "040 01")
        let countries = try await client.countries()
        XCTAssertTrue(countries.contains("sk"))
        let format = try await client.addressFormat(country: "us")
        XCTAssertEqual(format.labels["postcode"], "zip")
        let states = try await client.states(country: "us")
        XCTAssertTrue(states.contains { $0.code == "NY" })
        _ = try await client.locate()
        let nearby = try await client.nearbyStreets(latitude: 48.7209, longitude: 21.258)
        XCTAssertEqual(nearby.first?.cc, "sk")
        let email = try await client.checkEmail("jan+a@gmial.com")
        XCTAssertEqual(email.suggestion, "jan+a@gmail.com")
        let phone = try await client.checkPhone("0905 123 456", country: "sk")
        XCTAssertEqual(phone.e164, "+421905123456")
        let iban = try await client.checkIban("SK08 0900 0000 0001 2312 3123")
        XCTAssertEqual(iban.bic, "GIBASKBX")
        let junk = try await client.checkJunk(JunkFields(lastName: "asdf"))
        XCTAssertEqual(junk.fields["last_name"], ["keyboard"])
        let record = CustomerRecord(id: "7", country: "sk", street: "Hlavna 1", city: "Kosice")
        let corrected = try await client.correctRecords([record]).first
        XCTAssertEqual(corrected?.id, "7")
        XCTAssertEqual(corrected?.address?.value.street, "Hlavná")
        XCTAssertEqual(corrected?.address?.value.number, "1")
        let place = try await client.locale(country: "sk", latitude: 48.7209, longitude: 21.258)
        XCTAssertEqual(place.timezone, "Europe/Bratislava")
        let holidays = try await client.publicHolidays(country: "de", state: "BY", start: "2027-01-04", days: 3)
        XCTAssertEqual(holidays.workday, "2027-01-08")
        let health = try await client.health()
        XCTAssertEqual(health.status, "ok")
        XCTAssertGreaterThan(client.quota?.remaining ?? 0, 0)
    }

    func testAnUnknownKey() async throws {
        do {
            _ = try await client(key: "pk_unknown").countries()
            XCTFail("no error")
        } catch let error as FormhintError {
            XCTAssertEqual(error, .authentication(message: "unknown API key"))
        }
    }
}
