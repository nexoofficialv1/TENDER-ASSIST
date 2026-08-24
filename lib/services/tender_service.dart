import '../main.dart';
import '../models/tender.dart';

class TenderService {
  Future<List<Tender>> fetchActive({int limit = 50}) async {
    final data = await supabase
        .from('tenders')
        .select(
          'id,title,organisation,department,category,location_text,district,'
          'estimated_value,emd_amount,published_at,submission_deadline,official_url,status',
        )
        .eq('status', 'active')
        .order('submission_deadline', ascending: true, nullsFirst: false)
        .limit(limit);
    return (data as List)
        .map((row) => Tender.fromMap(Map<String, dynamic>.from(row as Map)))
        .toList();
  }
}
