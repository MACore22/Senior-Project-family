# فِراسة | Firasah

Early development build of a transparent family digital activity application. **Do not use real child data:** security controls and major features are incomplete. See [PROJECT_PROGRESS.md](PROJECT_PROGRESS.md).

To run locally, install Python 3.12 and Node.js, then in `backend` run `python -m pip install -r requirements.txt`, set `SECRET_KEY` to a long random value in your environment, run `python -m alembic upgrade head`, and then run `python -m uvicorn main:app --reload`. In `frontend`, run `npm install` and `npm run dev`. Open http://localhost:3000. SQLite is used by default for local development; `DATABASE_URL` can specify a PostgreSQL SQLAlchemy URL. No production migration setup exists yet.

The web app cannot read other applications or system-wide browsing history. Monitoring categories are disabled by default and ingestion checks the selected category. Children should be informed about any monitoring. No device companion is included.

## Offline Flutter demo

The Android apps use separate local SQLite databases. Parent: `parent@firasah.test` / `Demo@123456`; child: `child@firasah.test` / `Demo@123456`. These are public demo credentials, not production accounts. Parent child profiles and activity are fictional local demo data; they are not paired with child accounts. The child app does not monitor the device or share activity with the parent. Registration and sessions are local to the app installation. FastAPI is not needed for these Flutter flows. Uninstalling an app removes its local data.
