# Web development

Source-only MVP. No dependency installation, build or runtime verification performed yet.

Tomorrow, from backend: create a Python virtual environment, install requirements.txt, run python -m pytest, then python -m uvicorn app.main:app --reload. From frontend: npm install, npm run build, npm run dev. Node 22 recommended. Copy frontend/.env.example to .env.local if needed. Backend reads process environment (not .env automatically).

Default mode is a deliberately small illustrative dataset, not warehouse results. To use the actual synthetic warehouse export, set ANALYTICS_CSV to a local CSV exported from viz.WeatherOverview, with original column names and ISO FullDate. Restart the API after replacing the file. Export and reconciliation remain pending. CSV is read into memory and cached; this MVP is not a production database serving layer.

API: GET /health, /api/v1/metadata, /api/v1/dashboard?year=2024&province=Kabul. Rainfall is a sum; other weather metrics use sums divided by valid counts. No SQL connection is needed for demo mode.

Deployment: frontend root frontend (Vite build, dist output); backend root backend (pip install -r requirements.txt, uvicorn app.main:app --host 0.0.0.0 --port $PORT). Set VITE_API_URL and CORS_ORIGINS to actual deployment URLs. Do not deploy unreviewed exports. No hosting resources created.
