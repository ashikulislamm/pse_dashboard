
# Dependencies
FROM node:22-alpine AS deps
WORKDIR /app

COPY package.json package-lock.json .npmrc ./

RUN echo "=== Docker dependency versions ===" \
    && node --version \
    && npm --version \
    && echo "=== Docker package file hashes ===" \
    && sha256sum package.json package-lock.json \
    && echo "=== Lockfile dependency entries ===" \
    && grep -n '"node_modules/ajv"\|"node_modules/picomatch"' package-lock.json \
    && npm ci --include=optional

# Build the application
FROM node:22-alpine AS builder
WORKDIR /app

COPY --from=deps /app/node_modules ./node_modules
COPY . .

ENV NEXT_TELEMETRY_DISABLED=1

RUN npm run build

# Production runtime
FROM node:22-alpine AS runner
WORKDIR /app

ENV NODE_ENV=production
ENV NEXT_TELEMETRY_DISABLED=1
ENV PORT=3000
ENV HOSTNAME=0.0.0.0

RUN addgroup --system --gid 1001 nodejs \
    && adduser --system --uid 1001 nextjs

COPY --from=builder --chown=nextjs:nodejs /app/public ./public
COPY --from=builder --chown=nextjs:nodejs /app/.next/standalone ./
COPY --from=builder --chown=nextjs:nodejs /app/.next/static ./.next/static

USER nextjs

EXPOSE 3000

CMD ["node", "server.js"]
