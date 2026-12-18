# Daily Intake

A small phone web app for logging calories, protein, fiber and sodium. Tap the foods you eat most, set the servings, and log them in one go. It shows daily totals against your goals, plus a 14-day chart and a history table. Everything saves to the same Supabase project as Iron Ledger (the workout app). No build step and no dependencies: just HTML, a manifest and a service worker.

## Files

- `index.html`: the whole app (markup, styles, script)
- `manifest.webmanifest`: app name, icons, colors; lets it install to the home screen
- `sw.js`: service worker so the app opens offline
- `icons/`: home screen icons
- `supabase/schema.sql`: the nutrition tables, security rules and daily-totals view (already applied to the project)

## Run it on your computer

Service workers don't run from a double-clicked file, so serve the folder:

- VS Code: install the **Live Server** extension, right-click `index.html`, then **Open with Live Server**
- or in a terminal in this folder: `npx serve .`

## Put it on your phone

The phone needs to load it from an HTTPS address. GitHub Pages is free:

1. Create a new GitHub repo (for example `daily-intake`) and push this folder to it.
2. In the repo go to **Settings > Pages**, set Source to **Deploy from a branch**, pick `main` and `/ (root)`, and save.
3. After a minute it's live at `https://<your-username>.github.io/daily-intake/`.
4. iPhone: open that address in **Safari**, tap Share, then **Add to Home Screen**.
   Android: open it in **Chrome**, tap the menu, then **Install app** (or **Add to Home screen**).

Netlify or Vercel work too: drag the folder onto their site or connect the repo.

## Updating

After you change a file, bump `CACHE` in `sw.js` (`intake-v1` to `intake-v2`) and push. The phone picks up the new version the next time the app is opened, or the time after.

## Quick add

The foods you eat most are buttons. Tap one to put a serving on your plate, tap it again for another, and use − and + for half servings (or type an amount). **Log** saves everything on the plate to the day shown on the label.

Tap **Edit foods** to change a food's serving or numbers (brands differ, so check yours against the label), add a food, or delete one. Editing a food never changes what you've already logged. In **Something else? Type it in**, tick **Also save it to Quick add** to turn a one-off into a button.

The starter list (eggs, Greek yogurt, cottage cheese, yogurt add-ins, raspberries, banana, cashews, almonds and the burrito bowls) is added to your account the first time you sign in. Its numbers come from USDA data and typical labels. The burrito bowls are rough estimates, so set them to your recipe.

## Your data

Sign in with the same email and password as Iron Ledger. Your log is saved in the same Supabase project, in its own tables:

- `nutrition_entries`: every food you log, with the numbers already multiplied by the servings
- `nutrition_foods`: your Quick add foods (numbers for one serving)
- `nutrition_settings`: your daily goals
- `nutrition_daily`: a view with totals per day, ready to put next to your weigh-ins

Each account can only see its own rows. The app loads the last 400 days; older days stay in Supabase.

Logging works with no signal: changes wait on the phone and upload when you're back online. Signing out here doesn't sign Iron Ledger out.

On an iPhone, the home-screen app and Safari keep separate storage, so sign in from the home-screen app itself.

If you used the earlier device-only version, its entries upload to your account the first time you open this version and sign in on that device. **Account and backup > Export backup** saves a JSON copy any time.
