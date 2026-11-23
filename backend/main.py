import os
from datetime import datetime, timedelta, timezone
from typing import Literal
import jwt
from fastapi import FastAPI, Depends, HTTPException, Header, Cookie, Response
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, EmailStr, Field, field_validator
from pwdlib import PasswordHash
from sqlalchemy import create_engine, String, Integer, ForeignKey, Boolean, DateTime, Float, select
from sqlalchemy.orm import DeclarativeBase, Mapped, mapped_column, Session

DATABASE_URL = os.getenv('DATABASE_URL', 'sqlite:///./firasah.db')
SECRET = os.getenv('SECRET_KEY', '')
engine = create_engine(DATABASE_URL, connect_args={'check_same_thread': False} if DATABASE_URL.startswith('sqlite') else {})
class Base(DeclarativeBase): pass
class User(Base):
    __tablename__ = 'users'
    id: Mapped[int] = mapped_column(primary_key=True)
    email: Mapped[str] = mapped_column(String(254), unique=True, index=True)
    password: Mapped[str] = mapped_column(String(255))
class Child(Base):
    __tablename__ = 'children'
    id: Mapped[int] = mapped_column(primary_key=True)
    owner_id: Mapped[int] = mapped_column(ForeignKey('users.id'), index=True)
    name: Mapped[str] = mapped_column(String(80))
    age: Mapped[int] = mapped_column(Integer)
    screen_time: Mapped[bool] = mapped_column(Boolean, default=False)
    apps: Mapped[bool] = mapped_column(Boolean, default=False)
    websites: Mapped[bool] = mapped_column(Boolean, default=False)
    sessions: Mapped[bool] = mapped_column(Boolean, default=False)
class Activity(Base):
    __tablename__ = 'activities'
    id: Mapped[int] = mapped_column(primary_key=True)
    child_id: Mapped[int] = mapped_column(ForeignKey('children.id', ondelete='CASCADE'), index=True)
    category: Mapped[str] = mapped_column(String(20))
    minutes: Mapped[float] = mapped_column(Float)
    occurred_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    source: Mapped[str] = mapped_column(String(20))

app = FastAPI(title='Firasah API')
app.add_middleware(CORSMiddleware, allow_origins=os.getenv('FRONTEND_ORIGIN','http://localhost:3000').split(','), allow_methods=['GET','POST','PATCH','DELETE'], allow_headers=['Authorization','Content-Type'], allow_credentials=True)
hasher = PasswordHash.recommended()
def db():
    with Session(engine) as s: yield s
class Credentials(BaseModel):
    email: str
    @field_validator('email')
    @classmethod
    def validate_email(cls, value):
        value = value.strip().lower()
        if os.getenv('FIRASAH_DEMO') == '1' and value == 'parent@firasah.test': return value
        from pydantic import TypeAdapter
        return str(TypeAdapter(EmailStr).validate_python(value))
    password: str = Field(min_length=10, max_length=128)
class ChildInput(BaseModel):
    name: str = Field(min_length=1,max_length=80)
    age: int = Field(ge=1,le=17)
class Preferences(BaseModel):
    screen_time: bool = False
    apps: bool = False
    websites: bool = False
    sessions: bool = False
class ActivityInput(BaseModel):
    category: Literal['screen_time','apps','websites','sessions']
    minutes: float = Field(ge=0,le=1440)
    occurred_at: datetime
    source: Literal['demo','device']
def current_user(authorization: str = Header(default=''), firasah_session: str = Cookie(default=''), s: Session = Depends(db)):
    if not SECRET: raise HTTPException(503, 'SECRET_KEY must be configured')
    try:
        token = authorization[7:] if authorization.startswith('Bearer ') else firasah_session
        payload = jwt.decode(token, SECRET, algorithms=['HS256'])
        user = s.get(User, int(payload['sub']))
        if not user: raise ValueError()
        return user
    except (ValueError, KeyError, jwt.PyJWTError): raise HTTPException(401, 'Invalid or expired session')
