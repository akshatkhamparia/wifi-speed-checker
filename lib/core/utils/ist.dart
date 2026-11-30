/// India Standard Time helpers. All time-of-day logic uses IST so charts are
/// consistent regardless of the device time zone.
const istOffset = Duration(hours: 5, minutes: 30);

/// Wall-clock IST for a moment in time. The returned value is a UTC DateTime
/// whose fields read as IST — use only for display and bucketing.
DateTime toIst(DateTime moment) => moment.toUtc().add(istOffset);

/// Converts IST wall-clock fields back to the real UTC instant.
DateTime istToUtc(int year, int month, int day, [int hour = 0, int minute = 0]) =>
    DateTime.utc(year, month, day, hour, minute).subtract(istOffset);
