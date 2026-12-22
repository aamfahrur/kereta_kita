# Kereta Kita

A train ticket booking app built with Flutter: search, compare, pick a seat on
an interactive coach map, "pay", and keep a boarding pass that flips over.

> **Everything here is fictional.** Trains, timetables, prices, seat occupancy
> and payment methods are made up, and the app is not affiliated with any
> railway operator. There is no backend, no payment is ever made, and the QR
> code is a dummy. Station names are real places, used only as a setting.

<!-- Demo GIF: save it as docs/demo.gif, then replace this comment with
     ![Booking a seat in Kereta Kita](docs/demo.gif) -->

## Screenshots

| Search | Results | Filter | Seat map |
| --- | --- | --- | --- |
| ![Search form with stations, date and passengers](docs/screenshots/search.png) | ![List of trains with times, class and price](docs/screenshots/results.png) | ![Filter sheet for class, departure time and price](docs/screenshots/filter.png) | ![Seat map with two chosen seats](docs/screenshots/seats.png) |

| Summary | Simulated payment | Boarding pass | Flipped, with dummy QR |
| --- | --- | --- | --- |
| ![Trip, passengers and total price](docs/screenshots/summary.png) | ![Payment screen with a notice that it is a simulation](docs/screenshots/payment.png) | ![Front of the boarding pass](docs/screenshots/ticket.png) | ![Back of the boarding pass with a dummy QR code](docs/screenshots/ticket-qr.png) |

Dark mode, including a class with another seat layout and a seat lost to
someone else while paying:

| Search | Another layout | Seat just taken | My tickets |
| --- | --- | --- | --- |
| ![Search form in dark mode](docs/screenshots/search-dark.png) | ![Seat map with one seat on the left and two on the right](docs/screenshots/seats-dark.png) | ![Message that the chosen seat was taken, with a button to choose another](docs/screenshots/seat-taken-dark.png) | ![List of saved tickets](docs/screenshots/tickets-dark.png) |

The interface is in Indonesian.

## Features

- **Seat map drawn from JSON.** Rows, columns, aisles, gaps and taken seats are
  all data. The four bundled classes use three different layouts and one widget.
- **Whole-train overview.** Every coach is drawn in miniature above the map, so
  free seats are visible before you open a coach.
- **Always in season.** The timetable stores times of day and offsets, not
  dates, so there are trains on whatever day the app is opened.
- **States on demand.** A settings sheet switches between normal, slow and
  failing requests, plus one where somebody else takes your seat as you pay.
- **Tickets stay on the device** and open without a connection.
- **Accessible.** Each seat announces its number, position and state. Taken
  seats differ in shape as well as colour, text scales, and animations respect
  the system's reduced-motion setting.

## Run it

Requires Flutter 3.41 or newer.

```sh
flutter pub get
flutter run
```

## How it is built

```
lib/
  core/       theme, Indonesian and WIB formatting
  domain/     models, booking rules, repository interfaces (no Flutter UI)
  data/       JSON timetable, simulated network, on-device storage
  features/   one folder per step: search, results, seats, checkout, tickets
  providers.dart   wiring and state
```

**Replacing the JSON with an API.** Screens only know the interfaces in
[`lib/domain/repositories.dart`](lib/domain/repositories.dart). Write an HTTP
implementation, change one provider in
[`lib/providers.dart`](lib/providers.dart), and no screen changes.
[`Timetable`](lib/data/timetable.dart) already emits the JSON an API would send:

```json
{
  "id": "KK-101|2027-01-15|Eksekutif|GMR-YK",
  "train": "Nusantara Ekspres",
  "class": "Eksekutif",
  "from": { "code": "GMR", "name": "Gambir", "city": "Jakarta" },
  "to": { "code": "YK", "name": "Yogyakarta", "city": "Yogyakarta" },
  "departure": "2027-01-15T08:00:00+07:00",
  "arrival": "2027-01-15T14:20:00+07:00",
  "price": 440000,
  "coaches": [
    { "name": "EKS-1", "rows": 13, "layout": ["A", "B", "_", "C", "D"], "booked": ["1A", "1B", "4C", "7D"] }
  ]
}
```

(Shortened. `_` is an aisle, and an optional `missing` list marks positions
without a seat.)

**Why Riverpod.** Most state here is a request: loading, failed, or data.
Riverpod models that directly with `AsyncValue`, caches a search per query, and
lets tests replace the clock and the storage without a mocking library. Bloc
would work too, at the cost of an event and state class for each of these small
flows. The booking rules themselves live in a plain immutable class,
[`BookingDraft`](lib/domain/booking_draft.dart), and depend on neither.

**Adding a travel class.** Add a class entry to
[`assets/data/timetable.json`](assets/data/timetable.json), for example with
`"layout": ["A", "_", "B", "C", "_", "D"]`. No code changes.

## Tests

```sh
flutter analyze
flutter test
```

Unit tests cover the timetable, seat rules, filters and repositories. Widget
tests cover the seat map's semantics, every loading, empty and error state, and
the whole booking from search to a ticket that survives a restart. The same
flow runs on a small phone, with large text, in landscape and on a tablet, and
fails on any layout overflow.

## Known limits

- A seat is sold for the train's whole run, even if you travel only part of it.
- All stations are in one time zone (WIB, UTC+7).
- Seats taken by "other customers" come from a hash of the train, date and seat.

## Credits

[Roboto and Roboto Condensed](assets/fonts/LICENSE.txt) by Google, Apache
License 2.0. Icons are Material Icons. The landscape, train, seats and app icon
are drawn in code for this project.
