FROM node:20-bookworm-slim

ENV NODE_ENV=production \
    HOST=0.0.0.0 \
    PORT=3456 \
    PLAYWRIGHT_BROWSERS_PATH=/ms-playwright

WORKDIR /app

# Install Chromium runtime deps, FFmpeg, Edge-TTS, and offline Piper TTS so slideshow rendering, kinetic captions, Shorts, and human-like neural TTS work out of the box
RUN apt-get update && apt-get install -y --no-install-recommends \
    ffmpeg \
    ca-certificates \
    curl \
    fonts-liberation \
    fonts-dejavu-core \
    python3 \
    python3-pip \
    && pip3 install --no-cache-dir --break-system-packages edge-tts piper-tts \
    && mkdir -p /app/models/piper \
    && curl -fsSL -L "https://huggingface.co/rhasspy/piper-voices/resolve/main/en/en_US/ryan/high/en_US-ryan-high.onnx" -o /app/models/piper/en_US-ryan-high.onnx \
    && curl -fsSL -L "https://huggingface.co/rhasspy/piper-voices/resolve/main/en/en_US/ryan/high/en_US-ryan-high.onnx.json" -o /app/models/piper/en_US-ryan-high.onnx.json \
    && rm -rf /var/lib/apt/lists/*

COPY package.json package-lock.json ./
RUN npm ci --omit=dev && npx playwright install chromium --with-deps

COPY . .

RUN mkdir -p /app/data /app/config /app/logs /app/uploads /app/temp

EXPOSE 3456

HEALTHCHECK --interval=30s --timeout=5s --start-period=20s --retries=3 \
  CMD curl -fsS http://127.0.0.1:${PORT}/health || exit 1

CMD ["node", "index.js"]
