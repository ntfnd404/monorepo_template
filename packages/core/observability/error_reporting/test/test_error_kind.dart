import 'package:error_reporting_api/error_reporting_api.dart';

enum const TestErrorKind(
  @override final String value,
  @override final String code,
  @override final String label,
) implements ErrorReportKind {
  invalidResponse('invalid_response', 'TEST-RESPONSE-001', 'Invalid response'),
  unavailable('unavailable', 'TEST-UNAVAILABLE-001', 'Unavailable'),
  invalidConfiguration('invalid_configuration', 'TEST-CONFIG-001', 'Invalid configuration'),
  unexpected('unexpected', 'TEST-UNEXPECTED-001', 'Unexpected'),
}
