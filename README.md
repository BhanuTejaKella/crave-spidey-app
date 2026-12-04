# Crave Spidey

## Supabase setup (once)
1. Supabase > Authentication > Users > Add user: `bhanukella78@gmail.com`, a new strong password, tick **Auto Confirm User**.
2. Authentication > Sign In / Providers: turn **off** "Allow new users to sign up".
3. SQL Editor: paste all of `supabase-setup.sql` and Run.

## Put it on GitHub Pages
1. Create a repository and upload `index.html`, `README.md`, `supabase-setup.sql`.
2. Settings > Pages > Deploy from a branch > `main` / root.
3. Owner portal: `https://<username>.github.io/<repo>/#/admin`

## Test
Place an order on your phone, then log in to the owner portal on your laptop.

## Keys
The `sb_publishable_...` key in `index.html` is meant to be public. Never add the `sb_secret_...` or `service_role` key.
