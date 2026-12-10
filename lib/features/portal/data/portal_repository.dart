import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Student {
  Student({
    required this.id,
    required this.name,
    required this.className,
    required this.parentCode,
    this.status = 'Active',
    this.fees = 'Pending',
  });

  final String id;
  final String name;
  final String className;
  String parentCode;
  String status;
  String fees;

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'className': className,
        'parentCode': parentCode,
        'status': status,
        'fees': fees,
      };

  factory Student.fromJson(Map<String, dynamic> json) => Student(
        id: json['id'] as String,
        name: json['name'] as String,
        className: json['className'] as String,
        parentCode: json['parentCode'] as String,
        status: json['status'] as String,
        fees: json['fees'] as String,
      );
}

class Teacher {
  Teacher({
    required this.name,
    required this.role,
    required this.email,
    this.status = 'Present',
  });

  final String name;
  final String role;
  final String email;
  String status;

  Map<String, Object?> toJson() => {
        'name': name,
        'role': role,
        'email': email,
        'status': status,
      };

  factory Teacher.fromJson(Map<String, dynamic> json) => Teacher(
        name: json['name'] as String,
        role: json['role'] as String,
        email: json['email'] as String,
        status: json['status'] as String,
      );
}

class SubjectAssignment {
  SubjectAssignment({
    required this.className,
    required this.subject,
    required this.studentCount,
  });

  final String className;
  final String subject;
  final int studentCount;

  Map<String, Object?> toJson() => {
        'className': className,
        'subject': subject,
        'studentCount': studentCount,
      };

  factory SubjectAssignment.fromJson(Map<String, dynamic> json) =>
      SubjectAssignment(
        className: json['className'] as String,
        subject: json['subject'] as String,
        studentCount: json['studentCount'] as int,
      );
}

class SubjectResult {
  SubjectResult({
    required this.studentId,
    required this.studentName,
    required this.className,
    required this.subject,
    required this.ca1,
    required this.ca2,
    required this.exam,
    required this.postedBy,
    required this.postedAt,
  });

  final String studentId;
  final String studentName;
  final String className;
  final String subject;
  int ca1;
  int ca2;
  int exam;
  String postedBy;
  DateTime postedAt;

  int get total => ca1 + ca2 + exam;
  String get grade {
    final score = total;
    if (score >= 70) return 'A';
    if (score >= 60) return 'B';
    if (score >= 50) return 'C';
    if (score >= 45) return 'D';
    return 'F';
  }

  Map<String, Object?> toJson() => {
        'studentId': studentId,
        'studentName': studentName,
        'className': className,
        'subject': subject,
        'ca1': ca1,
        'ca2': ca2,
        'exam': exam,
        'postedBy': postedBy,
        'postedAt': postedAt.toIso8601String(),
      };

  factory SubjectResult.fromJson(Map<String, dynamic> json) => SubjectResult(
        studentId: json['studentId'] as String,
        studentName: json['studentName'] as String,
        className: json['className'] as String,
        subject: json['subject'] as String,
        ca1: json['ca1'] as int,
        ca2: json['ca2'] as int,
        exam: json['exam'] as int,
        postedBy: json['postedBy'] as String,
        postedAt: DateTime.parse(json['postedAt'] as String),
      );
}

class StudentScore {
  const StudentScore({
    required this.studentId,
    required this.ca1,
    required this.ca2,
    required this.exam,
  });

  final String studentId;
  final int ca1;
  final int ca2;
  final int exam;
}

class HomeworkAssignment {
  HomeworkAssignment({
    required this.id,
    required this.className,
    required this.subject,
    required this.title,
    required this.dueDate,
    Map<String, bool> submissions = const {},
  }) : submissions = Map<String, bool>.from(submissions);

  final String id;
  final String className;
  final String subject;
  final String title;
  final String dueDate;
  final Map<String, bool> submissions;

