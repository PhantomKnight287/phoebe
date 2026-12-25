import 'dart:ui' show PlatformDispatcher;

import 'package:material_ui/material_ui.dart';

import '../../domain/time.dart';

/// The app is in English; these are the ways of writing dates it can follow.
/// The first is for regions not listed.
const List<Locale> phoebeLocales = <Locale>[
  Locale('en', 'GB'),
  Locale('en', 'IN'),
  Locale('en', 'US'),
  Locale('en', 'AU'),
  Locale('en', 'CA'),
  Locale('en', 'IE'),
  Locale('en', 'NZ'),
  Locale('en', 'SG'),
  Locale('en', 'ZA'),
];

/// Makes every date and time below follow the phone: its 12- or 24-hour
/// setting, and day or month first by its region.
class DeviceClock extends StatefulWidget {
  const DeviceClock({super.key, required this.child});
  final Widget child;

  @override
  State<DeviceClock> createState() => _DeviceClockState();
}

class _DeviceClockState extends State<DeviceClock> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeLocales(List<Locale>? locales) => setState(() {});

  /// Flutter does not announce a changed 12/24-hour setting on its own, so
  /// it is read again whenever the app comes back.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) setState(() {});
  }

  static void _rebuild(Element e) {
    e.markNeedsBuild();
    e.visitChildren(_rebuild);
  }

  @override
  Widget build(BuildContext context) {
    final PlatformDispatcher device = View.of(context).platformDispatcher;
    final ClockStyle now = ClockStyle.of(
      use24Hour: device.alwaysUse24HourFormat,
      region: device.locale.countryCode,
    );
    if (now != ClockStyle.current) {
      ClockStyle.current = now;
      // The labels are plain functions, so screens already showing would
      // keep the old format until something else redrew them.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) (this.context as Element).visitChildren(_rebuild);
      });
    }
    // For Flutter's own time picker.
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: now.use24Hour),
      child: widget.child,
    );
  }
}