def owned(s, uid, cid):
    child = s.scalar(select(Child).where(Child.id == cid, Child.owner_id == uid))
    if not child: raise HTTPException(404, 'Child not found')
    return child
def child_dict(c):
    return {'id':c.id,'name':c.name,'age':c.age,'preferences':{k:getattr(c,k) for k in ('screen_time','apps','websites','sessions')}}
@app.get('/health')
def health(): return {'status':'ok'}
@app.post('/auth/register', status_code=201)
def register(data: Credentials, s: Session = Depends(db)):
    email = data.email.lower()
    if s.scalar(select(User).where(User.email == email)): raise HTTPException(409,'Email already registered')
    s.add(User(email=email,password=hasher.hash(data.password))); s.commit()
    return {'message':'Account created'}
@app.post('/auth/login')
def login(data: Credentials, response: Response, s: Session = Depends(db)):
    user = s.scalar(select(User).where(User.email == data.email.lower()))
    if not user or not hasher.verify(data.password,user.password): raise HTTPException(401,'Invalid credentials')
    if not SECRET: raise HTTPException(503,'SECRET_KEY must be configured')
    token = jwt.encode({'sub':str(user.id),'exp':datetime.now(timezone.utc)+timedelta(hours=1)},SECRET,algorithm='HS256')
    response.set_cookie('firasah_session', token, httponly=True, secure=os.getenv('COOKIE_SECURE','1') == '1', samesite='lax', max_age=3600, path='/')
    return {'access_token':token,'token_type':'bearer'}
@app.get('/auth/me')
def me(firasah_session: str = Cookie(default=''), s: Session = Depends(db)):
    try:
        user = current_user('', firasah_session, s)
        return {'authenticated': True, 'email': user.email}
    except HTTPException:
        return {'authenticated': False}
@app.post('/auth/logout')
def logout(response: Response):
    response.delete_cookie('firasah_session', path='/')
    return {'message':'Signed out'}
@app.get('/children')
def children(u: User = Depends(current_user), s: Session = Depends(db)):
    return [child_dict(c) for c in s.scalars(select(Child).where(Child.owner_id == u.id))]
@app.post('/children',status_code=201)
def add_child(data: ChildInput, u: User = Depends(current_user), s: Session = Depends(db)):
    c=Child(owner_id=u.id,**data.model_dump()); s.add(c); s.commit(); s.refresh(c); return child_dict(c)
@app.patch('/children/{cid}/preferences')
def preferences(cid: int, data: Preferences, u: User = Depends(current_user), s: Session = Depends(db)):
    c=owned(s,u.id,cid)
    for k,v in data.model_dump().items(): setattr(c,k,v)
    s.commit(); return child_dict(c)
@app.delete('/children/{cid}',status_code=204)
def delete_child(cid: int, u: User = Depends(current_user), s: Session = Depends(db)):
    c=owned(s,u.id,cid)
    for a in s.scalars(select(Activity).where(Activity.child_id == cid)): s.delete(a)
    s.delete(c); s.commit()
@app.post('/children/{cid}/activities', status_code=201)
def ingest(cid: int, data: ActivityInput, u: User = Depends(current_user), s: Session = Depends(db)):
    c=owned(s,u.id,cid)
    if not getattr(c,data.category): raise HTTPException(403,'Monitoring category is disabled')
    a=Activity(child_id=cid,**data.model_dump()); s.add(a); s.commit(); return {'id':a.id}
@app.get('/children/{cid}/activities')
def activities(cid: int, u: User = Depends(current_user), s: Session = Depends(db)):
    owned(s,u.id,cid)
    return [{'id':a.id,'category':a.category,'minutes':a.minutes,'occurred_at':a.occurred_at,'source':a.source} for a in s.scalars(select(Activity).where(Activity.child_id == cid).order_by(Activity.occurred_at.desc()).limit(500))]
