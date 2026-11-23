import os
import tempfile
os.environ['SECRET_KEY'] = 'test-only-secret-not-for-production'
os.environ['DATABASE_URL'] = 'sqlite:///' + tempfile.mktemp(suffix='.db').replace('\\','/')
from fastapi.testclient import TestClient
from main import app, Base, engine
Base.metadata.create_all(engine)
from analysis import analyze_daily

client = TestClient(app)
def account(email):
    credentials={'email':email,'password':'long-password-123'}
    assert client.post('/auth/register',json=credentials).status_code == 201
    token=client.post('/auth/login',json=credentials).json()['access_token']
    return {'Authorization':'Bearer '+token}

def test_ownership_and_consent():
    first=account('first@example.com'); second=account('second@example.com')
    child=client.post('/children',headers=first,json={'name':'Test','age':12}).json()
    cid=child['id']
    assert not any(child['preferences'].values())
    assert client.get(f'/children/{cid}/activities',headers=second).status_code == 404
    activity={'category':'screen_time','minutes':60,'occurred_at':'2026-01-01T12:00:00Z','source':'demo'}
    assert client.post(f'/children/{cid}/activities',headers=first,json=activity).status_code == 403
    assert client.patch(f'/children/{cid}/preferences',headers=first,json={'screen_time':True}).status_code == 200
    assert client.post(f'/children/{cid}/activities',headers=first,json=activity).status_code == 201
    assert client.get(f'/children/{cid}/activities',headers=first).json()[0]['source'] == 'demo'
    assert client.delete(f'/children/{cid}',headers=first).status_code == 204
    assert client.get(f'/children/{cid}/activities',headers=first).status_code == 404

def test_analysis_requires_history():
    assert analyze_daily([30]*14)['status'] == 'insufficient_data'
    result=analyze_daily([50,55,60,65,70,55,65,60,50,70,55,60,65,70,300])
    assert result['status'] == 'ready'
    assert result['observed_minutes'] == 300
