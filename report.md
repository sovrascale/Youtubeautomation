# YouTube Automation Studio — Implementation & Status Report

**Date:** 2026-12-18  
**Live Studio URL:** https://automation.sovrascale.com/  
**GitHub Repository:** https://github.com/sovrascale/Youtubeautomation (`master`)  
**GCP Project:** `project-ebcfbebf-b0f9-4a1a-b31` (`us-central1`)

---

## 1. Deployed Services & Infrastructure

| Component | Details |
| :--- | :--- |
| **Cloud Run Studio (`youtube-automation-agent`)** | Revision `youtube-automation-agent-00026-rmj` (`8` CPUs, `16 GiB` RAM, `900s` timeout, `--concurrency=250`, `--min-instances=1 --max-instances=1`) |
| **Custom Domain** | `automation.sovrascale.com` (`CNAME` -> `ghs.googlehosted.com`, HTTP 200 over HTTPS) |
| **Voiceover GPU Service (`voxcpm-tts`)** | Cloud Run L4 GPU (`https://voxcpm-tts-771656491942.us-central1.run.app/v1`), repo at `sovrascale/voxcpm` |
| **AI Video Generation** | **Google Veo 3.1** (`veo-3.1-fast-generate-001`, 50 RPM quota in `us-central1`) via Vertex AI |
| **Fallback Stock Media** | **Pixabay** (`PIXABAY_API_KEY` configured, `STOCK_BROLL_ENABLED=true`, free 100 req/60s) |
| **LLM Scripting / SEO** | OmniRoute (`https://router.sovrascale.com/v1`, `auto/gpt`) |
| **Audio Narration & Mastering** | `edge-tts` (`en-US-AndrewNeural`), offline `piper-tts` (`en_US-ryan-high.onnx`), FFmpeg `loudnorm=I=-14:TP=-1.5:LRA=11` + `sidechaincompress` |
| **CI/CD Pipeline** | `.github/workflows/deploy.yml` (triggers on push to `master`/`main` -> `gcloud run deploy --source .`) |

---

## 2. Key Code Changes Implemented

1. **Google Veo 3.1 Provider (`utils/video-providers.js`)**
   - Added `VeoProvider` (`veo-3.1-fast-generate-001`) using `@google/genai` (`ai.models.generateVideos` + `ai.operations.getVideosOperation`).
   - Added `GenerateVideosOperation` instance tracking (`this.operations`) in `getTask()` to fix `operation._fromAPIResponse is not a function` during polling.
   - Registered `'veo'` first in `DEFAULT_PROVIDER_ORDER` and `VideoProviderRegistry`.

2. **Cloud Run 32 MiB Streaming Fix (`index.js`)**
   - Added `sendMediaFile()` serving `206 Partial Content` in **4 MiB byte-range chunks** for `.mp4`, `.webm`, and `.mov` routes (`/api/content/:productionId/asset/:kind`, `/scenes/:sceneId/asset`, and `/shorts/:clipId/asset/:kind`), eliminating Cloud Run HTTP/1 `32 MiB` HTTP 500 preview/download failures.

3. **FFmpeg Aspect Ratio & Pixabay Fallback Fixes (`utils/ai-video-generator.js`)**
   - Updated `renderMediaTimeline()` to use `scale=1920:1080:force_original_aspect_ratio=increase,crop=1920:1080,setsar=1` so moving clips stitch cleanly without `SAR` mismatch errors.
   - Increased `stockBRoll` clip limit from `6` to `12` (`Math.min(12, Math.max(2, prompts.length))`).
   - Added Pixabay photo fallback in `generateVisualAssets()` and `generateThumbnail()` when Vertex AI image models return `404`.

4. **Container & CI/CD (`Dockerfile`, `.github/workflows/deploy.yml`)**
   - Installed `python3`, `edge-tts`, and offline `piper-tts` (`en_US-ryan-high.onnx`) in `Dockerfile`.
   - Added `.github/workflows/deploy.yml` for automated Cloud Run builds/deployments.

---

## 3. Latest Verified Render (`youtube-automation-agent-00026-rmj`)

- **Title:** `How Deep Ocean Submarines Reach the Mariana Trench | Deep Sea Tech Explained`
- **Production ID:** `prod_1797603474414_3nea0xhuv2g_yqg9i8w051h`
- **Output MP4:** `1920x1080`, `34,137,986` bytes (~32.56 MiB), `requestedProvider: "veo"`, `actualProvider: "veo"`, `model: "veo-3.1-fast-generate-001"`, `mode: "hybrid"`, **7/7** 8-second Veo 3.1 clips stitched.
- **Narration:** `edge_tts` (`en-US-AndrewNeural`, `4:45`, `status: "ready"`, `intentionalSilence: false`).
- **Browser Verification:** HTML5 `<video>` preview in **Review studio → Details** streams and seeks cleanly (`HTTP 206`), and **9/9 scenes** render with zero broken images.
- **Quality Checks:** `11/12` passed (`92%`); only `provenance` (`10 factual claims still require evidence review`) remains for human sign-off.

---

## 4. Remaining Backlog & Next Steps

1. **Publish Current Video:** In `https://automation.sovrascale.com/` → **Review studio → Evidence**, approve/waive the 10 pending claims, check **Facts and claims reviewed** + **Media rights confirmed** in **Details**, and click **Approve & schedule**.
2. **YouTube OAuth:** Connect a YouTube channel under **Channel setup** (currently `YouTube disconnected`).
3. **Audio Playback Check:** Verify local MP4 audio playback via **Download MP4** (to isolate browser/voice-call mute vs. container audio).
4. **GitHub Actions Secret:** Add `GCP_SA_KEY` in `sovrascale/Youtubeautomation` → **Settings → Secrets and variables → Actions** to enable auto-deploy on push.
5. **External Orchestration & Next Enhancements:**
   - Wire **n8n** (`Schedule` / `Google Sheets` -> `POST https://automation.sovrascale.com/api/content/generate` with `x-api-key`).
   - Evaluate `OpenMontageInc/OpenMontage` + `remotion-dev/remotion` integration for React-based motion graphics.
   - Optionally set `--min-instances=0` on Cloud Run between runs to eliminate idle compute billing.
