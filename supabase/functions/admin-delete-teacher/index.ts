import 'jsr:@supabase/functions-js/edge-runtime.d.ts';
import { createClient } from 'npm:@supabase/supabase-js@2';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

function jsonResponse(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      ...corsHeaders,
      'Content-Type': 'application/json',
    },
  });
}

Deno.serve(async (req: Request) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  if (req.method !== 'POST') {
    return jsonResponse({ error: 'Method not allowed.' }, 405);
  }

  try {
    const supabaseUrl = Deno.env.get('SUPABASE_URL');
    const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
    if (!supabaseUrl || !serviceRoleKey) {
      return jsonResponse({ error: 'Server configuration incomplete.' }, 500);
    }

    const authHeader = req.headers.get('Authorization') ?? '';
    const jwt = authHeader.replace(/^Bearer\s+/i, '').trim();
    if (!jwt) {
      return jsonResponse({ error: 'Unauthorized: missing access token.' }, 401);
    }

    const supabaseAdmin = createClient(supabaseUrl, serviceRoleKey, {
      auth: { autoRefreshToken: false, persistSession: false },
    });

    const { data: userData, error: userErr } = await supabaseAdmin.auth.getUser(jwt);
    if (userErr || !userData.user) {
      return jsonResponse({ error: 'Unauthorized: invalid session.' }, 401);
    }

    const { data: adminProfile, error: adminProfileErr } = await supabaseAdmin
      .from('teacher_profiles')
      .select('id, role, is_approved, approval_status')
      .eq('id', userData.user.id)
      .maybeSingle();

    if (
      adminProfileErr ||
      !adminProfile ||
      adminProfile.role !== 'admin' ||
      !adminProfile.is_approved ||
      adminProfile.approval_status !== 'approved'
    ) {
      return jsonResponse({ error: 'Forbidden: administrator privileges required.' }, 403);
    }

    const payload = await req.json().catch(() => null);
    const teacherId = typeof payload?.teacherId === 'string' ? payload.teacherId.trim() : '';
    if (!teacherId) {
      return jsonResponse({ error: 'teacherId is required.' }, 400);
    }

    if (teacherId === adminProfile.id) {
      return jsonResponse({ error: 'Administrators cannot delete their own account.' }, 400);
    }

    const { data: targetTeacher, error: targetErr } = await supabaseAdmin
      .from('teacher_profiles')
      .select('id, role, email, full_name')
      .eq('id', teacherId)
      .maybeSingle();

    if (targetErr) {
      return jsonResponse({ error: targetErr.message }, 500);
    }

    if (targetTeacher?.role === 'admin') {
      return jsonResponse({ error: 'Administrator accounts cannot be deleted here.' }, 400);
    }

    // Remove dependent classroom/sync records owned by this teacher
    const { data: classrooms } = await supabaseAdmin
      .from('classrooms')
      .select('id')
      .eq('teacher_id', teacherId);

    const classroomIds = (classrooms ?? []).map((c: { id: string }) => c.id);
    if (classroomIds.length > 0) {
      await supabaseAdmin.from('classroom_join_requests').delete().in('classroom_id', classroomIds);
      await supabaseAdmin.from('classroom_students').delete().in('classroom_id', classroomIds);
    }

    await supabaseAdmin.from('qr_sync_operations').delete().eq('teacher_id', teacherId);
    await supabaseAdmin.from('approval_email_logs').delete().eq('teacher_id', teacherId);
    await supabaseAdmin.from('classrooms').delete().eq('teacher_id', teacherId);
    await supabaseAdmin.from('teacher_profiles').delete().eq('id', teacherId);

    const { error: deleteUserErr } = await supabaseAdmin.auth.admin.deleteUser(teacherId);
    if (deleteUserErr && !deleteUserErr.message.toLowerCase().includes('not found')) {
      return jsonResponse({ error: deleteUserErr.message }, 500);
    }

    return jsonResponse({ deleted: true, teacherId }, 200);
  } catch (err) {
    return jsonResponse(
      { error: err instanceof Error ? err.message : 'Unexpected server error.' },
      500
    );
  }
});
