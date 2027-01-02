# formhint Swift SDK

Swift client for the [formhint API](https://formhint.com/docs/). It suggests addresses in more than 200 countries and territories, checks whether a finished address fits together, and checks email addresses, phone numbers, IBANs and junk in name fields. Answers come back as structs, errors as one enum.

- Swift 5.0 or newer; `async`/`await` with Swift 5.5 on macOS 10.15, iOS 13, tvOS 13, watchOS 6 and Linux, completion handlers everywhere
- No dependencies besides Foundation
- The API is free with a key: 50,000 requests per key and day

## Install

In `Package.swift`, or in Xcode under **File**, **Add Package Dependencies**:

```swift
dependencies: [
    .package(url: "https://github.com/formhint/swift-sdk.git", from: "1.2.0"),
],
targets: [
    .target(name: "YourApp", dependencies: [.product(name: "Formhint", package: "swift-sdk")]),
]
```

## Get a key

Create a free account at [formhint.com](https://formhint.com/register/) and, in the [dashboard](https://formhint.com/dashboard/), a key **with no sites**. A key that lists sites is answered only in web pages on those sites, so an app or a server gets a 403 with it.

A key inside an app can be read out of it, and whoever does that can use up its daily quota. Give the app a key of its own, so you can replace it without touching your other projects, or call formhint from your server.

## Use it

```swift
import Formhint

let formhint = Formhint(apiKey: "pk_your_key")

// Suggestions while someone types
for street in try await formhint.searchStreets(country: "sk", query: "hlavna kos") {
    print("\(street.street), \(street.postcode) \(street.city)")
}

// A finished address
let check = try await formhint.checkAddress(
    country: "sk", city: "Kosice", street: "Hlavna", number: "12", postcode: "81101"
)
check.postcodeMismatch       // true
check.suggestion?.postcode   // "040 01"
check.suggestion?.street     // "Hlavná"

// The rest of the form
try await formhint.checkEmail("jan.novak@gmial.com").suggestion         // "jan.novak@gmail.com"
try await formhint.checkPhone("0905 123 456", country: "sk").e164       // "+421905123456"
try await formhint.checkIban("SK08 0900 0000 0001 2312 3123").bic       // "GIBASKBX"
try await formhint.checkJunk(JunkFields(lastName: "asdf")).junk         // true
```

Treat a warning as a hint to look again. A newly built house can be missing from the address data, so don't refuse an order because of one.

Create one client and share it. It is safe to use from many threads.

### With completion handlers

Every method also takes a completion handler and returns the `URLSessionTask`, so you can cancel the call when the next letter is typed. The handler runs on a queue of the `URLSession`, not on the main one:

```swift
typing?.cancel()
typing = formhint.searchStreets(country: "sk", query: text) { result in
    DispatchQueue.main.async {
        self.suggestions = (try? result.get()) ?? []
    }
}
```

With `async`/`await`, cancelling the Swift task cancels the call.

## Clean up the records you already have

Nobody is there to ask about an old record, so each value comes back in two parts. `value` is the same thing written properly and safe to store: no stray spaces, the house number and the postcode in their own fields, the accents of a known street. `suggestion` is a guess, such as a street one typing slip away, for a person to confirm.

```swift
let records = try await formhint.correctRecords([
    CustomerRecord(id: "7", country: "sk", street: "Hlvaná 1", city: "Kosice", phone: "0905 123 456"),
])
records[0].id                            // "7"
records[0].address?.status               // "suggested"
records[0].address?.value.number         // "1"
records[0].address?.value.city           // "Košice"
records[0].address?.suggestion?.street   // "Hlavná"
records[0].phone?.value                  // "+421905123456"
```

A call takes up to 100 records and needs a key with no sites. Each record counts as one request, however many values it has, so 100 records take 100. Don't delete a record because of a `problem`: the house may only be missing from the address data.

## Delivery dates

`publicHolidays` lists the days a date field leaves out, and works out the day a parcel arrives: here three working days after Monday 4 January, with a holiday only some German regions have in between.

```swift
let found = try await formhint.publicHolidays(country: "de", state: "BY", start: "2027-01-04", days: 3)
found.workday              // "2027-01-08"
found.holidays[0].date     // "2027-01-06"
found.holidays[0].nameEn   // "Epiphany"
found.weekend              // ["saturday", "sunday"]
found.states[3].name       // "Bayern", one of the regions with holidays of their own
```

Dates are texts like `2027-01-04`. Without a start it counts from today in the country, and without an end it lists a year. Without a number of days, `workday` is the start itself or the first working day after it. `weekendWorkdays` are Saturdays and Sundays worked in exchange for a day off, as in Hungary. A holiday with `estimated` set follows the moon and isn't announced yet, so it may move by a day or two.

## Methods

Countries are ISO 3166-1 alpha-2 codes in any case (`sk`, `de`, `us`).

| Method | Answers |
| --- | --- |
| `searchStreets(country:query:number:city:postcode:)` | Up to 8 streets that start with the typed words |
| `searchCities(country:query:)` | Up to 8 cities, towns and districts |
| `searchPostcodes(country:query:)` | The towns of a postcode, or of its first digits |
| `houseNumbers(streetId:query:)` | A street's house numbers with their postcodes |
| `checkAddress(country:city:street:number:postcode:)` | Which parts don't fit, and the corrected address |
| `nearbyStreets(latitude:longitude:)` | Up to 5 streets around a point |
| `checkEmail(_:)` | Whether it can receive mail, typo fix, disposable and role mailboxes |
| `checkPhone(_:country:)` | Whether the number can exist, E.164 and national form, mobile or landline |
| `checkIban(_:)` | Length, layout and check digits, the bank and its BIC |
| `checkJunk(_:)` | Keyboard mash, test entries and placeholder names |
| `correctRecords(_:)` | Up to 100 records of a customer database, cleaned up |
| `addressFormat(country:)` | Field order, required fields, postcode pattern |
| `states(country:)` | States, provinces or regions for a picker |
| `locale(country:latitude:longitude:)` | Time zone, currency, languages, date and number formats |
| `publicHolidays(country:state:start:end:days:)` | Public holidays, and the working day for a delivery estimate |
| `countries()` | The countries the address index holds |
| `locate()` | The country the call comes from: in an app the user's, on a server the server's |
| `health()` | What the service can answer now |

The fields of each answer are described in [`Models.swift`](Sources/Formhint/Models.swift), which Xcode shows, and in the [API documentation](https://formhint.com/docs/).

## Errors

Every failed call ends with a `FormhintError`:

| Case | When |
| --- | --- |
| `.authentication` | 401, the key doesn't exist |
| `.accessDenied` | 403, the key is limited to its sites or the account is blocked |
| `.notFound` | 404, nothing is known for that country code |
| `.invalidRequest` | 400, 413, 414 or 422, a parameter is wrong; the message names it |
| `.rateLimit` | 429, the daily quota or the limit per minute; `retryAfter` is the seconds to wait |
| `.server` | Any other status, or an answer that isn't JSON |
| `.connection` | No answer: DNS, connection, timeout |
| `.cancelled` | You cancelled the call |

An address check should never stop a checkout, so carry on without it:

```swift
let check = try? await formhint.checkAddress(country: "sk", city: city, street: street)
```

The SDK doesn't repeat a failed call by itself.

## Quota, timeout and your own URLSession

```swift
formhint.quota    // Quota(limit: 50000, remaining: 49873), from the last answer
formhint.notice   // formhint's notice to API clients, empty as a rule

Formhint(apiKey: key, timeout: 3)           // seconds to wait for data, 10 by default
Formhint(apiKey: key, session: mySession)   // a proxy, a test
```

The API key travels in the URL, so keep the requests of your `URLSession` out of your logs.

## Development

```sh
swift test
FORMHINT_API_KEY=pk_… swift test   # also calls the real API
```

## Links

[API documentation](https://formhint.com/docs/) · [Pricing and limits](https://formhint.com/pricing/) · [Privacy](https://formhint.com/privacy/) · [Terms](https://formhint.com/terms/)

Other languages: [PHP](https://github.com/formhint/php-sdk) · [JavaScript](https://github.com/formhint/js-sdk) · [C#](https://github.com/formhint/c-sharp-sdk) · [Kotlin](https://github.com/formhint/kotlin-sdk) · [Python](https://github.com/formhint/python-sdk)

MIT licensed, see [LICENSE](LICENSE).
