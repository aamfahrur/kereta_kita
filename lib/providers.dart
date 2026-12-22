import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/format.dart';
import 'data/asset_schedule_repository.dart';
import 'data/key_value_store.dart';
import 'data/local_booking_repository.dart';
import 'data/simulated_network.dart';
import 'domain/booking.dart';
import 'domain/booking_draft.dart';
import 'domain/coach.dart';
import 'domain/repositories.dart';
import 'domain/results_filter.dart';
import 'domain/schedule.dart';
import 'domain/seat_ref.dart';

// ---------------------------------------------------------------------------
// Infrastructure. Swap a repository here to move from JSON to a real API.
// ---------------------------------------------------------------------------

final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final keyValueStoreProvider = Provider<KeyValueStore>(
  (ref) => PreferencesStore(),
);

final _networkProvider = Provider(
  (ref) => SimulatedNetwork(() => ref.read(networkModeProvider)),
);

final _localBookingsProvider = Provider(
  (ref) => LocalBookingRepository(
    store: ref.watch(keyValueStoreProvider),
    network: ref.watch(_networkProvider),
    clock: ref.watch(clockProvider),
  ),
);

final bookingRepositoryProvider = Provider<BookingRepository>(
  (ref) => ref.watch(_localBookingsProvider),
);

final scheduleRepositoryProvider = Provider<ScheduleRepository>(
  (ref) => AssetScheduleRepository(
    bundle: rootBundle,
    network: ref.watch(_networkProvider),
    clock: ref.watch(clockProvider),
    takenSeats: ref.watch(_localBookingsProvider).takenSeats,
  ),
);

// ---------------------------------------------------------------------------
// Settings
// ---------------------------------------------------------------------------

final networkModeProvider = NotifierProvider<NetworkModeNotifier, NetworkMode>(
  NetworkModeNotifier.new,
);

class NetworkModeNotifier extends Notifier<NetworkMode> {
  @override
  NetworkMode build() => NetworkMode.normal;

  void set(NetworkMode mode) => state = mode;
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

class ThemeModeNotifier extends Notifier<ThemeMode> {
  static const _key = 'theme_mode';

  @override
  ThemeMode build() {
    _restore();
    return ThemeMode.system;
  }

  Future<void> _restore() async {
    final saved = await ref.read(keyValueStoreProvider).read(_key);
    final mode = ThemeMode.values.asNameMap()[saved];
    if (ref.mounted && mode != null) state = mode;
  }

  void set(ThemeMode mode) {
    state = mode;
    ref.read(keyValueStoreProvider).write(_key, mode.name);
  }
}

// ---------------------------------------------------------------------------
// Search
// ---------------------------------------------------------------------------

const maxPassengers = 4;
const bookableDays = 30;

/// What the search form holds. A record, so equal searches share one request.
typedef SearchQuery = ({String from, String to, DateTime date, int passengers});

final searchProvider = NotifierProvider<SearchNotifier, SearchQuery>(
  SearchNotifier.new,
);

class SearchNotifier extends Notifier<SearchQuery> {
  @override
  SearchQuery build() => (
    from: 'GMR',
    to: 'YK',
    // Tomorrow: late in the evening most of today's trains have already left.
    date: wibDate(ref.watch(clockProvider)()).add(const Duration(days: 1)),
    passengers: 1,
  );

  void swap() => _set(from: state.to, to: state.from);
  void setDate(DateTime date) => _set(date: date);
  void setPassengers(int count) =>
      _set(passengers: count.clamp(1, maxPassengers));

  /// Picking the station used on the other side swaps the two, so the form
  /// can never ask for a trip from a station to itself.
  void setFrom(String code) => code == state.to ? swap() : _set(from: code);
  void setTo(String code) => code == state.from ? swap() : _set(to: code);

  void _set({String? from, String? to, DateTime? date, int? passengers}) =>
      state = (
        from: from ?? state.from,
        to: to ?? state.to,
        date: date ?? state.date,
        passengers: passengers ?? state.passengers,
      );
}

final stationsProvider = FutureProvider<List<Station>>(
  (ref) => ref.watch(scheduleRepositoryProvider).stations(),
);

final schedulesProvider = FutureProvider.autoDispose
    .family<List<Schedule>, SearchQuery>(
      (ref, query) => ref
          .watch(scheduleRepositoryProvider)
          .search(from: query.from, to: query.to, date: query.date),
    );

final resultsFilterProvider =
    NotifierProvider.autoDispose<ResultsFilterNotifier, ResultsFilter>(
      ResultsFilterNotifier.new,
    );

class ResultsFilterNotifier extends Notifier<ResultsFilter> {
  @override
  ResultsFilter build() => const ResultsFilter();

  void set(ResultsFilter filter) => state = filter;
  void reset() => state = ResultsFilter(sort: state.sort);
}

// ---------------------------------------------------------------------------
// Booking
// ---------------------------------------------------------------------------

final seatMapProvider = FutureProvider.autoDispose
    .family<List<Coach>, Schedule>(
      (ref, schedule) =>
          ref.watch(scheduleRepositoryProvider).seatMap(schedule),
    );

/// Null until a schedule is chosen. It is kept after payment, because the
/// booking screens still build while they animate away.
final bookingDraftProvider =
    NotifierProvider<BookingDraftNotifier, BookingDraft?>(
      BookingDraftNotifier.new,
    );

class BookingDraftNotifier extends Notifier<BookingDraft?> {
  @override
  BookingDraft? build() => null;

  void start(Schedule schedule, int passengers) =>
      state = BookingDraft(schedule: schedule, passengerCount: passengers);
  void tapSeat(SeatRef seat) => state = state!.tapSeat(seat);
  void activate(int passenger) => state = state!.activate(passenger);
  void release(List<SeatRef> seats) => state = state!.release(seats);
  void setPassengers(List<Passenger> passengers) =>
      state = state!.withPassengers(passengers);
}

final bookingsProvider = AsyncNotifierProvider<BookingsNotifier, List<Booking>>(
  BookingsNotifier.new,
);

class BookingsNotifier extends AsyncNotifier<List<Booking>> {
  @override
  Future<List<Booking>> build() => ref.watch(bookingRepositoryProvider).all();

  Future<void> delete(String code) async {
    await ref.read(bookingRepositoryProvider).delete(code);
    ref.invalidateSelf();
  }
}

final paymentProvider =
    AsyncNotifierProvider.autoDispose<PaymentNotifier, Booking?>(
      PaymentNotifier.new,
    );

/// Runs the simulated payment. The state is the payment's progress: loading,
/// failed, or done with a booking.
class PaymentNotifier extends AsyncNotifier<Booking?> {
  @override
  Booking? build() => null;

  Future<void> pay(String method) async {
    if (state.isLoading) return; // A second tap must not book twice.
    final draft = ref.read(bookingDraftProvider)!;
    final repository = ref.read(bookingRepositoryProvider);
    final link = ref.keepAlive();
    state = const AsyncLoading();
    final result = await AsyncValue.guard(
      () => repository.book(
        BookingRequest(
          schedule: draft.schedule,
          passengers: draft.passengers,
          seats: draft.seats.cast<SeatRef>(),
          paymentMethod: method,
        ),
      ),
    );
    link.close();
    if (!ref.mounted) return;
    if (result.hasValue) ref.invalidate(bookingsProvider);
    state = result;
  }
}
