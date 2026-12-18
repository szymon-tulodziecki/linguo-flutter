import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'performance.dart' as performance;
import 'layout.dart' as layout;
import 'reader_flow.dart' as reader_flow;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  group('layout', layout.main);
  group('reader flow', reader_flow.main);
  group('performance', performance.main);
}
