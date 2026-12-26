# Wobby-Website

https://wobby.saltybytes.de, gebaut mit Astro, Tailwind v4 und GSAP.

- `npm install`, dann `npm run dev` für einen lokalen Server auf http://localhost:4321.
- `npm run build` schreibt die Seite nach `dist/`.
- `src/pages/index.astro` ist die Startseite: ein Tauchgang vom Himmel bis zum Meeresgrund.
- `src/pages/` enthält außerdem Support, Datenschutz und Impressum. Der Datenschutz-Link steht auch im Spiel
  („Für Eltern“) und im App Store, seine Adresse muss also bleiben.
- `src/data/site.ts` enthält Adressen und `released`. Auf `true` gesetzt, wird aus „Bald im App Store“ das
  App-Store-Abzeichen mit Link.
- `src/scripts/motion.ts` enthält die Animationen. Jedes Element steht im HTML schon in seinem Endzustand, die Seite
  ist also auch ohne JavaScript und mit „Bewegung reduzieren“ vollständig.

Ein Merge nach `main` veröffentlicht die Seite: `.github/workflows/website.yml` baut sie und legt sie auf den Branch
`gh-pages`, den GitHub Pages ausliefert.
