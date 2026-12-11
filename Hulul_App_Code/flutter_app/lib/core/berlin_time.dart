import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Office times are German times (Leipzig). Bookings are kept as Berlin
/// wall-clock times on the phone and sent to the server as exact moments,
/// so a client abroad or a phone in another zone still books 10:00 Leipzig.

bool _ready = false;
tz.Location get _berlin {
  if (!_ready) {
    tzdata.initializeTimeZones();
    _ready = true;
  }
  return tz.getLocation('Europe/Berlin');
}

/// The Berlin wall-clock time of [moment] (no zone attached).
DateTime toBerlinWall(DateTime moment) {
  final b = tz.TZDateTime.from(moment.toUtc(), _berlin);
  return DateTime(b.year, b.month, b.day, b.hour, b.minute, b.second);
}

/// Now in Leipzig.
DateTime berlinNow() => toBerlinWall(DateTime.now());

/// The exact moment (UTC) of a Berlin wall-clock time, for the server.
DateTime berlinWallToUtc(DateTime wall) => tz.TZDateTime(
        _berlin, wall.year, wall.month, wall.day, wall.hour, wall.minute, wall.second)
    .toUtc();
