/// A completed widget suite is necessary but not sufficient: native boundary
/// violations caught by application code must also make the device run fail.
void validateEng27Report(Map<String, dynamic>? data) {
  final report = data?['eng27'];
  if (report is! Map ||
      report['syntheticOnly'] != true ||
      report['outerBoundaryCalls'] is! int ||
      report['outerBoundaryCalls'] != 0 ||
      report['widgetFailures'] is! int ||
      report['widgetFailures'] != 0 ||
      report['widgetResults'] is! int ||
      report['widgetResults'] != 5) {
    throw StateError('ENG-27 device safety evidence is incomplete or failed');
  }
}
