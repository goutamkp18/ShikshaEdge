# ElevenLabs Offline Revision Lecture Audio Guide

## 1. Scope & Cost-Saving Rules
- **Revision Lectures Only**: ElevenLabs is used exclusively for the **72 chapter revision lectures** across Classes 3–7 in **English (`en`)**, **Kannada (`kn`)**, and **Hindi (`hi`)** (= **216 audio files**).
- **Zero Quiz Audio**: Quiz questions, options, hints, and explanations never use ElevenLabs TTS.
- **Zero Runtime API Calls**: The Android APK plays downloaded local `.mp3` files offline via `just_audio` (`AudioService`) and never embeds or calls any ElevenLabs API key.

## 2. Environment Setup
1. Install audio Python dependencies:
   ```powershell
   pip install -r requirements-audio.txt
   ```
2. Create `D:\ShikshaEdge\.env` (gitignored, never committed):
   ```env
   ELEVENLABS_API_KEY=your_elevenlabs_api_key_here
   ```

## 3. Extract Scripts & Estimate Credits (Free / Offline)
```powershell
python scripts/extract_revision_scripts.py
python scripts/estimate_audio_credits.py
```
- Scripts are saved as UTF-8 `.txt` files under `narration_scripts/revision_lectures/<class>/<subject>/<chapter>/<lang>.txt`.

## 4. Dry-Run & Pilot Generation (Class 3 Chapter 1)
1. Preview without consuming credits:
   ```powershell
   python scripts/generate_revision_audio.py --chapter c03_math_ch01 --dry-run
   ```
2. After reviewing the scripts & credit estimate, generate the 3 pilot MP3s:
   ```powershell
   python scripts/generate_revision_audio.py --chapter c03_math_ch01
   ```
3. Verify MP3 integrity:
   ```powershell
   python scripts/verify_revision_audio.py
   ```

## 5. Full Generation & v1.2.0 Bundle Packaging
1. Generate all remaining audio (resumable, cached by `script_sha256`, capped at 90% of 132,000 credits):
   ```powershell
   python scripts/generate_revision_audio.py --max-credits 118800
   python scripts/verify_revision_audio.py --all
   ```
2. Build `v1.2.0` audio-enabled bundles (preserving `v1.0.0` and `v1.1.0`):
   ```powershell
   python scripts/generate_bundles.py --version 1.2.0 data.class_03 data.class_04 data.class_05 data.class_06 data.class_07
   ```
3. Upload `bundles/class_03_v1.2.0.zip`..`class_07_v1.2.0.zip` to Supabase Storage bucket `curriculum-bundles` at `class_0X/v1.2.0/class_0X.zip` and update `public.content_bundles` with the SHA-256 hashes from `bundles/publication_metadata_v1.2.0.json`.
