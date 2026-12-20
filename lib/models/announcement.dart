class Announcement {
  final int id;
  final String message;

  const Announcement({
    required this.id,
    required this.message,
  });

  factory Announcement.fromJson(Map<String, dynamic> json) {
    return Announcement(
      id: (json['id'] as num).toInt(),
      message: json['message'] as String? ?? '',
    );
  }
}

