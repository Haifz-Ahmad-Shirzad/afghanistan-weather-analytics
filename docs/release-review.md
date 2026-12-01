# Web MVP release review

Scope: source-level review of the web MVP and configuration changes, not a full audit of historical SQL. No local dependencies installed, no SQL executed. CI is manual to respect deferred installation. The merge is authorized for a demonstration release, not a production certification.

Deployment: Render backend first, then Vercel Vite frontend with root frontend, VITE_API_URL set to HTTPS backend URL, CORS_ORIGINS set to actual frontend origin. Without API configuration the frontend displays a configuration error. Do not publish unreconciled exports. The demo covers four provinces only.

Remaining gates: run CI, generate lockfile after npm install, verify browser behavior, check all five measure totals independently, verify warehouse export, privacy review, fresh database reconstruction. No blanket license assigned. See known issues and execution manifest.
