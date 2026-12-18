---
name: youtube-automation-studio
description: Analyze, operate, debug, and deploy the YouTube Automation Studio (Google Veo 3.1, Pixabay fallback, Edge/Piper TTS, FFmpeg mastering, and Cloud Run 206 streaming).
---

# YouTube Automation Studio Skill

Use this skill when inspecting, debugging, triggering renders on, or deploying the YouTube Automation Studio at `https://automation.sovrascale.com/`.

## 1. Repository & Service Map

- **Local Workspace:** `C:\Users\Macbook\.openmausbot\workspaces\c6b7870e-becd-4ee0-ad22-26db5f5aaa65\repo`
- **GitHub Remote:** `git@github.com:sovrascale/Youtubeautomation.git` (`master`)
- **Cloud Run Service:** `youtube-automation-agent` in `us-central1` (project `project-ebcfbebf-b0f9-4a1a-b31`)
- **Voice GPU Service:** `voxcpm-tts` (`https://voxcpm-tts-771656491942.us-central1.run.app/v1`)
- **Key Source Files:**
  - `index.js` — Express API, dashboard routes, `sendMediaFile()` (4 MiB `206 Partial Content` video streaming)
  - `utils/video-providers.js` — `VeoProvider` (`veo-3.1-fast-generate-001`), `SeedanceProvider`, `WanProvider`, `VideoProviderRegistry`
  - `utils/ai-video-generator.js` — `generateVisualAssets()`, `generateVideo()`, `renderMediaTimeline()`, `addAudioToVideo()`
  - `utils/stock-broll-service.js` — `StockBRollService` (Pixabay video/photo search & caching)
  - `utils/audio-mastering-service.js` — FFmpeg `-14 LUFS` loudnorm & sidechain ducking
  - `.github/workflows/deploy.yml` — Cloud Run CI/CD workflow

## 2. Operational Commands (Windows PowerShell)

### Check Cloud Run App Logs
```powershell
& "C:\Users\Macbook\AppData\Local\Google\Cloud SDK\google-cloud-sdk\bin\gcloud.cmd" logging read `
  'resource.type="cloud_run_revision" AND resource.labels.service_name="youtube-automation-agent" AND NOT logName:"requests"' `
  --project=project-ebcfbebf-b0f9-4a1a-b31 --limit=30 --format="value(timestamp,severity,textPayload)"
```

### Trigger or Inspect a Production via API
```powershell
$headers = @{ "x-api-key" = "<API_KEY>" }
Invoke-RestMethod -Headers $headers -Uri "https://automation.sovrascale.com/api/content/<PRODUCTION_ID>?workspace=deep-ocean-science"
```

### Deploy Manually to Cloud Run
```powershell
& "C:\Users\Macbook\AppData\Local\Google\Cloud SDK\google-cloud-sdk\bin\gcloud.cmd" run deploy youtube-automation-agent `
  --source "C:\Users\Macbook\.openmausbot\workspaces\c6b7870e-becd-4ee0-ad22-26db5f5aaa65\repo" `
  --region=us-central1 --project=project-ebcfbebf-b0f9-4a1a-b31 --quiet
```

### Scale to Zero (Pause Idle Compute Billing)
```powershell
& "C:\Users\Macbook\AppData\Local\Google\Cloud SDK\google-cloud-sdk\bin\gcloud.cmd" run services update youtube-automation-agent `
  --region=us-central1 --project=project-ebcfbebf-b0f9-4a1a-b31 --min-instances=0
```

## 3. Troubleshooting Checklist

1. **Preview unavailable / HTTP 500 on MP4:** Cloud Run HTTP/1 rejects responses >32 MiB. Verify `sendMediaFile()` in `index.js` is returning `206 Partial Content` with `4 MiB` chunks.
2. **Veo 3.1 polling error (`operation._fromAPIResponse is not a function`):** Ensure `VeoProvider.getTask()` passes a `GenerateVideosOperation` instance (not a plain `{ name }` object) to `operations.getVideosOperation()`.
3. **FFmpeg `concat` SAR mismatch:** Ensure `renderMediaTimeline()` includes `setsar=1` after `scale`/`crop`.
4. **Approve & schedule HTTP 409 (`provenance`):** Resolve all pending claims in **Review studio → Evidence** (`Supported` / `Waived with note` / `Remove`), click **Save evidence review**, then check **Facts and claims reviewed** and **Media rights confirmed** in **Details**.
5. **Ephemeral SQLite reset:** Cloud Run uses local `/app/data` SQLite storage; deploying a new revision resets workspaces unless backed by persistent storage.
