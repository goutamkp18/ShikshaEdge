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

const EMAIL_REGEX = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const ALLOWED_GRADES = new Set([3, 4, 5, 6, 7, 8]);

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
      return jsonResponse({ error: 'Server authentication configuration is incomplete.' }, 500);
    }

    const payload = await req.json().catch(() => null);
    if (!payload || typeof payload !== 'object') {
      return jsonResponse({ error: 'Invalid registration payload.' }, 400);
    }

    const fullName = typeof payload.fullName === 'string' ? payload.fullName.trim() : '';
    const email = typeof payload.email === 'string' ? payload.email.trim().toLowerCase() : '';
    const schoolName = typeof payload.schoolName === 'string' ? payload.schoolName.trim() : '';
    const schoolLocation =
      typeof payload.schoolLocation === 'string' ? payload.schoolLocation.trim() : '';
    const contactNumber =
      typeof payload.contactNumber === 'string' ? payload.contactNumber.trim() : '';
    const district = typeof payload.district === 'string' ? payload.district.trim() : '';
    const state = typeof payload.state === 'string' ? payload.state.trim() : '';
    const schoolType = typeof payload.schoolType === 'string' ? payload.schoolType.trim() : '';
    const password = typeof payload.password === 'string' ? payload.password : '';

    const rawGrades = Array.isArray(payload.gradesTaught) ? payload.gradesTaught : [];
    const gradesTaught = Array.from(
      new Set(
        rawGrades
          .map((g: unknown) => Number(g))
          .filter((g: number) => Number.isInteger(g) && ALLOWED_GRADES.has(g))
      )
    ).sort((a, b) => a - b);

    if (fullName.length < 2) {
      return jsonResponse({ error: 'Full name must be at least 2 characters.' }, 400);
    }
    if (!EMAIL_REGEX.test(email)) {
      return jsonResponse({ error: 'Please enter a valid email address.' }, 400);
    }
    if (schoolName.length < 2) {
      return jsonResponse({ error: 'School name is required.' }, 400);
    }
    if (contactNumber && (contactNumber.length < 7 || contactNumber.length > 20)) {
      return jsonResponse({ error: 'Phone number must be between 7 and 20 characters.' }, 400);
    }
    if (rawGrades.length > 0 && gradesTaught.length === 0) {
      return jsonResponse({ error: 'Grades taught must be within Grades 3 to 8.' }, 400);
    }
    if (password.length < 8) {
      return jsonResponse({ error: 'Password must be at least 8 characters long.' }, 400);
    }

    const supabaseAdmin = createClient(supabaseUrl, serviceRoleKey, {
      auth: { autoRefreshToken: false, persistSession: false },
    });

    const { data: existingProfile, error: existingErr } = await supabaseAdmin
      .from('teacher_profiles')
      .select('id, approval_status')
      .eq('email', email)
      .maybeSingle();

    if (existingErr) {
      return jsonResponse({ error: 'Unable to verify email availability.' }, 500);
    }

    if (existingProfile) {
      return jsonResponse(
        {
          error:
            'An account with this email already exists. Try signing in or contact your administrator.',
        },
        409
      );
    }

    const { data: createdUser, error: createErr } = await supabaseAdmin.auth.admin.createUser({
      email,
      password,
      email_confirm: false,
      user_metadata: {
        account_type: 'teacher',
        full_name: fullName,
        school_name: schoolName,
        school_location: schoolLocation || null,
        contact_number: contactNumber || null,
        district: district || null,
        state: state || null,
        school_type: schoolType || null,
        grades_taught: gradesTaught.length > 0 ? gradesTaught : null,
      },
    });

    if (createErr || !createdUser.user) {
      const msg = createErr?.message ?? 'Unable to create teacher registration.';
      if (msg.toLowerCase().includes('already')) {
        return jsonResponse(
          {
            error:
              'An account with this email already exists. Try signing in or resetting your password.',
          },
          409
        );
      }
      return jsonResponse({ error: msg }, 400);
    }

    const profileRow: Record<string, unknown> = {
      id: createdUser.user.id,
      full_name: fullName,
      email,
      school_name: schoolName,
      school_location: schoolLocation || null,
      role: 'teacher',
      is_approved: false,
      approval_status: 'pending',
    };

    if (contactNumber) profileRow.contact_number = contactNumber;
    if (district) profileRow.district = district;
    if (state) profileRow.state = state;
    if (schoolType) profileRow.school_type = schoolType;
    if (gradesTaught.length > 0) profileRow.grades_taught = gradesTaught;

    const { error: upsertErr } = await supabaseAdmin
      .from('teacher_profiles')
      .upsert(profileRow, { onConflict: 'id' });

    if (upsertErr) {
      await supabaseAdmin.auth.admin.deleteUser(createdUser.user.id).catch(() => {});
      return jsonResponse({ error: 'Failed to store teacher registration profile.' }, 500);
    }

    return jsonResponse(
      {
        success: true,
        email,
        approvalStatus: 'pending',
      },
      201
    );
  } catch (err) {
    const message = err instanceof Error ? err.message : 'Unexpected server error.';
    return jsonResponse({ error: message }, 500);
  }
});
