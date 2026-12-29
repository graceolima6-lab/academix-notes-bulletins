/// Objets échangés avec l'API. Chaque `fromJson` transforme le JSON reçu.
library;

typedef Json = Map<String, dynamic>;

double? _double(dynamic value) => (value as num?)?.toDouble();

enum UserRole {
  admin('Administrateur'),
  teacher('Enseignant'),
  student('Étudiant');

  const UserRole(this.label);
  final String label;
}

class AppUser {
  const AppUser({
    required this.name,
    required this.email,
    required this.role,
    this.studentId,
  });

  final String name;
  final String email;
  final UserRole role;
  final int? studentId;

  factory AppUser.fromJson(Json json) => AppUser(
        name: json['name'] as String,
        email: json['email'] as String,
        role: UserRole.values.byName(json['role'] as String),
        studentId: json['student_id'] as int?,
      );
}

/// Compte de connexion, tel que l'administrateur le gère.
class Account {
  const Account({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.studentId,
    this.teacherId,
  });

  final int id;
  final String name;
  final String email;
  final UserRole role;
  final int? studentId;
  final int? teacherId;

  factory Account.fromJson(Json json) => Account(
        id: json['id'] as int,
        name: json['name'] as String,
        email: json['email'] as String,
        role: UserRole.values.byName(json['role'] as String),
        studentId: json['student_id'] as int?,
        teacherId: json['teacher_id'] as int?,
      );
}

class Student {
  const Student({
    required this.id,
    required this.matricule,
    required this.fullName,
    required this.promotion,
    this.email,
  });

  final int id;
  final String matricule;
  final String fullName;
  final String promotion;
  final String? email;

  factory Student.fromJson(Json json) => Student(
        id: json['id'] as int,
        matricule: json['matricule'] as String,
        fullName: json['full_name'] as String,
        promotion: json['promotion'] as String,
        email: json['email'] as String?,
      );
}

class Teacher {
  const Teacher({
    required this.id,
    required this.fullName,
    required this.specialty,
    this.phone,
  });

  final int id;
  final String fullName;
  final String specialty;
  final String? phone;

  factory Teacher.fromJson(Json json) => Teacher(
        id: json['id'] as int,
        fullName: json['full_name'] as String,
        specialty: json['specialty'] as String,
        phone: json['phone'] as String?,
      );
}

class Course {
  const Course({
    required this.id,
    required this.code,
    required this.title,
    required this.promotion,
    required this.credits,
    required this.ccWeight,
    required this.examWeight,
    this.teacherId,
    this.teacherName,
  });

  final int id;
  final String code;
  final String title;
  final String promotion;
  final int credits;
  final double ccWeight;
  final double examWeight;
  final int? teacherId;
  final String? teacherName;

  factory Course.fromJson(Json json) => Course(
        id: json['id'] as int,
        code: json['code'] as String,
        title: json['title'] as String,
        promotion: json['promotion'] as String,
        credits: json['credits'] as int,
        ccWeight: _double(json['cc_weight'])!,
        examWeight: _double(json['exam_weight'])!,
        teacherId: json['teacher_id'] as int?,
        teacherName: json['teacher_name'] as String?,
      );
}

/// Une ligne de la feuille de notes d'un cours. Sans note, [gradeId] est null.
class GradeEntry {
  const GradeEntry({
    required this.studentId,
    required this.matricule,
    required this.fullName,
    this.gradeId,
    this.cc,
    this.exam,
  });

  final int studentId;
  final String matricule;
  final String fullName;
  final int? gradeId;
  final double? cc;
  final double? exam;

  factory GradeEntry.fromJson(Json json) => GradeEntry(
        studentId: json['student_id'] as int,
        matricule: json['matricule'] as String,
        fullName: json['full_name'] as String,
        gradeId: json['grade_id'] as int?,
        cc: _double(json['cc_score']),
        exam: _double(json['exam_score']),
      );
}

class BulletinCourse {
  const BulletinCourse({
    required this.code,
    required this.title,
    required this.credits,
    required this.status,
    this.cc,
    this.exam,
    this.average,
  });

  final String code;
  final String title;
  final int credits;
  final String status;
  final double? cc;
  final double? exam;
  final double? average;

  factory BulletinCourse.fromJson(Json json) => BulletinCourse(
        code: json['code'] as String,
        title: json['title'] as String,
        credits: json['credits'] as int,
        status: json['status'] as String,
        cc: _double(json['cc_score']),
        exam: _double(json['exam_score']),
        average: _double(json['course_average']),
      );
}

/// Bulletin calculé par l'API : l'application n'effectue aucun calcul officiel.
class Bulletin {
  const Bulletin({
    required this.student,
    required this.courses,
    required this.complete,
    required this.decision,
    this.average,
    this.mention,
  });

  final Student student;
  final List<BulletinCourse> courses;
  final bool complete;
  final String decision;
  final double? average;
  final String? mention;

  factory Bulletin.fromJson(Json json) {
    final summary = json['summary'] as Json;
    return Bulletin(
      student: Student.fromJson(json['student'] as Json),
      courses: (json['courses'] as List)
          .map((item) => BulletinCourse.fromJson(item as Json))
          .toList(),
      complete: summary['complete'] as bool,
      decision: summary['decision'] as String,
      average: _double(summary['general_average']),
      mention: summary['mention'] as String?,
    );
  }
}

class StudentAverage {
  const StudentAverage(this.matricule, this.name, this.average);

  final String matricule;
  final String name;
  final double average;

  factory StudentAverage.fromJson(Json json) => StudentAverage(
        json['matricule'] as String,
        json['nom'] as String,
        _double(json['moyenne'])!,
      );
}

class Stats {
  const Stats({
    required this.promotions,
    required this.studentCount,
    required this.courseCount,
    required this.classAverage,
    required this.successRate,
    required this.top5,
    required this.averages,
  });

  final List<String> promotions;
  final int studentCount;
  final int courseCount;
  final double classAverage;
  final double successRate;
  final List<StudentAverage> top5;
  final List<StudentAverage> averages;

  factory Stats.fromJson(Json json) {
    List<StudentAverage> read(String key) => (json[key] as List)
        .map((item) => StudentAverage.fromJson(item as Json))
        .toList();
    return Stats(
      promotions: (json['promotions'] as List).cast<String>(),
      studentCount: json['totalEtudiants'] as int,
      courseCount: json['totalCours'] as int,
      classAverage: _double(json['moyenneClasse'])!,
      successRate: _double(json['tauxReussite'])!,
      top5: read('top5'),
      averages: read('chartItems'),
    );
  }
}
