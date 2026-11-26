// Dev server for site/ (npm run dev). Only used locally: Vercel serves site/ as is, with no build.
//
// - The site is published under /openshot/ and its HTML links to /openshot/..., so requests for
//   /openshot/* are mapped onto site/*, as on Vercel.
// - Saving a .css file swaps the stylesheet in place: no reload, so the demos keep their state.
// - Saving .html or .js reloads the page (the scripts are plain scripts, not modules).
import { defineConfig } from 'vite';
import path from 'node:path';

const SITE = path.resolve('site');
const PREFIX = '/openshot';

function openshotSite() {
  return {
    name: 'openshot-site',
    configureServer(server) {
      server.middlewares.use((req, res, next) => {
        if (req.url === '/' || req.url === PREFIX) {
          res.statusCode = 302;
          res.setHeader('Location', PREFIX + '/');
          return res.end();
        }
        if (req.url.startsWith(PREFIX + '/')) req.url = req.url.slice(PREFIX.length);
        next();
      });
    },
    // A tiny client: replaces the <link> whose file changed with a fresh copy.
    transformIndexHtml() {
      return [{
        tag: 'script',
        attrs: { type: 'module' },
        injectTo: 'head',
        children: `
          import { createHotContext } from '/@vite/client';
          const hot = createHotContext('/__openshot-site');
          hot.on('openshot:css', ({ file }) => {
            for (const link of document.querySelectorAll('link[rel="stylesheet"]')) {
              const url = new URL(link.href);
              if (!url.pathname.endsWith('/' + file)) continue;
              const fresh = link.cloneNode();
              url.searchParams.set('t', Date.now());
              fresh.href = url.href;
              fresh.onload = () => link.remove();
              link.after(fresh);
            }
          });`,
      }];
    },
    hotUpdate({ file }) {
      if (this.environment.name !== 'client' || !file.startsWith(SITE)) return;
      const rel = path.relative(SITE, file).split(path.sep).join('/');
      if (file.endsWith('.css')) this.environment.hot.send({ type: 'custom', event: 'openshot:css', data: { file: rel } });
      else this.environment.hot.send({ type: 'full-reload' });
      return [];
    },
  };
}

export default defineConfig({
  root: 'site',
  appType: 'mpa',
  plugins: [openshotSite()],
  server: { port: 5173, open: PREFIX + '/' },
});