  bool isSubmittedBy(String studentId) => submissions[studentId] ?? false;

  Map<String, Object?> toJson() => {
        'id': id,
        'className': className,
        'subject': subject,
        'title': title,
        'dueDate': dueDate,
        'submissions': submissions,
      };

  factory HomeworkAssignment.fromJson(Map<String, dynamic> json) =>
      HomeworkAssignment(
        id: json['id'] as String,
        className: json['className'] as String,
        subject: json['subject'] as String,
        title: json['title'] as String,
        dueDate: json['dueDate'] as String,
        submissions: Map<String, bool>.from(json['submissions'] as Map),
      );
}

class PortalRepository extends ChangeNotifier {
  PortalRepository._internal();

  static const _storageKey = 'lavasaas.portalRepository.v1';
  static final PortalRepository instance = PortalRepository._internal();
  SharedPreferences? _preferences;
  Future<void> _pendingWrite = Future<void>.value();

  Future<void> initialize() async {
    _preferences = await SharedPreferences.getInstance();
    final storedData = _preferences!.getString(_storageKey);
    if (storedData == null) return;

    final decoded = jsonDecode(storedData);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Saved portal data is not a JSON object.');
    }

    students
      ..clear()
      ..addAll(_readList(decoded, 'students', Student.fromJson));
    teachers
      ..clear()
      ..addAll(_readList(decoded, 'teachers', Teacher.fromJson));
    classAssignments
      ..clear()
      ..addAll(
          _readList(decoded, 'classAssignments', SubjectAssignment.fromJson));
    results
      ..clear()
      ..addAll(_readList(decoded, 'results', SubjectResult.fromJson));
    assignments
      ..clear()
      ..addAll(_readList(decoded, 'assignments', HomeworkAssignment.fromJson));
    notifyListeners();
  }

  List<T> _readList<T>(
    Map<String, dynamic> data,
    String key,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    final value = data[key];
    if (value is! List) {
      throw FormatException('Saved portal data has no valid "$key" list.');
    }
    return value.map((item) {
      if (item is! Map) {
        throw FormatException(
            'Saved portal data contains an invalid "$key" item.');
      }
      return fromJson(Map<String, dynamic>.from(item));
    }).toList();
  }

  void _save() {
    final preferences = _preferences;
    if (preferences == null) return;

    final snapshot = jsonEncode({
      'students': students.map((student) => student.toJson()).toList(),
      'teachers': teachers.map((teacher) => teacher.toJson()).toList(),
      'classAssignments':
          classAssignments.map((assignment) => assignment.toJson()).toList(),
      'results': results.map((result) => result.toJson()).toList(),
      'assignments':
          assignments.map((assignment) => assignment.toJson()).toList(),
    });

    _pendingWrite = _pendingWrite.then<void>((_) async {
      if (!await preferences.setString(_storageKey, snapshot)) {
        throw StateError('Browser storage rejected portal data.');
      }
    }).catchError((Object error, StackTrace stackTrace) {
      FlutterError.reportError(FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'portal repository',
        context: ErrorDescription('while saving shared portal data'),
      ));
    });
  }

  final List<Student> students = [
    Student(
      id: 'LAVA-9842',
      name: 'Adebayo Samuel',
      className: 'Primary 4A',
      parentCode: 'PAR-9842',
      status: 'Present',
      fees: 'Paid',
    ),
    Student(
      id: 'LAVA-9843',
      name: 'Chinedu Okeke',
      className: 'Primary 4A',
      parentCode: 'PAR-9843',
      status: 'Present',
      fees: 'Pending',
    ),
    Student(
      id: 'LAVA-9844',
      name: 'Fatima Bello',
      className: 'Primary 5B',
      parentCode: 'PAR-9844',
      status: 'Present',
      fees: 'Paid',
    ),
    Student(
      id: 'LAVA-9845',
      name: 'Grace Danjuma',
      className: 'JSS 1 Green',
      parentCode: 'PAR-9845',
      status: 'Present',
      fees: 'Partial',
    ),
  ];

  final List<Teacher> teachers = [
    Teacher(
      name: 'Mr. John Doe',
      role: 'Class Teacher (Primary 4A)',
      email: 'john@school.com',
      status: 'Present',
    ),
    Teacher(
      name: 'Mrs. Sarah Smith',
      role: 'Subject Teacher (Mathematics)',
      email: 'sarah@school.com',
      status: 'Present',
    ),
    Teacher(
      name: 'Mr. Emmanuel Vance',
      role: 'HOD Science Department',
      email: 'emmanuel@school.com',
      status: 'On Leave',
    ),
  ];

  final List<SubjectAssignment> classAssignments = [
    SubjectAssignment(
        className: 'Primary 4A', subject: 'Mathematics', studentCount: 32),
    SubjectAssignment(
        className: 'Primary 5B', subject: 'Mathematics', studentCount: 28),
    SubjectAssignment(
        className: 'JSS 1A', subject: 'Mathematics', studentCount: 35),
    SubjectAssignment(
        className: 'JSS 2C', subject: 'Mathematics', studentCount: 30),
  ];

  final List<SubjectResult> results = [
    SubjectResult(
      studentId: 'LAVA-9842',
      studentName: 'Adebayo Samuel',
      className: 'Primary 4A',
      subject: 'Mathematics',
      ca1: 18,
      ca2: 17,
      exam: 50,
      postedBy: 'Mrs. Sarah Smith',
      postedAt: DateTime.now().subtract(const Duration(days: 2)),
    ),
    SubjectResult(
      studentId: 'LAVA-9843',
      studentName: 'Chinedu Okeke',
      className: 'Primary 4A',
      subject: 'Mathematics',
      ca1: 19,
      ca2: 20,
      exam: 53,
      postedBy: 'Mrs. Sarah Smith',
      postedAt: DateTime.now().subtract(const Duration(days: 1)),
    ),
  ];

  final List<HomeworkAssignment> assignments = [
    HomeworkAssignment(
      id: 'ASSIGN-1',
      className: 'Primary 4A',
      subject: 'Mathematics',
      title: 'Exercise 4B: Quadratic Equations',
      dueDate: 'Tomorrow, 5:00 PM',
    ),
    HomeworkAssignment(
      id: 'ASSIGN-2',
      className: 'Primary 4A',
      subject: 'English Language',
      title: 'Essay on "My Summer Holiday"',
      dueDate: '28th July',
      submissions: {'LAVA-9842': true},
    ),
    HomeworkAssignment(
      id: 'ASSIGN-3',
      className: 'Primary 4A',
      subject: 'Basic Science',
      title: 'Living and Non-Living Things Worksheet',
      dueDate: '30th July',
    ),
  ];

  Student? getStudentById(String studentId) {
    for (final student in students) {
      if (student.id == studentId) return student;
    }
    return null;
  }

  Student? getStudentByParentCode(String parentCode) {
    for (final student in students) {
      if (student.parentCode == parentCode) return student;
    }
    return null;
  }

  List<Student> getStudentsForClass(String className) {
    return students.where((student) => student.className == className).toList();
  }

  List<HomeworkAssignment> getAssignmentsForStudent(String studentId) {
    final student = getStudentById(studentId);
    if (student == null) return [];
    return assignments
        .where((assignment) => assignment.className == student.className)
        .toList();
  }

  void addAssignment({
    required String className,
    required String subject,
    required String title,
    required String dueDate,
  }) {
    if (getStudentsForClass(className).isEmpty ||
        subject.trim().isEmpty ||
        title.trim().isEmpty ||
        dueDate.trim().isEmpty) {
      throw ArgumentError(
          'A class with students, subject, title, and due date are required.');
    }
    assignments.add(HomeworkAssignment(
      id: 'ASSIGN-${DateTime.now().microsecondsSinceEpoch}',
      className: className,
      subject: subject.trim(),
      title: title.trim(),
      dueDate: dueDate.trim(),
    ));
    _save();
    notifyListeners();
  }

  void submitAssignment(String studentId, String assignmentId) {
    final student = getStudentById(studentId);
    if (student == null) {
      throw ArgumentError.value(studentId, 'studentId', 'Student not found.');
    }
    HomeworkAssignment? assignment;
    for (final item in assignments) {
      if (item.id == assignmentId) {
        assignment = item;
        break;
      }
    }
    if (assignment == null || assignment.className != student.className) {
      throw ArgumentError.value(
          assignmentId, 'assignmentId', 'Assignment not found for this class.');
    }
    if (assignment.isSubmittedBy(studentId)) return;
    assignment.submissions[studentId] = true;
    _save();
    notifyListeners();
  }

  List<SubjectResult> getResultsForStudent(String studentId) {
    return results.where((result) => result.studentId == studentId).toList();
  }

  List<SubjectResult> getResultsForParent(String parentCode) {
    final student = getStudentByParentCode(parentCode);
    if (student == null) return [];
    return getResultsForStudent(student.id);
  }

  SubjectResult? getLatestResultForStudent(String studentId) {
    final resultsForStudent = getResultsForStudent(studentId);
    if (resultsForStudent.isEmpty) return null;
    return resultsForStudent.reduce(
      (latest, result) =>
          result.postedAt.isAfter(latest.postedAt) ? result : latest,
    );
  }

  SubjectResult? getLatestResultForParent(String parentCode) {
    final student = getStudentByParentCode(parentCode);
    if (student == null) return null;
    return getLatestResultForStudent(student.id);
  }

  List<SubjectResult> getResultsForClass(String className, String subject) {
    return results
        .where((result) =>
            result.className == className && result.subject == subject)
        .toList();
  }

  bool hasResultsForClass(String className, String subject) {
    return getResultsForClass(className, subject).isNotEmpty;
  }

  void addStudent(String name, String className) {
    final cleanName = name.trim();
    final cleanClassName = className.trim();
    if (cleanName.isEmpty || cleanClassName.isEmpty) {
      throw ArgumentError('Student name and class are required.');
    }
    final existingNumbers = students
        .map((student) => int.tryParse(student.id.replaceFirst('LAVA-', '')))
        .whereType<int>();
    final index = existingNumbers.isEmpty
        ? 9842
        : existingNumbers.reduce((a, b) => a > b ? a : b) + 1;
    students.add(Student(
      id: 'LAVA-$index',
      name: cleanName,
      className: cleanClassName,
      parentCode: 'PAR-$index',
      status: 'Absent',
      fees: 'Pending',
    ));
    if (!classAssignments.any((assignment) =>
        assignment.className == cleanClassName &&
        assignment.subject == 'Mathematics')) {
      classAssignments.add(SubjectAssignment(
        className: cleanClassName,
        subject: 'Mathematics',
        studentCount: getStudentsForClass(cleanClassName).length,
      ));
    }
    _save();
    notifyListeners();
  }

  void addTeacher(String name, String role, String email) {
    final cleanName = name.trim();
    final cleanRole = role.trim();
    final cleanEmail = email.trim();
    if (cleanName.isEmpty ||
        cleanRole.isEmpty ||
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(cleanEmail)) {
      throw ArgumentError(
          'Teacher name, role, and a valid email address are required.');
    }
    teachers.add(Teacher(
        name: cleanName,
        role: cleanRole,
        email: cleanEmail,
        status: 'Present'));
    _save();
    notifyListeners();
  }

  void postSubjectResults(
    String studentId,
    String className,
    String subject,
    int ca1,
    int ca2,
    int exam,
    String postedBy,
  ) {
    postSubjectResultsForClass(
      className,
      subject,
      [
        StudentScore(
          studentId: studentId,
          ca1: ca1,
          ca2: ca2,
          exam: exam,
        ),
      ],
      postedBy,
    );
  }

  void postSubjectResultsForClass(
    String className,
    String subject,
    List<StudentScore> scores,
    String postedBy,
  ) {
    if (subject.trim().isEmpty || postedBy.trim().isEmpty) {
      throw ArgumentError('Subject and teacher name are required.');
    }
    if (scores.isEmpty) {
      throw ArgumentError('At least one student score is required.');
    }

    final seenStudentIds = <String>{};
    for (final score in scores) {
      final student = getStudentById(score.studentId);
      if (student == null || student.className != className) {
        throw ArgumentError(
            'Student ${score.studentId} does not belong to $className.');
      }
      if (!seenStudentIds.add(score.studentId)) {
        throw ArgumentError('Duplicate score entry for ${score.studentId}.');
      }
      if (score.ca1 < 0 ||
          score.ca1 > 20 ||
          score.ca2 < 0 ||
          score.ca2 > 20 ||
          score.exam < 0 ||
          score.exam > 60) {
        throw ArgumentError(
            'Scores must be within the allowed CA and exam ranges.');
      }
    }

    for (final score in scores) {
      final student = getStudentById(score.studentId)!;
      final existing = results.indexWhere((result) =>
          result.studentId == score.studentId &&
          result.className == className &&
          result.subject == subject);

      if (existing >= 0) {
        final previous = results[existing];
        previous.ca1 = score.ca1;
        previous.ca2 = score.ca2;
        previous.exam = score.exam;
        previous.postedBy = postedBy;
        previous.postedAt = DateTime.now();
      } else {
        results.add(SubjectResult(
          studentId: student.id,
          studentName: student.name,
          className: className,
          subject: subject,
          ca1: score.ca1,
          ca2: score.ca2,
          exam: score.exam,
          postedBy: postedBy,
          postedAt: DateTime.now(),
        ));
      }
    }

    _save();
    notifyListeners();
  }

  void updateAttendance(String studentId, String status) {
    final student = getStudentById(studentId);
    if (student == null) {
      throw ArgumentError.value(studentId, 'studentId', 'Student not found.');
    }
    if (!{'Present', 'Absent', 'Late'}.contains(status)) {
      throw ArgumentError.value(status, 'status', 'Invalid attendance status.');
    }
    student.status = status;
    _save();
    notifyListeners();
  }

  void updateAttendanceForClass(String className, String status) {
    if (!{'Present', 'Absent', 'Late'}.contains(status)) {
      throw ArgumentError.value(status, 'status', 'Invalid attendance status.');
    }
    final classStudents = getStudentsForClass(className);
    if (classStudents.isEmpty) {
      throw ArgumentError.value(
          className, 'className', 'No students found for this class.');
    }
    for (final student in classStudents) {
      student.status = status;
    }
    _save();
    notifyListeners();
  }

  void updateStudentFees(String studentId, String fees) {
    final student = getStudentById(studentId);
    if (student == null) {
      throw ArgumentError.value(studentId, 'studentId', 'Student not found.');
    }
    if (!{'Paid', 'Pending', 'Partial'}.contains(fees)) {
      throw ArgumentError.value(fees, 'fees', 'Invalid fee status.');
    }
    student.fees = fees;
    _save();
    notifyListeners();
  }

  void updateTeacherStatus(String email, String status) {
    Teacher? teacher;
    for (final item in teachers) {
      if (item.email == email) {
        teacher = item;
        break;
      }
    }
    if (teacher == null) {
      throw ArgumentError.value(email, 'email', 'Teacher not found.');
    }
    if (!{'Present', 'On Leave'}.contains(status)) {
      throw ArgumentError.value(status, 'status', 'Invalid staff status.');
    }
    teacher.status = status;
    _save();
    notifyListeners();
  }
}
