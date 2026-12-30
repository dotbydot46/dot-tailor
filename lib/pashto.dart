import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';

// Flutter includes Pashto Material controls but lacks a Cupertino delegate.
class PashtoDelegate extends LocalizationsDelegate<CupertinoLocalizations> {
  const PashtoDelegate();
  @override
  bool isSupported(Locale locale) => locale.languageCode == 'ps';
  @override
  Future<CupertinoLocalizations> load(Locale locale) =>
      SynchronousFuture<CupertinoLocalizations>(const _PashtoControls());
  @override
  bool shouldReload(PashtoDelegate old) => false;
}

class _PashtoControls extends DefaultCupertinoLocalizations {
  const _PashtoControls();
  @override
  String get cutButtonLabel => 'پرې کول';
  @override
  String get copyButtonLabel => 'کاپي کول';
  @override
  String get pasteButtonLabel => 'نښلول';
  @override
  String get clearButtonLabel => 'پاکول';
  @override
  String get selectAllButtonLabel => 'ټول ټاکل';
  @override
  String get lookUpButtonLabel => 'لټول';
  @override
  String get searchWebButtonLabel => 'پر انټرنېټ لټول';
  @override
  String get shareButtonLabel => 'شریکول';
  @override
  String get cancelButtonLabel => 'لغوه کول';
  @override
  String get backButtonLabel => 'شاته';
}
