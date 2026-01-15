class Participant {
  final String id;
  final String poolId;
  final String name;
  final String? email;
  final String? phoneNumber;
  final String type; // 'buyer' or 'seller'
  final String? company;
  final String? title;
  final String? location;
  final String? profileDescription;
  final String? avatarUrl;
  final String? linkedinUrl;
  final String? websiteUrl;
  final String? goals;
  final String? offering;
  final String? budgetRange;
  final DateTime createdAt;

  Participant({
    required this.id,
    required this.poolId,
    required this.name,
    this.email,
    this.phoneNumber,
    required this.type,
    this.company,
    this.title,
    this.location,
    this.profileDescription,
    this.avatarUrl,
    this.linkedinUrl,
    this.websiteUrl,
    this.goals,
    this.offering,
    this.budgetRange,
    required this.createdAt,
  });

  bool get isBuyer => type == 'buyer';
  bool get isSeller => type == 'seller';

  factory Participant.fromJson(Map<String, dynamic> json) {
    return Participant(
      id: json['id'] ?? '',
      poolId: json['poolId'] ?? '',
      name: json['name'] ?? 'Unknown',
      email: json['email'],
      phoneNumber: json['phoneNumber'],
      type: json['type'] ?? 'buyer',
      company: json['company'],
      title: json['title'],
      location: json['location'],
      profileDescription: json['profileDescription'],
      avatarUrl: json['avatarUrl'],
      linkedinUrl: json['linkedinUrl'],
      websiteUrl: json['websiteUrl'],
      goals: json['goals'],
      offering: json['offering'],
      budgetRange: json['budgetRange'],
      createdAt: json['createdAt'] != null 
          ? DateTime.parse(json['createdAt']) 
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'poolId': poolId,
      'name': name,
      'email': email,
      'phoneNumber': phoneNumber,
      'type': type,
      'company': company,
      'title': title,
      'location': location,
      'profileDescription': profileDescription,
      'avatarUrl': avatarUrl,
      'linkedinUrl': linkedinUrl,
      'websiteUrl': websiteUrl,
      'goals': goals,
      'offering': offering,
      'budgetRange': budgetRange,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}






