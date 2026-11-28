# ===== Build stage =====
FROM node:22-alpine AS builder

WORKDIR /app

RUN apk upgrade --no-cache

COPY package*.json ./
RUN npm ci --ignore-scripts

COPY . .
RUN npm run build
RUN npm prune --omit=dev --ignore-scripts


# ===== Production stage =====
FROM node:22-alpine
LABEL org.opencontainers.image.source="https://github.com/flamy-studio/flamy-mark" \
      org.opencontainers.image.licenses="MPL-2.0"

WORKDIR /app

# Refresh Alpine packages and keep only the Node runtime, not package managers.
RUN apk upgrade --no-cache \
    && apk add --no-cache dumb-init \
    && rm -rf /usr/local/lib/node_modules/npm /usr/local/lib/node_modules/corepack \
       /usr/local/bin/npm /usr/local/bin/npx /usr/local/bin/corepack \
       /usr/local/bin/yarn /usr/local/bin/yarnpkg /usr/local/bin/pnpm /usr/local/bin/pnpx \
       /opt/yarn-v*

# Create non-root user
RUN addgroup -g 1001 -S flamy && adduser -S -u 1001 -G flamy flamy

# Copy only necessary files
COPY --from=builder /app/dist ./dist
COPY --from=builder /app/node_modules ./node_modules
COPY --from=builder /app/views ./views
COPY --from=builder /app/public ./public
COPY --from=builder /app/locales ./locales
COPY --from=builder /app/package.json ./
COPY --from=builder /app/LICENSE ./LICENSE
COPY --from=builder /app/licenses ./licenses

# Create logs directory
RUN mkdir -p logs && chown -R flamy:flamy /app

USER flamy

ENV NODE_ENV=production
ENV PORT=3000

EXPOSE 3000

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
  CMD wget -qO- http://127.0.0.1:3000/readyz || exit 1

ENTRYPOINT ["dumb-init", "--"]
CMD ["node", "dist/server.js"]
