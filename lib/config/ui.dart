import 'package:flutter/foundation.dart';

typedef Settings = ({bool? dark, bool speedRun});

class SettingsController extends ValueNotifier<Settings> {
  SettingsController(super.value);

  void cycleTheme() {
    final next = switch (value.dark) {
      null => true,
      true => false,
      false => null,
    };
    value = (dark: next, speedRun: value.speedRun);
  }

  void setSpeedRun(bool enabled) {
    value = (dark: value.dark, speedRun: enabled);
  }
}
