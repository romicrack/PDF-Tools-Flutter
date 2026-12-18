import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_toolkit/data/models/job.dart';

void main() {
  test('JobRecord map round trip', () {
    final job = JobRecord(
      type: 'merge',
      status: 'done',
      inputPaths: const ['a.pdf'],
      outputPaths: const ['b.pdf'],
      options: const {'mode': 'merge'},
      createdAt: DateTime.parse('2026-01-01T00:00:00.000'),
    );
    final map = job.toMap();
    final back = JobRecord.fromMap(map);
    expect(back.type, 'merge');
    expect(back.status, 'done');
    expect(back.inputPaths, ['a.pdf']);
    expect(back.outputPaths, ['b.pdf']);
    expect(back.options['mode'], 'merge');
  });
}
