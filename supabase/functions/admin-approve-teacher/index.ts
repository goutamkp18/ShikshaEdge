import 'jsr:@supabase/functions-js/edge-runtime.d.ts';
import { createClient } from 'npm:@supabase/supabase-js@2';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

const EMAIL_SUBJECT =
  'Congratulations! Your ShikshaEdge Teacher Account Has Been Approved.';

function jsonResponse(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      ...corsHeaders,
      'Content-Type': 'application/json',
    },
  });
}

function escapeHtml(value: string): string {
  return value
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;');
}

function resolvePortalBaseUrl(portalOrigin?: unknown): string {
  const configured = Deno.env.get('PORTAL_URL')?.trim();
  if (configured && /^https?:\/\//i.test(configured)) {
    return configured.replace(/\/+$/, '');
  }
  if (typeof portalOrigin === 'string' && /^https?:\/\//i.test(portalOrigin.trim())) {
    return portalOrigin.trim().replace(/\/+$/, '');
  }
  return 'https://shikshaedge.app';
}

function buildWelcomeEmailHtml(params: {
  fullName: string;
  schoolName: string;
  schoolLocation: string | null;
  activationUrl: string;
  loginUrl: string;
}): string {
  const name = escapeHtml(params.fullName);
  const school = escapeHtml(params.schoolName);
  const location = params.schoolLocation ? escapeHtml(params.schoolLocation) : null;
  const activationHref = escapeHtml(params.activationUrl);
  const loginHref = escapeHtml(params.loginUrl);

  return `<!doctype html>
<html lang="en">
  <head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>${escapeHtml(EMAIL_SUBJECT)}</title>
  </head>
  <body style="margin:0;padding:0;background-color:#f8fafc;font-family:'Inter',-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,sans-serif;color:#0f172a;">
    <table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="background-color:#f8fafc;padding:32px 16px;">
      <tr>
        <td align="center">
          <table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="max-width:600px;background-color:#ffffff;border:1px solid #e2e8f0;border-radius:16px;overflow:hidden;">
            <tr>
              <td style="background-color:#1d4ed8;padding:28px 32px;color:#ffffff;">
                <p style="margin:0;font-size:12px;font-weight:600;letter-spacing:0.08em;text-transform:uppercase;opacity:0.9;">
                  ShikshaEdge Teacher Portal
                </p>
                <h1 style="margin:8px 0 0;font-size:22px;line-height:1.3;font-weight:700;">
                  Welcome to ShikshaEdge!
                </h1>
              </td>
            </tr>
            <tr>
              <td style="padding:32px;">
                <p style="margin:0 0 16px;font-size:16px;line-height:1.6;">
                  Dear <strong>${name}</strong>,
                </p>
                <p style="margin:0 0 16px;font-size:15px;line-height:1.6;color:#334155;">
                  Congratulations! Your ShikshaEdge teacher registration has been reviewed and <strong>approved</strong> by your administrator.
                </p>

                <table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="margin:20px 0;background-color:#f8fafc;border:1px solid #e2e8f0;border-radius:12px;">
                  <tr>
                    <td style="padding:16px 20px;">
                      <p style="margin:0 0 6px;font-size:12px;font-weight:600;text-transform:uppercase;letter-spacing:0.05em;color:#64748b;">
                        Approved Account Details
                      </p>
                      <p style="margin:4px 0;font-size:14px;color:#0f172a;">
                        <strong>Teacher:</strong> ${name}
                      </p>
                      <p style="margin:4px 0;font-size:14px;color:#0f172a;">
                        <strong>School:</strong> ${school}
                      </p>
                      ${
                        location
                          ? `<p style="margin:4px 0;font-size:14px;color:#0f172a;"><strong>School Location:</strong> ${location}</p>`
                          : ''
                      }
                      <p style="margin:4px 0;font-size:14px;color:#0f172a;">
                        <strong>Supported Grades:</strong> Grades 3, 4, 5, 6, 7 &amp; 8
                      </p>
                    </td>
                  </tr>
                </table>

                <p style="margin:0 0 24px;font-size:15px;line-height:1.6;color:#334155;">
                  You can now sign in to the ShikshaEdge mobile app and Teacher Portal to create classrooms, manage students, and synchronize learning records offline and online. Click below to verify your email and activate your account:
                </p>

                <table role="presentation" cellspacing="0" cellpadding="0" style="margin:0 0 24px;">
                  <tr>
                    <td style="border-radius:10px;background-color:#1d4ed8;">
                      <a href="${activationHref}" target="_blank" rel="noopener noreferrer" style="display:inline-block;padding:14px 26px;font-size:15px;font-weight:600;color:#ffffff;text-decoration:none;">
                        Activate &amp; Sign in to ShikshaEdge
                      </a>
                    </td>
                  </tr>
                </table>

                <p style="margin:0 0 8px;font-size:13px;line-height:1.5;color:#64748b;">
                  Official Teacher Portal Sign-in URL:<br />
                  <a href="${loginHref}" style="color:#1d4ed8;word-break:break-all;">${loginHref}</a>
                </p>
                <p style="margin:16px 0 0;font-size:12px;line-height:1.5;color:#94a3b8;">
                  For your security, your password is never included in emails. This activation link uses a single-use expiring token.
                </p>
              </td>
            </tr>
          </table>
        </td>
      </tr>
    </table>
  </body>
</html>`;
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
    const retryEmailOnly = Boolean(payload?.retryEmailOnly);
    if (!teacherId) {
      return jsonResponse({ error: 'teacherId is required.' }, 400);
    }

    const { data: targetTeacher, error: targetErr } = await supabaseAdmin
      .from('teacher_profiles')
      .select('*')
      .eq('id', teacherId)
      .maybeSingle();

    if (targetErr || !targetTeacher) {
      return jsonResponse({ error: 'Teacher profile not found.' }, 404);
    }

    if (targetTeacher.role === 'admin') {
      return jsonResponse(
        { error: 'Administrator accounts cannot be approved via teacher workflow.' },
        400
      );
    }

    let updatedTeacher = targetTeacher;
    if (retryEmailOnly) {
      if (!targetTeacher.is_approved || targetTeacher.approval_status !== 'approved') {
        return jsonResponse(
          { error: 'Teacher must be approved before sending the approval welcome email.' },
          400
        );
      }
    } else {
      const nowIso = new Date().toISOString();
      const { data: updated, error: updateErr } = await supabaseAdmin
        .from('teacher_profiles')
        .update({
          role: 'teacher',
          is_approved: true,
          approval_status: 'approved',
          approved_by: adminProfile.id,
          approved_at: targetTeacher.approved_at ?? nowIso,
          rejected_at: null,
          rejection_reason: null,
        })
        .eq('id', teacherId)
        .select('*')
        .single();

      if (updateErr || !updated) {
        return jsonResponse(
          { error: updateErr?.message ?? 'Failed to update teacher approval status.' },
          500
        );
      }
      updatedTeacher = updated;

      // Mark auth user email as confirmed on admin approval so the teacher can sign in on mobile.
      try {
        await supabaseAdmin.auth.admin.updateUserById(teacherId, {
          email_confirm: true,
        });
      } catch (_) {}

      try {
        await supabaseAdmin
          .from('audit_logs')
          .insert({
            actor_id: adminProfile.id,
            actor_role: 'admin',
            action: 'teacher_approved',
            entity_type: 'teacher_profile',
            entity_id: teacherId,
            details: { email: updatedTeacher.email, school_name: updatedTeacher.school_name },
          });
      } catch (_) {}
    }

    const { data: claimResult, error: claimErr } = await supabaseAdmin.rpc(
      'claim_approval_email_send',
      {
        p_teacher_id: teacherId,
        p_recipient_email: updatedTeacher.email,
        p_subject: EMAIL_SUBJECT,
        p_admin_id: adminProfile.id,
      }
    );

    if (claimErr) {
      return jsonResponse(
        {
          teacher: updatedTeacher,
          emailStatus: 'failed',
          emailError: `Unable to lock approval email delivery record: ${claimErr.message}`,
        },
        200
      );
    }

    const claimed = Boolean(claimResult?.claimed);
    const existingLog = claimResult?.log ?? null;

    if (!claimed) {
      const currentStatus =
        existingLog?.status === 'sent' ? 'already_sent' : 'in_progress';
      return jsonResponse(
        {
          teacher: updatedTeacher,
          emailLog: existingLog,
          emailStatus: currentStatus,
        },
        200
      );
    }

    const portalBaseUrl = resolvePortalBaseUrl(payload?.portalOrigin);
    const loginUrl = `${portalBaseUrl}/login`;
    const verifyRedirectUrl = `${portalBaseUrl}/verify-account`;

    const { data: linkData, error: linkErr } = await supabaseAdmin.auth.admin.generateLink({
      type: 'magiclink',
      email: updatedTeacher.email,
      options: {
        redirectTo: verifyRedirectUrl,
      },
    });

    if (linkErr) {
      const failMessage = `Failed to generate activation token: ${linkErr.message}`;
      const { data: failedLog } = await supabaseAdmin
        .from('approval_email_logs')
        .update({ status: 'failed', error_message: failMessage })
        .eq('teacher_id', teacherId)
        .select('*')
        .single();

      return jsonResponse(
        {
          teacher: updatedTeacher,
          emailLog: failedLog,
          emailStatus: 'failed',
          emailError: failMessage,
        },
        200
      );
    }

    const hashedToken = linkData?.properties?.hashed_token;
    const activationUrl = hashedToken
      ? `${verifyRedirectUrl}?token_hash=${encodeURIComponent(hashedToken)}&type=magiclink`
      : linkData?.properties?.action_link || loginUrl;

    const resendApiKey = Deno.env.get('RESEND_API_KEY')?.trim();
    const resendFromEmail =
      Deno.env.get('RESEND_FROM_EMAIL')?.trim() ||
      'ShikshaEdge <onboarding@resend.dev>';

    if (!resendApiKey) {
      const failMessage =
        'Email provider secret RESEND_API_KEY is not configured in Supabase Edge Function Secrets.';
      const { data: failedLog } = await supabaseAdmin
        .from('approval_email_logs')
        .update({ status: 'failed', error_message: failMessage })
        .eq('teacher_id', teacherId)
        .select('*')
        .single();

      return jsonResponse(
        {
          teacher: updatedTeacher,
          emailLog: failedLog,
          emailStatus: 'failed',
          emailError: failMessage,
        },
        200
      );
    }

    const html = buildWelcomeEmailHtml({
      fullName: updatedTeacher.full_name,
      schoolName: updatedTeacher.school_name,
      schoolLocation: updatedTeacher.school_location ?? null,
      activationUrl,
      loginUrl,
    });

    const emailResponse = await fetch('https://api.resend.com/emails', {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${resendApiKey}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        from: resendFromEmail,
        to: [updatedTeacher.email],
        subject: EMAIL_SUBJECT,
        html,
      }),
    });

    const emailBody = await emailResponse.json().catch(() => ({}));
    if (!emailResponse.ok || !emailBody?.id) {
      const failMessage =
        emailBody?.message ||
        emailBody?.error?.message ||
        `Email provider rejected delivery (HTTP ${emailResponse.status}).`;

      const { data: failedLog } = await supabaseAdmin
        .from('approval_email_logs')
        .update({ status: 'failed', error_message: String(failMessage) })
        .eq('teacher_id', teacherId)
        .select('*')
        .single();

      return jsonResponse(
        {
          teacher: updatedTeacher,
          emailLog: failedLog,
          emailStatus: 'failed',
          emailError: String(failMessage),
        },
        200
      );
    }

    const { data: sentLog } = await supabaseAdmin
      .from('approval_email_logs')
      .update({
        status: 'sent',
        provider: 'resend',
        provider_message_id: String(emailBody.id),
        sent_at: new Date().toISOString(),
        error_message: null,
      })
      .eq('teacher_id', teacherId)
      .select('*')
      .single();

    return jsonResponse(
      {
        teacher: updatedTeacher,
        emailLog: sentLog,
        emailStatus: 'sent',
      },
      200
    );
  } catch (err) {
    const message = err instanceof Error ? err.message : 'Unexpected server error.';
    return jsonResponse({ error: message }, 500);
  }
});
