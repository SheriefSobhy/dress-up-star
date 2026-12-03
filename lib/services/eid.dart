import 'package:hijri/hijri_calendar.dart';

/// The two Eids.
enum Eid { fitr, adha }

/// How many days each Eid is celebrated (the Hijri calendar is calculated,
/// and the moon can be seen a day later in some places, so the days after
/// the first are Eid days too).
const int eidDaysCount = 3;

/// Which Eid [day] is in, or null on every other day.
///
/// Eid al-Fitr starts on 1 Shawwal; Eid al-Adha on 10 Dhu al-Hijjah. The
/// date comes from the `hijri` package (the Umm al-Qura calendar), which
/// works offline.
Eid? eidOn(DateTime day) {
  final hijri = HijriCalendar.fromDate(day);
  if (hijri.hMonth == 10 && hijri.hDay <= eidDaysCount) return Eid.fitr;
  if (hijri.hMonth == 12 &&
      hijri.hDay >= 10 &&
      hijri.hDay < 10 + eidDaysCount) {
    return Eid.adha;
  }
  return null;
}
