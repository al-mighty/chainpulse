FROM node:22-alpine AS base
RUN corepack enable && corepack prepare pnpm@9.15.0 --activate
WORKDIR /app

COPY package.json pnpm-workspace.yaml pnpm-lock.yaml turbo.json tsconfig.base.json ./
COPY packages/sdk/package.json packages/sdk/
COPY packages/backend/package.json packages/backend/

FROM base AS build
RUN pnpm install --frozen-lockfile --filter @chainpulse/sdk --filter @chainpulse/backend
COPY packages/sdk packages/sdk
COPY packages/backend packages/backend
RUN pnpm --filter @chainpulse/sdk build && pnpm --filter @chainpulse/backend build

FROM base AS production
RUN pnpm install --prod --frozen-lockfile --filter @chainpulse/sdk --filter @chainpulse/backend && find node_modules -type f \( -name '*.d.ts' -o -name '*.map' \) -delete

FROM node:22-alpine
WORKDIR /app
ENV NODE_ENV=production
# Preserve workspace symlinks to the SDK and the shared pnpm store.
COPY --from=production /app/node_modules ./node_modules
COPY --from=production /app/packages ./packages
COPY --from=build /app/packages/sdk/dist ./packages/sdk/dist
COPY --from=build /app/packages/backend/dist ./packages/backend/dist
USER node
EXPOSE 3001
CMD ["node", "packages/backend/dist/main.js"]
