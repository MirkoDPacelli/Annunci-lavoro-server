class Company {
    final String id;
    final String name;
    final String email;
    final String passwordHash;

    const Company({
        required this.id,
        required this.name,
        required this.email,
        required this.passwordHash,
    });

    factory Company.fromJson(Map<String, dynamic> json) {
        return Company(
            id: json['id'] as String,
            name: json['name'] as String,
            email: json['email'] as String,
            passwordHash: json['passwordHash'] as String,
        );
    }

    //Persistenza su aziende.json
    Map<String, dynamic> toJson() {
        return {
            'id': id,
            'name': name,
            'email': email,
            'passwordHash': passwordHash,
        };
    }

    //Risposte API verso il client (senza passwordHash)
    Map<String, dynamic> toPublicJson() {
        return {
            'id': id,
            'name': name,
            'email': email,
        };
    }
}