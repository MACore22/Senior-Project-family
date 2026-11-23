# فِراسة | Firasah

Early development build of a transparent family digital activity application. **Do not use real child data:** security controls and major features are incomplete. See [PROJECT_PROGRESS.md](PROJECT_PROGRESS.md).

To run locally, install Python 3.12 and Node.js, then in `backend` run `python -m pip install -r requirements.txt`, set `SECRET_KEY` to a long random value in your environment, run `python -m alembic upgrade head`, and then run `python -m uvicorn main:app --reload`. In `frontend`, run `npm install` and `npm run dev`. Open http://localhost:3000. SQLite is used by default for local development; `DATABASE_URL` can specify a PostgreSQL SQLAlchemy URL. No production migration setup exists yet.

The web app cannot read other applications or system-wide browsing history. Monitoring categories are disabled by default and ingestion checks the selected category. Children should be informed about any monitoring. No device companion is included.
