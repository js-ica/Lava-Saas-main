import 'package:flutter_test/flutter_test.dart';
import 'package:lavasaas/features/portal/data/portal_repository.dart';

void main() {
  final repository = PortalRepository.instance;

  test('attendance changes are shared and notify portal listeners', () {
    final student = repository.getStudentById('LAVA-9842')!;
    final originalStatus = student.status;
    var notified = false;
    void listener() => notified = true;

    repository.addListener(listener);
    repository.updateAttendance(student.id, 'Late');

    expect(student.status, 'Late');
    expect(notified, isTrue);

    repository.updateAttendance(student.id, originalStatus);
    repository.removeListener(listener);
  });

  test('score batches validate before changing any shared results', () {
    final originalCount = repository.results.length;
    final originalTotal =
        repository.getResultsForStudent('LAVA-9842').single.total;

    expect(
      () => repository.postSubjectResultsForClass(
        'Primary 4A',
        'Mathematics',
        const [
          StudentScore(studentId: 'LAVA-9842', ca1: 20, ca2: 20, exam: 60),
          StudentScore(studentId: 'UNKNOWN', ca1: 20, ca2: 20, exam: 60),
        ],
        'Test Teacher',
      ),
      throwsArgumentError,
    );

    expect(repository.results, hasLength(originalCount));
    expect(
      repository.getResultsForStudent('LAVA-9842').single.total,
      originalTotal,
    );
  });

  test('posted results are available to both student and parent portals', () {
    final result = repository.getResultsForStudent('LAVA-9842').single;
    final originalScores = [result.ca1, result.ca2, result.exam];
    final originalPoster = result.postedBy;

    repository.postSubjectResults(
      'LAVA-9842',
      'Primary 4A',
      'Mathematics',
      15,
      16,
      45,
      'Test Teacher',
    );

    expect(repository.getResultsForStudent('LAVA-9842').single.total, 76);
    expect(repository.getResultsForParent('PAR-9842').single.total, 76);

    repository.postSubjectResults(
      'LAVA-9842',
      'Primary 4A',
      'Mathematics',
      originalScores[0],
      originalScores[1],
      originalScores[2],
      originalPoster,
    );
  });
}
