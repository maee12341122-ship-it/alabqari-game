/// Client-side visibility gate for the existing Supabase admin_members table.
/// Server-side RLS and Backend authorization remain the actual security boundary.
bool isAuthorizedAdminRecord(Map<String, dynamic>? record) {
  if (record == null || record['is_active'] != true) return false;
  const allowedRoles = {
    'owner',
    'admin',
    'content_editor',
    'support',
    'analyst',
  };
  return allowedRoles.contains(record['role']?.toString());
}

String adminRoleLabel(String role) => switch (role) {
      'owner' => 'مالك النظام',
      'admin' => 'مشرف',
      'content_editor' => 'محرر محتوى',
      'support' => 'الدعم',
      'analyst' => 'محلل',
      _ => 'صلاحية إدارة',
    };
