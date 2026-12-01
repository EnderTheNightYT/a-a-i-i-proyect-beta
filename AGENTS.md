<!-- LOVABLE:BEGIN -->
> [!IMPORTANT]
> This project is connected to [Lovable](https://lovable.dev). Avoid rewriting
> published git history — force pushing, or rebasing/amending/squashing commits
> that are already pushed — as it rewrites history on Lovable's side and the
> user will likely lose their project history.
>
> Commits you push to the connected branch sync back to Lovable and show up in
> the editor, so keep the branch in a working state.

## What Lovable manages

Rules outside this block are the project's own. Change the pieces below in
Lovable, not by hand. With the [Lovable MCP](https://mcp.lovable.dev)
connected, `send_message` asks Lovable to do it; otherwise ask the user to
use the editor.

- **Database.** Do not add or edit `supabase/migrations/` or `drizzle/`.
  Ask Lovable to change the schema.
- **Generated files.** Do not edit a file whose header says it is automatically
  generated.
- **AI gateway.** Keep model calls on Lovable's gateway, and keep
  `LOVABLE_API_KEY` out of browser code.
- **Connectors.** Lovable provides native connectors. `list_connectors` shows
  which are enabled; `add_connector` only returns the dashboard link. When a
  connector is enabled, calls go through the connector gateway and need
  `LOVABLE_API_KEY`. When Lovable does not provide one, users can bring their
  own key and store it in Secrets.
- **Secrets.** Lovable manages them. Do not put secret values in the repo.
<!-- LOVABLE:END -->

## Game architecture
- Preserve the imported vanilla Three.js SpriteWorld and Canvas raycaster; both draw the same plain TypeScript simulation to avoid changing established game mechanics.
- Keep gameplay behind the client-only index route with a lazy import because the renderer requires browser graphics APIs.
- Store uploaded game media in project-owned asset pointers; native packaging must download every referenced asset before building offline bundles.
- Keep the retained room server outside the app runtime; signed result callbacks require the shared server secret and private saves remain owner-scoped in Cloud.
- Validate gameplay changes with focused Vitest rules and use the live game debug hook for browser checks; never infer device FPS from software rendering.

- Native packaging runs only in CI checkouts via prepare-native.py; use the published site input to download all assets, and do not claim native OAuth works until device return flows are tested.
- ABERRANT cel helpers are shared between GLSL/WGSL and Three.js world materials; keep original packs separate and never imply full backend parity.
- Keep Pariah rules in isolated helpers called by the retained simulation; class-gate all modifiers to preserve other classes.
- Verify redemption codes only inside a server function using a secret; never bundle or log their values because the shortcut must remain undisclosed.
