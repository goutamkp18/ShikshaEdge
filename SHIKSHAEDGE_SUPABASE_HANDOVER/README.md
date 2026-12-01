# ShikshaEdge — Supabase Backend Handover

- **Project URL**: `https://ckvjmsctfuzhykxxjqbh.supabase.co`
- **Project Ref**: `ckvjmsctfuzhykxxjqbh`

## Contents
- `01_complete_schema.sql` — PostgreSQL schema reference (Classes 3–7, bundles, profiles, attempts)
- `02_rls_policies.sql` — All RLS policies & grants
- `03_functions_and_triggers.sql` — Security triggers & classroom RPCs
- `04_storage_configuration.sql` — `curriculum-bundles` bucket & read policies
- `05_database_views.sql` — `classroom_mastery` view verification
- `06_demo_classrooms.sql` — Demo classroom reference (no credentials)
- `DATABASE_DOCUMENTATION.md` — Tables, columns, and live-vs-inferred notes
- `TEACHER_DASHBOARD_API.md` — Teacher auth, classroom enrollment, and analytics
- `DATABASE_ER_DIAGRAM.md` — Mermaid ER diagram
- `MIGRATION_ORDER.md` — Exact SQL execution order
- `MCP_SETUP_GUIDE.md` — Teammate MCP connection guide

## Quick Start
1. Review `MIGRATION_ORDER.md` before running any SQL.
2. Connect via Supabase SQL Editor or `MCP_SETUP_GUIDE.md` using your own authorized account.
3. Never disable RLS or commit `.env`, service-role keys, or personal access tokens.
