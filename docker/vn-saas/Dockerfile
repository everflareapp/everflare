# EverShop (published npm package) + the vn-saas extension. Build context: the project root.
#   docker compose up -d                              last stage: the store with its sample data and demo pages
#   docker build --target production -f <this> .      the image on Docker Hub: store and full admin, no demo, no landing page
FROM node:22-slim AS base
WORKDIR /app
RUN chown node:node /app
USER node

ARG EVERSHOP_VERSION=2.4.0
COPY --chown=node:node docker/vn-saas/package.json ./package.json
RUN npm install "@evershop/evershop@${EVERSHOP_VERSION}" --save-exact --no-audit --no-fund \
  && npm cache clean --force

COPY --chown=node:node docker/vn-saas/config.json ./config/default.json
COPY --chown=node:node docker/vn-saas/entrypoint.mjs docker/vn-saas/setup.mjs ./
COPY --chown=node:node docker/vn-saas/translations ./translations
EXPOSE 3000
CMD ["node", "entrypoint.mjs"]

FROM base AS production
COPY --chown=node:node extensions/vn-saas/package.json ./extensions/vn-saas/
COPY --chown=node:node extensions/vn-saas/scripts ./extensions/vn-saas/scripts
COPY --chown=node:node extensions/vn-saas/src ./extensions/vn-saas/src
# The look of the shop, without the sample shoes (public/sample, seed, store.sql).
COPY --chown=node:node themes/sai/theme.json themes/sai/layouts.json ./themes/sai/
COPY --chown=node:node themes/sai/public/fonts ./themes/sai/public/fonts
COPY --chown=node:node themes/sai/src ./themes/sai/src
# Demo pages: /cloud, the pretend payment page, and the landing page as home page.
RUN cd extensions/vn-saas/src \
  && rm -r pages/frontStore/cloud ui/cloudDemo.js pages/frontStore/vnDemoPayPage 'pages/frontStore/homepage/[context]landing[auth].js' \
  && cd /app \
  && node -e "const fs = require('fs'), f = 'config/default.json', c = JSON.parse(fs.readFileSync(f)); c.system.extensions = c.system.extensions.filter(e => e.name !== 'kip-demo'); fs.writeFileSync(f, JSON.stringify(c, null, 2))" \
  && mkdir -p media data public \
  && node extensions/vn-saas/scripts/build.mjs \
  && node extensions/vn-saas/scripts/build.mjs themes/sai \
  && npm run build

FROM base
# sai: shoe store. nep: clothing store (docker-compose.nep.yml). kip: software sold by plan (docker-compose.kip.yml).
ARG THEME=sai
COPY --chown=node:node docker/vn-saas/sample-shoe-store.mjs docker/vn-saas/sample-nep-store.mjs docker/vn-saas/sample-kip-store.mjs docker/vn-saas/sample-cloud.mjs docker/vn-saas/xinvoice-mock.mjs ./
COPY --chown=node:node extensions/vn-saas ./extensions/vn-saas
# The practice software of the kip theme. Only that theme switches it on.
COPY --chown=node:node extensions/kip-demo ./extensions/kip-demo
COPY --chown=node:node themes/${THEME} ./themes/${THEME}
# Shown as the home page when HOME_PAGE=everflare.
COPY --chown=node:node landing ./landing
RUN sed -i "s/\"theme\": \"sai\"/\"theme\": \"${THEME}\"/" config/default.json \
  && if [ "$THEME" = kip ]; then sed -i "/\"name\": \"kip-demo\"/,/}/ s/\"enabled\": false/\"enabled\": true/" config/default.json; fi
# media and data become volumes; creating them here gives the volumes the right owner.
RUN mkdir -p media data public \
  && node extensions/vn-saas/scripts/build.mjs \
  && node extensions/vn-saas/scripts/build.mjs extensions/kip-demo \
  && node extensions/vn-saas/scripts/build.mjs themes/${THEME} \
  && npm run build
