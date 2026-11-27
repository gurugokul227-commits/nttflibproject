# NTTF BookSphere Admin — Flutter Web PWA & Vercel Deployment Guide

## 1. Vercel Project Configuration

This repository supports deploying either from the **repository root** or with **Root Directory** set to `flutter_admin_app`:

### Option A — Root Directory set to `flutter_admin_app` (Recommended)
- **Framework Preset**: `Other`
- **Root Directory**: `flutter_admin_app`
- **Build Command**: `bash scripts/vercel_build.sh` (auto-read from `flutter_admin_app/vercel.json`)
- **Output Directory**: `build/web`
- **Install Command**: `true`

### Option B — Root Directory left at `.` (Repository Root)
- **Framework Preset**: `Other`
- **Build Command**: `cd flutter_admin_app && bash scripts/vercel_build.sh` (auto-read from root `vercel.json`)
- **Output Directory**: `flutter_admin_app/build/web`
- **Install Command**: `true`

`scripts/vercel_build.sh` automatically installs Flutter `3.47.9` (if not already present), runs `flutter pub get` and `flutter build web --release`, and executes `scripts/generate_sw_manifest.mjs` to stamp `build/web/sw.js` with a unique build hash and precache manifest.

## 2. Required Firebase Web Configuration

1. Open **Firebase Console** (`lib-proj-f525c`) → **Authentication** → **Settings** → **Authorized domains**.
2. Add your deployed Vercel domains:
   - Your production domain (e.g., `your-project.vercel.app`)
   - Any custom domain you attach in Vercel.
3. Ensure **Google** sign-in provider is enabled under **Authentication → Sign-in method**.

## 3. Supabase & Firebase Storage (PDF / Document Previews)

- Course materials and Story/Comic PDFs are stored in Supabase bucket `course-materials`.
- For in-app web PDF rendering via `SfPdfViewer` (`pdf.js`), ensure Supabase Storage allows CORS `GET` requests from your Vercel origin (`https://your-project.vercel.app`) if viewing private/restricted buckets, or keep the public bucket policy enabled as currently configured.

## 4. Security & AI Assistant Backend

- `Admin/Admin(AI).py` reads `GEMINI_API_KEY_1..5` and `GROQ_API_KEY_1..5` from environment variables or `.env` (`.env` is gitignored).
- Never embed Groq or Gemini API keys inside `flutter_admin_app/lib/` or `flutter_admin_app/web/`.
- Host `Admin(AI).py` on a separate HTTPS backend and configure its URL in the app if you want the Library AI Assistant accessible from the public Vercel deployment.

