# Daily Intake

A small phone web app for logging calories, protein, fiber and sodium. It shows daily totals against your goals, plus a 14-day chart and a history table. No build step and no dependencies: just HTML, a manifest and a service worker.

## Files

- `index.html`: the whole app (markup, styles, script)
- `manifest.webmanifest`: app name, icons, colors; lets it install to the home screen
- `sw.js`: service worker so the app opens offline
- `icons/`: home screen icons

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

## Your data

Entries are saved in the browser's local storage on that one device. They don't sync anywhere. Use **Backup > Export backup** now and then to save a JSON file, and **Import backup** to restore it or move to a new phone.
