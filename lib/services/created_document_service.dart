import '../main.dart';

class CreatedDocumentService {
  Future<List<Map<String, dynamic>>> list(String companyId) async {
    final rows = await supabase
        .from('created_documents')
        .select(
          'id,company_id,document_type,title,source_data,local_uri,local_path,'
          'file_name,mime_type,status,created_at,updated_at',
        )
        .eq('company_id', companyId)
        .order('updated_at', ascending: false);

    return (rows as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  Future<String> saveGenerated({
    String? existingId,
    required String companyId,
    required String documentType,
    required String title,
    required Map<String, dynamic> sourceData,
    required Map<String, dynamic> result,
  }) async {
    final payload = <String, dynamic>{
      'company_id': companyId,
      'document_type': documentType,
      'title': title,
      'source_data': sourceData,
      'local_uri': result['local_uri']?.toString(),
      'local_path': result['local_path']?.toString(),
      'file_name': result['file_name']?.toString(),
      'mime_type': 'application/pdf',
      'status': 'generated',
    };

    if (existingId == null) {
      final row = await supabase
          .from('created_documents')
          .insert(payload)
          .select('id')
          .single();

      return row['id'].toString();
    }

    await supabase
        .from('created_documents')
        .update(payload)
        .eq('id', existingId);

    return existingId;
  }

  Future<void> delete(String id) async {
    await supabase.from('created_documents').delete().eq('id', id);
  }
}