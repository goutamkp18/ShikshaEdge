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

    const payload = await req.json().catch(() => null);
    const email = typeof payload?.email === 'string' ? payload.email.trim().toLowerCase() : '';
    if (!email) {
      return jsonResponse({ status: 'unknown' });
    }

    const supabaseAdmin = createClient(supabaseUrl, serviceRoleKey, {
      auth: { autoRefreshToken: false, persistSession: false },
    });

    const { data: profile } = await supabaseAdmin
      .from('teacher_profiles')
      .select('approval_status, is_approved')
      .eq('email', email)
      .maybeSingle();

    if (!profile) {
      return jsonResponse({ status: 'unknown' });
    }

    if (profile.approval_status === 'pending') {
      return jsonResponse({ status: 'pending' });
    }
    if (profile.approval_status === 'rejected') {
      return jsonResponse({ status: 'rejected' });
    }
    if (profile.approval_status === 'suspended') {
      return jsonResponse({ status: 'suspended' });
    }
    if (profile.approval_status === 'approved' && profile.is_approved) {
      return jsonResponse({ status: 'approved_unverified' });
    }

    return jsonResponse({ status: 'unknown' });
  } catch {
    return jsonResponse({ status: 'unknown' });
  }
});
