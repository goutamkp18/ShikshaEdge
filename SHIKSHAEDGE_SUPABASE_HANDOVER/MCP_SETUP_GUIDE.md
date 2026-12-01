# Supabase MCP Setup Guide (For Teammate)

Connect to project **`ckvjmsctfuzhykxxjqbh`** using your own authorized Supabase account:

1. **Generate a Personal Access Token (PAT)** in **Supabase Dashboard -> Account -> Access Tokens** (never share or commit this token).
2. **Configure your MCP client** (e.g., Antigravity / Cursor / Claude Desktop):
   ```json
   {
     "mcpServers": {
       "supabase": {
         "command": "npx",
         "args": ["-y", "@supabase/mcp-server-supabase@latest", "--project-ref=ckvjmsctfuzhykxxjqbh"],
         "env": {
           "SUPABASE_ACCESS_TOKEN": "<YOUR_PERSONAL_ACCESS_TOKEN>"
         }
       }
     }
   }
   ```
3. **Verify read-only access** by listing tables or checking `pg_policies` before making any schema changes.
