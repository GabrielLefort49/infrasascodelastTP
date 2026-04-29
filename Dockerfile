FROM node:18-bookworm-slim

WORKDIR /app

COPY code-inspect/resources/codebase_partner/package*.json ./

RUN npm ci \
    && npm install aws aws-sdk

COPY code-inspect/resources/codebase_partner/ ./

ENV APP_PORT=3000

EXPOSE 3000

CMD ["node", "index.js"]
