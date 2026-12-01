"""Live RLS regression: run after lovable auth-session --create-test-user.

Uses only the temporary account and restores its original settings.
"""
import asyncio
from playwright.async_api import async_playwright
from lovable_playwright_defaults import signed_in_context


async def main():
    async with async_playwright() as p:
        browser = await p.chromium.launch(headless=True)
        owner = await signed_in_context(browser)
        guest = await browser.new_context()
        owner_page = await owner.new_page()
        guest_page = await guest.new_page()
        await owner_page.goto("http://localhost:8080", wait_until="domcontentloaded")
        await guest_page.goto("http://localhost:8080", wait_until="domcontentloaded")
        original = await owner_page.evaluate("""async () => {
          const {supabase: db} = await import('/src/integrations/supabase/client.ts');
          const {data: {user}, error} = await db.auth.getUser();
          if (error || !user) throw new Error('Temporary account not signed in');
          const r = await db.from('profiles').select('id,discord,discord_hidden').eq('id',user.id).single();
          if (r.error || !r.data) throw new Error('Owner profile missing');
          return r.data;
        }""")

        async def update(hidden):
            await owner_page.evaluate("""async ({id, hidden}) => {
              const {supabase: db} = await import('/src/integrations/supabase/client.ts');
              const r = await db.from('profiles').update({discord_hidden:hidden}).eq('id',id);
              if (r.error) throw new Error('Profile update denied');
            }""", {"id": original["id"], "hidden": hidden})

        async def read(page):
            return await page.evaluate("""async id => {
              const {supabase: db} = await import('/src/integrations/supabase/client.ts');
              const r = await db.from('profiles').select('id,discord,discord_hidden').eq('id',id);
              if (r.error) throw new Error('Profile query failed');
              return r.data;
            }""", original["id"])

        try:
            await update(True)
            assert await read(guest_page) == [], "Hidden profiles must not be public"
            print("PASS: hidden profiles blocked for guests")
            own_rows = await read(owner_page)
            assert len(own_rows) == 1 and own_rows[0]["discord_hidden"] is True, "Owners must retain hidden profile access"
            print("PASS: owner can read hidden profile")
            await update(False)
            public_rows = await read(guest_page)
            assert len(public_rows) == 1 and public_rows[0]["id"] == original["id"], "Visible profiles must remain public"
            print("PASS: visible profiles remain public")
        finally:
            await update(original["discord_hidden"])
            await browser.close()


if __name__ == "__main__":
    asyncio.run(main())