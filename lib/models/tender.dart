class Tender {
  const Tender({
    required this.id,
    required this.title,
    this.organisation,
    this.department,
    this.category,
    this.locationText,
    this.district,
    this.estimatedValue,
    this.emdAmount,
    this.publishedAt,
    this.submissionDeadline,
    this.officialUrl,
    this.status,
  });

  final String id;
  final String title;
  final String? organisation;
  final String? department;
  final String? category;
  final String? locationText;
  final String? district;
  final double? estimatedValue;
  final double? emdAmount;
  final DateTime? publishedAt;
  final DateTime? submissionDeadline;
  final String? officialUrl;
  final String? status;

  factory Tender.fromMap(Map<String, dynamic> map) {
    double? toDouble(dynamic value) {
      if (value == null) return null;
      if (value is num) return value.toDouble();
      return double.tryParse(value.toString());
    }

    DateTime? toDate(dynamic value) {
      if (value == null) return null;
      return DateTime.tryParse(value.toString());
    }

    return Tender(
      id: map['id'].toString(),
      title: (map['title'] ?? 'Untitled tender').toString(),
      organisation: map['organisation']?.toString(),
      department: map['department']?.toString(),
      category: map['category']?.toString(),
      locationText: map['location_text']?.toString(),
      district: map['district']?.toString(),
      estimatedValue: toDouble(map['estimated_value']),
      emdAmount: toDouble(map['emd_amount']),
      publishedAt: toDate(map['published_at']),
      submissionDeadline: toDate(map['submission_deadline']),
      officialUrl: map['official_url']?.toString(),
      status: map['status']?.toString(),
    );
  }
}
