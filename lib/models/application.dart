class Application {
  final String id;
  final String jobPostId;
  final String firstName;
  final String lastName;
  final String email;
  final String cvFileName;
  final String cvFilePath;
  final String createdAt;

  const Application({
    required this.id,
    required this.jobPostId,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.cvFileName,
    required this.cvFilePath,
    required this.createdAt,
  });

  factory Application.fromJson(Map<String, dynamic> json) {
    return Application(
      id: json['id'] as String,
      jobPostId: json['jobPostId'] as String,
      firstName: json['firstName'] as String,
      lastName: json['lastName'] as String,
      email: json['email'] as String,
      cvFileName: json['cvFileName'] as String,
      cvFilePath: json['cvFilePath'] as String,
      createdAt: json['createdAt'] as String,
    );
  }

  /// Usato per la persistenza su applications.json
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'jobPostId': jobPostId,
      'firstName': firstName,
      'lastName': lastName,
      'email': email,
      'cvFileName': cvFileName,
      'cvFilePath': cvFilePath,
      'createdAt': createdAt,
    };
  }

  /// Risposte API
  Map<String, dynamic> toPublicJson() {
    return {
      'id': id,
      'jobPostId': jobPostId,
      'firstName': firstName,
      'lastName': lastName,
      'email': email,
      'cvFileName': cvFileName,
      'createdAt': createdAt,
    };
  }
}