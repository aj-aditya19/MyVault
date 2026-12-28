import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/myapp.dart';

void main() {
  test('MyApp ban jata hai', () {
    expect(const MyApp(), isA<StatefulWidget>());
  });
}
