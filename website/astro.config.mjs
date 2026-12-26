// The Wobby website. Static output; .github/workflows/website.yml builds it and publishes dist/ to the gh-pages
// branch, which GitHub Pages serves at the domain in public/CNAME.
import { defineConfig } from 'astro/config';
import tailwindcss from '@tailwindcss/vite';

export default defineConfig({
  site: 'https://wobby.saltybytes.de',
  trailingSlash: 'always',
  build: { format: 'directory' },
  devToolbar: { enabled: false },
  vite: { plugins: [tailwindcss()] },
});
