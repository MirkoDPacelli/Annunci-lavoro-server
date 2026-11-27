class JobPost {
    final String id;
    final String companyId;
    final String companyName;
    final String title;
    final String description;
    final String createdAt;

    const JobPost({
        required this.id,
        required this.companyId,
        required this.companyName,
        required this.title,
        required this.description,
        required this.createdAt,
    });

    factory JobPost.fromJson(Map<String, dynamic> json) {
        return JobPost(
            id: json['id'] as String,
            companyId: json['companyId'] as String,
            companyName: json['companyName'] as String,
            title: json['title'] as String,
            description: json['description'] as String,
            createdAt: json['createdAt'] as String,
        );
    }

    Map<String, dynamic> toJson() {
        return {
            'id': id,
            'companyId': companyId,
            'companyName': companyName,
            'title': title,
            'description': description,
            'createdAt': createdAt,
        };
    }
}