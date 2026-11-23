# Architecture

## Intended stack

A Next.js TypeScript frontend communicates over HTTPS with a FastAPI service backed by PostgreSQL. SQLAlchemy and Alembic manage persistence and migrations. The frontend is an installable PWA; its service worker must never cache authenticated API responses or sensitive child data.

```mermaid
flowchart LR
  P[Parent PWA] -->|authenticated HTTPS| API[FastAPI]
  D[Transparent future Android companion] -->|scoped device credential| API
  API --> DB[(PostgreSQL)]
  API --> AI[Per-child analysis]
  AI --> DB
```

## Privacy boundary

Every child resource must be scoped to the authenticated parent in the database query. Categories default to disabled, and ingestion must check the current category preference server-side. Store consent and transparency records. Never collect private messages, passwords, keystrokes, recordings, or private browsing content. Device credentials must be scoped and revocable. Exports and deletion must include derived models, reports, and alerts.

## Analytics

Train a separate Isolation Forest per child on an adequately sized historical window. Build daily features from consented data, distinguish weekday from weekend, and evaluate held-out data. Insufficient history must produce an explicit no-baseline state. Combine anomaly scores with documented configurable rules; explanations must describe baseline, observation, factors, and uncertainty. An anomaly does not establish harm. Do not deserialize untrusted model files.

## Platform limitations

A PWA cannot read system-wide usage or complete browser history. Android integration would require a separate visible companion with supported permissions and clear disclosure. iOS does not offer a general-purpose equivalent to unrestricted system-wide collection; any future integration must be designed around Apple's available APIs and entitlements. Simulated data must be labeled everywhere it appears.
