from __future__ import annotations
import os, uuid, hashlib, base64, secrets, hmac, json
from datetime import datetime, date, timedelta, timezone
from decimal import Decimal, InvalidOperation
from typing import Optional
from fastapi import FastAPI, Depends, HTTPException, Request
from fastapi.responses import FileResponse
from fastapi.staticfiles import StaticFiles
from sqlalchemy import create_engine, String, Boolean, Date, DateTime, Numeric, Text, ForeignKey, UniqueConstraint, CheckConstraint, Index, select, func
from sqlalchemy.orm import DeclarativeBase, Mapped, mapped_column, sessionmaker, Session
from sqlalchemy.exc import IntegrityError
from pydantic import BaseModel, Field
from dotenv import load_dotenv

ROOT=os.path.dirname(os.path.dirname(__file__)); load_dotenv(os.path.join(ROOT,'.env'))
DATABASE_URL=os.getenv('DATABASE_URL',''); SECRET_KEY=os.getenv('APP_SECRET_KEY','')
SESSION_DAYS=int(os.getenv('SESSION_DAYS','14'))
if not DATABASE_URL: raise RuntimeError('Configure DATABASE_URL no arquivo .env')
if len(SECRET_KEY)<32: raise RuntimeError('APP_SECRET_KEY deve possuir pelo menos 32 caracteres')
engine=create_engine(DATABASE_URL,pool_pre_ping=True,pool_recycle=1800)
SessionLocal=sessionmaker(bind=engine,autoflush=False,expire_on_commit=False)
SCHEMA='cg2'
class Base(DeclarativeBase): pass
def uid(): return str(uuid.uuid4())
def now(): return datetime.now(timezone.utc)
def gas_hash(password,salt):
    v=base64.urlsafe_b64encode(hashlib.sha256((str(salt)+'\0'+str(password)).encode()).digest()).decode()
    for _ in range(1200): v=base64.urlsafe_b64encode(hashlib.sha256((str(salt)+'\0'+v+'\0'+str(password)).encode()).digest()).decode()
    return v
def verify_password(p,u):
    if u.password_scheme=='gas_sha256_1200': return hmac.compare_digest(gas_hash(p,u.password_salt),u.password_hash)
    try:
        v=base64.urlsafe_b64encode(hashlib.scrypt(p.encode(),salt=bytes.fromhex(u.password_salt),n=2**14,r=8,p=1)).decode()
        return hmac.compare_digest(v,u.password_hash)
    except Exception: return False
def hash_password(p):
    salt=secrets.token_hex(16); digest=base64.urlsafe_b64encode(hashlib.scrypt(p.encode(),salt=bytes.fromhex(salt),n=2**14,r=8,p=1)).decode(); return salt,digest

class User(Base):
    __tablename__='users'; __table_args__={'schema':SCHEMA}
    id:Mapped[str]=mapped_column(String(64),primary_key=True); name:Mapped[str]=mapped_column(String(180)); login:Mapped[str]=mapped_column(String(100),unique=True,index=True); password_salt:Mapped[str]=mapped_column(String(128)); password_hash:Mapped[str]=mapped_column(String(256)); password_scheme:Mapped[str]=mapped_column(String(24)); profile:Mapped[str]=mapped_column(String(40),default='OPERADOR'); active:Mapped[bool]=mapped_column(Boolean,default=True); first_access:Mapped[bool]=mapped_column(Boolean,default=False); created_at:Mapped[Optional[datetime]]=mapped_column(DateTime(timezone=True)); updated_at:Mapped[Optional[datetime]]=mapped_column(DateTime(timezone=True))
class UserPreference(Base):
    __tablename__='user_preferences'; __table_args__={'schema':SCHEMA}
    user_id:Mapped[str]=mapped_column(ForeignKey(f'{SCHEMA}.users.id',ondelete='CASCADE'),primary_key=True)
    theme:Mapped[str]=mapped_column(String(20),default='areia')
    updated_at:Mapped[datetime]=mapped_column(DateTime(timezone=True),default=now,onupdate=now)

class SessionRow(Base):
    __tablename__='sessions'; __table_args__={'schema':SCHEMA}
    token_hash:Mapped[str]=mapped_column(String(64),primary_key=True); user_id:Mapped[str]=mapped_column(ForeignKey(f'{SCHEMA}.users.id',ondelete='CASCADE')); expires_at:Mapped[datetime]=mapped_column(DateTime(timezone=True)); revoked:Mapped[bool]=mapped_column(Boolean,default=False)
class Route(Base):
    __tablename__='routes'; __table_args__={'schema':SCHEMA}
    id:Mapped[str]=mapped_column(String(36),primary_key=True,default=uid); name:Mapped[str]=mapped_column(String(100),unique=True); active:Mapped[bool]=mapped_column(Boolean,default=True)
class School(Base):
    __tablename__='schools'; __table_args__={'schema':SCHEMA}
    id:Mapped[str]=mapped_column(String(36),primary_key=True,default=uid); name:Mapped[str]=mapped_column(String(220),unique=True); kind:Mapped[str]=mapped_column(String(20),default='ESCOLA'); route_id:Mapped[str]=mapped_column(ForeignKey(f'{SCHEMA}.routes.id',ondelete='RESTRICT')); active:Mapped[bool]=mapped_column(Boolean,default=True)
class Product(Base):
    __tablename__='products'; __table_args__={'schema':SCHEMA}
    id:Mapped[str]=mapped_column(String(36),primary_key=True,default=uid); name:Mapped[str]=mapped_column(String(220),unique=True); unit:Mapped[str]=mapped_column(String(30)); safe_monthly:Mapped[Decimal]=mapped_column(Numeric(14,3),default=0); safe_weekly:Mapped[Decimal]=mapped_column(Numeric(14,3),default=0); manual_weekly:Mapped[Optional[Decimal]]=mapped_column(Numeric(14,3)); active:Mapped[bool]=mapped_column(Boolean,default=True)
class Contract(Base):
    __tablename__='contracts'; __table_args__={'schema':SCHEMA}
    id:Mapped[str]=mapped_column(String(36),primary_key=True,default=uid); number:Mapped[str]=mapped_column(String(120),unique=True); supplier:Mapped[Optional[str]]=mapped_column(String(220)); start_date:Mapped[date]=mapped_column(Date); end_date:Mapped[date]=mapped_column(Date); status:Mapped[str]=mapped_column(String(20),default='VIGENTE'); notes:Mapped[Optional[str]]=mapped_column(Text); created_at:Mapped[datetime]=mapped_column(DateTime(timezone=True),default=now)
class ContractItem(Base):
    __tablename__='contract_items'; __table_args__=(UniqueConstraint('contract_id','product_id',name='uq_cg2_contract_product'),CheckConstraint('quantity>0'),{'schema':SCHEMA})
    id:Mapped[str]=mapped_column(String(36),primary_key=True,default=uid); contract_id:Mapped[str]=mapped_column(ForeignKey(f'{SCHEMA}.contracts.id',ondelete='RESTRICT')); product_id:Mapped[str]=mapped_column(ForeignKey(f'{SCHEMA}.products.id',ondelete='RESTRICT')); quantity:Mapped[Decimal]=mapped_column(Numeric(14,3))
class Batch(Base):
    __tablename__='receipt_batches'; __table_args__={'schema':SCHEMA}
    id:Mapped[str]=mapped_column(String(36),primary_key=True,default=uid); idempotency_key:Mapped[str]=mapped_column(String(80),unique=True); route_id:Mapped[Optional[str]]=mapped_column(ForeignKey(f'{SCHEMA}.routes.id',ondelete='RESTRICT')); contract_id:Mapped[str]=mapped_column(ForeignKey(f'{SCHEMA}.contracts.id',ondelete='RESTRICT')); received_on:Mapped[date]=mapped_column(Date); user_id:Mapped[str]=mapped_column(ForeignKey(f'{SCHEMA}.users.id')); mode:Mapped[str]=mapped_column(String(20)); created_at:Mapped[datetime]=mapped_column(DateTime(timezone=True),default=now); note:Mapped[Optional[str]]=mapped_column(Text)
class Receipt(Base):
    __tablename__='receipts'; __table_args__=(CheckConstraint('quantity>0'),Index('ix_cg2_receipt_contract_product','contract_id','product_id'),{'schema':SCHEMA})
    id:Mapped[str]=mapped_column(String(36),primary_key=True,default=uid); batch_id:Mapped[str]=mapped_column(ForeignKey(f'{SCHEMA}.receipt_batches.id',ondelete='RESTRICT')); contract_id:Mapped[str]=mapped_column(ForeignKey(f'{SCHEMA}.contracts.id',ondelete='RESTRICT')); product_id:Mapped[str]=mapped_column(ForeignKey(f'{SCHEMA}.products.id',ondelete='RESTRICT')); school_id:Mapped[str]=mapped_column(ForeignKey(f'{SCHEMA}.schools.id',ondelete='RESTRICT')); quantity:Mapped[Decimal]=mapped_column(Numeric(14,3)); notes:Mapped[Optional[str]]=mapped_column(Text)
class UserSetting(Base):
    __tablename__='user_settings'; __table_args__={'schema':SCHEMA}
    user_id:Mapped[str]=mapped_column(ForeignKey(f'{SCHEMA}.users.id',ondelete='CASCADE'),primary_key=True)
    settings_json:Mapped[str]=mapped_column(Text,default='{}')
    updated_at:Mapped[datetime]=mapped_column(DateTime(timezone=True),default=now,onupdate=now)

class Audit(Base):
    __tablename__='audit_log'; __table_args__={'schema':SCHEMA}
    id:Mapped[str]=mapped_column(String(36),primary_key=True,default=uid); user_id:Mapped[Optional[str]]=mapped_column(String(36)); action:Mapped[str]=mapped_column(String(80)); entity:Mapped[str]=mapped_column(String(80)); entity_id:Mapped[Optional[str]]=mapped_column(String(36)); details:Mapped[Optional[str]]=mapped_column(Text); created_at:Mapped[datetime]=mapped_column(DateTime(timezone=True),default=now)

def get_db():
    db=SessionLocal()
    try: yield db
    finally: db.close()
def digest(t): return hashlib.sha256(t.encode()).hexdigest()
def current_user(request:Request,db:Session):
    token=request.headers.get('X-Session-Token') or request.cookies.get('cg2_session')
    if not token: raise HTTPException(401,'Sua sessão terminou. Entre novamente.')
    s=db.get(SessionRow,digest(token))
    if not s or s.revoked or s.expires_at<now(): raise HTTPException(401,'Sua sessão terminou. Entre novamente.')
    u=db.get(User,s.user_id)
    if not u or not u.active: raise HTTPException(401,'Usuário bloqueado.')
    return u
def admin(u):
    if u.profile.upper() not in ('ADMIN','ADMINISTRADOR'): raise HTTPException(403,'Somente a administração pode realizar esta ação.')
def audit(db,u,action,entity,eid=None,details=None): db.add(Audit(user_id=u.id,action=action,entity=entity,entity_id=eid,details=details))
def dec(v):
    try: x=Decimal(str(v));
    except Exception: raise HTTPException(400,'Informe uma quantidade válida.')
    if not x.is_finite() or x<=0 or x>Decimal('999999999'): raise HTTPException(400,'A quantidade deve ser maior que zero.')
    return x

def asdict(o):
    if isinstance(o,Route): return {'id':o.id,'name':o.name,'active':o.active}
    if isinstance(o,School): return {'id':o.id,'name':o.name,'kind':o.kind,'route_id':o.route_id,'active':o.active}
    if isinstance(o,Product): return {'id':o.id,'name':o.name,'unit':o.unit,'safe_monthly':float(o.safe_monthly or 0),'safe_weekly':float(o.safe_weekly or 0),'manual_weekly':float(o.manual_weekly) if o.manual_weekly is not None else None,'active':o.active}
    if isinstance(o,Contract): return {'id':o.id,'number':o.number,'supplier':o.supplier,'start_date':o.start_date.isoformat(),'end_date':o.end_date.isoformat(),'status':o.status,'notes':o.notes}

app=FastAPI(title='Controle da Alimentação Escolar',version='2.0.0')
app.mount('/static',StaticFiles(directory=os.path.join(ROOT,'static')),name='static')
@app.on_event('startup')
def startup(): Base.metadata.create_all(engine)
@app.get('/')
def home(): return FileResponse(os.path.join(ROOT,'static','index.html'))
@app.get('/health')
def health(db:Session=Depends(get_db)): db.execute(select(1)); return {'status':'ok','database':'connected','version':'2.0.0'}
@app.post('/api/login')
def login(body:dict,db:Session=Depends(get_db)):
    login=(body.get('login') or '').strip().lower(); password=str(body.get('password') or '')
    u=db.scalar(select(User).where(func.lower(User.login)==login))
    if not u or not u.active or not verify_password(password,u): raise HTTPException(401,'Usuário ou senha incorretos.')
    if u.password_scheme=='gas_sha256_1200':
        u.password_salt,u.password_hash=hash_password(password); u.password_scheme='scrypt'
    token=secrets.token_urlsafe(40); db.add(SessionRow(token_hash=digest(token),user_id=u.id,expires_at=now()+timedelta(days=SESSION_DAYS),revoked=False)); audit(db,u,'LOGIN','USER',u.id); db.commit()
    return {'token':token,'user':{'id':u.id,'name':u.name,'login':u.login,'profile':u.profile}}
@app.post('/api/logout')
def logout(request:Request,db:Session=Depends(get_db)):
    token=request.headers.get('X-Session-Token')
    if token:
        s=db.get(SessionRow,digest(token))
        if s: s.revoked=True; db.commit()
    return {'ok':True}
@app.get('/api/me')
def me(request:Request,db:Session=Depends(get_db)):
    u=current_user(request,db); return {'id':u.id,'name':u.name,'login':u.login,'profile':u.profile}

@app.get('/api/preferences')
def get_preferences(request:Request,db:Session=Depends(get_db)):
    u=current_user(request,db)
    pref=db.get(UserPreference,u.id)
    return {'theme':pref.theme if pref and pref.theme in ('areia','azul') else 'azul'}

@app.put('/api/preferences')
def save_preferences(b:dict,request:Request,db:Session=Depends(get_db)):
    u=current_user(request,db)
    theme=(b.get('theme') or '').strip().lower()
    if theme not in ('areia','azul'):
        raise HTTPException(400,'Tema visual inválido.')
    pref=db.get(UserPreference,u.id)
    if not pref:
        pref=UserPreference(user_id=u.id,theme=theme)
        db.add(pref)
    else:
        pref.theme=theme
        pref.updated_at=now()
    db.commit()
    return {'ok':True,'theme':theme}

@app.get('/api/{kind}')
def list_entities(kind:str,request:Request,db:Session=Depends(get_db)):
    current_user(request,db)
    if kind=='receipts': return list_receipts(request,db)
    if kind=='settings': return get_settings(request,db)
    if kind=='notifications': return notifications(request,db)
    if kind=='balances': return balances(request,db)
    if kind=='dashboard': return dashboard(request,db)
    models={'routes':Route,'schools':School,'products':Product,'contracts':Contract}
    if kind not in models: raise HTTPException(404,'Módulo não encontrado.')
    rows=db.scalars(select(models[kind]).order_by(models[kind].name if kind!='contracts' else models[kind].start_date.desc())).all() if kind!='contracts' else db.scalars(select(Contract).order_by(Contract.start_date.desc())).all()
    return [asdict(x) for x in rows]

@app.post('/api/routes')
def create_route(b:dict,request:Request,db:Session=Depends(get_db)):
    u=current_user(request,db); admin(u); name=(b.get('name') or '').strip()
    if not name: raise HTTPException(400,'Informe o nome da rota.')
    x=Route(name=name); db.add(x)
    try: db.flush(); audit(db,u,'CREATE','ROUTE',x.id); db.commit(); return asdict(x)
    except IntegrityError: db.rollback(); raise HTTPException(409,'Já existe uma rota com esse nome.')
@app.post('/api/schools')
def create_school(b:dict,request:Request,db:Session=Depends(get_db)):
    u=current_user(request,db); admin(u); name=(b.get('name') or '').strip(); route=db.get(Route,b.get('route_id'))
    if not name or not route: raise HTTPException(400,'Informe nome e rota.')
    x=School(name=name,kind=(b.get('kind') or 'ESCOLA').upper(),route_id=route.id); db.add(x)
    try: db.flush(); audit(db,u,'CREATE','SCHOOL',x.id); db.commit(); return asdict(x)
    except IntegrityError: db.rollback(); raise HTTPException(409,'Já existe uma unidade com esse nome.')
@app.post('/api/products')
def create_product(b:dict,request:Request,db:Session=Depends(get_db)):
    u=current_user(request,db); admin(u); name=(b.get('name') or '').strip(); unit=(b.get('unit') or '').strip()
    if not name or not unit: raise HTTPException(400,'Informe o gênero e a unidade de medida.')
    monthly=dec(b.get('safe_monthly',1)); x=Product(name=name,unit=unit,safe_monthly=monthly,safe_weekly=(monthly/Decimal('4.345')),manual_weekly=Decimal(str(b['manual_weekly'])) if b.get('manual_weekly') not in (None,'') else None); db.add(x)
    try: db.flush(); audit(db,u,'CREATE','PRODUCT',x.id); db.commit(); return asdict(x)
    except IntegrityError: db.rollback(); raise HTTPException(409,'Já existe um gênero com esse nome.')
@app.post('/api/contracts')
def create_contract(b:dict,request:Request,db:Session=Depends(get_db)):
    u=current_user(request,db); admin(u)
    try: start=date.fromisoformat(b['start_date']); end=date.fromisoformat(b['end_date'])
    except Exception: raise HTTPException(400,'Informe as datas do contrato.')
    if end<start: raise HTTPException(400,'O término não pode ser anterior ao início.')
    number=(b.get('number') or '').strip()
    if not number: raise HTTPException(400,'Informe o número do contrato.')
    items=b.get('items') or []
    if not items: raise HTTPException(400,'Adicione ao menos um gênero e sua quantidade contratada.')
    if db.scalar(select(Contract).where(Contract.status=='VIGENTE')): raise HTTPException(409,'Já existe um contrato vigente. Encerre-o antes de cadastrar outro.')
    x=Contract(number=number,supplier=b.get('supplier'),start_date=start,end_date=end,status='VIGENTE',notes=b.get('notes')); db.add(x)
    try:
        db.flush()
        for item in items:
            if not db.get(Product,item.get('product_id')): raise HTTPException(400,'Gênero inválido no contrato.')
            db.add(ContractItem(contract_id=x.id,product_id=item['product_id'],quantity=dec(item.get('quantity'))))
        audit(db,u,'CREATE','CONTRACT',x.id); db.commit(); return asdict(x)
    except HTTPException: db.rollback(); raise
    except IntegrityError: db.rollback(); raise HTTPException(409,'Número de contrato já cadastrado.')

@app.get('/api/route-receiving-data')
def route_receiving_data(route_id:str,contract_id:str,request:Request,db:Session=Depends(get_db)):
    current_user(request,db)
    schools=db.scalars(select(School).where(School.route_id==route_id,School.active.is_(True)).order_by(School.name)).all()
    rows=db.execute(select(Product,ContractItem).join(ContractItem,ContractItem.product_id==Product.id).where(ContractItem.contract_id==contract_id,Product.active.is_(True)).order_by(Product.name)).all()
    return {'schools':[asdict(s) for s in schools],'products':[{'id':p.id,'name':p.name,'unit':p.unit,'contracted':float(i.quantity)} for p,i in rows]}
@app.post('/api/receipts/route')
def receive_route(b:dict,request:Request,db:Session=Depends(get_db)):
    u=current_user(request,db); route_id=b.get('route_id'); contract_id=b.get('contract_id'); key=(b.get('idempotency_key') or '').strip()
    if not key: raise HTTPException(400,'Identificador da operação ausente. Atualize a tela e tente novamente.')
    existing=db.scalar(select(Batch).where(Batch.idempotency_key==key))
    if existing: return {'ok':True,'batch_id':existing.id,'duplicate':True}
    route=db.get(Route,route_id); contract=db.scalar(select(Contract).where(Contract.id==contract_id).with_for_update())
    if not route or not route.active or not contract or contract.status!='VIGENTE': raise HTTPException(400,'Rota ou contrato inválido/inativo.')
    try: received_on=date.fromisoformat(b.get('received_on') or '')
    except Exception: raise HTTPException(400,'Informe a data do recebimento.')
    lines=b.get('lines') or []
    if not lines: raise HTTPException(400,'Informe ao menos uma entrega.')
    # Agrega por gênero antes da validação do saldo contratual.
    totals={}; normalized=[]
    for line in lines:
        product_id=line.get('product_id'); school_id=line.get('school_id'); qty=dec(line.get('quantity'))
        school=db.get(School,school_id); product=db.get(Product,product_id)
        if not school or not school.active or school.route_id!=route_id: raise HTTPException(400,'Uma unidade não pertence à rota ou está inativa.')
        if not product or not product.active: raise HTTPException(400,'Gênero inválido ou inativo.')
        item=db.scalar(select(ContractItem).where(ContractItem.contract_id==contract_id,ContractItem.product_id==product_id))
        if not item: raise HTTPException(400,f'{product.name} não pertence ao contrato selecionado.')
        totals[product_id]=totals.get(product_id,Decimal(0))+qty; normalized.append((product_id,school_id,qty,line.get('notes')))
    for pid,total in totals.items():
        item=db.scalar(select(ContractItem).where(ContractItem.contract_id==contract_id,ContractItem.product_id==pid).with_for_update())
        received=db.scalar(select(func.coalesce(func.sum(Receipt.quantity),0)).where(Receipt.contract_id==contract_id,Receipt.product_id==pid)) or 0
        if total>Decimal(item.quantity)-Decimal(received): raise HTTPException(409,'A quantidade de um dos gêneros ultrapassa o saldo contratual disponível.')
    try:
        batch=Batch(idempotency_key=key,route_id=route_id,contract_id=contract_id,received_on=received_on,user_id=u.id,mode='ROTA',note=b.get('note')); db.add(batch); db.flush()
        for pid,sid,q,note in normalized: db.add(Receipt(batch_id=batch.id,contract_id=contract_id,product_id=pid,school_id=sid,quantity=q,notes=note))
        audit(db,u,'RECEIVE_ROUTE','RECEIPT_BATCH',batch.id,json.dumps({'route_id':route_id,'items':len(normalized),'products':len(totals)},ensure_ascii=False)); db.commit(); return {'ok':True,'batch_id':batch.id,'created':len(normalized)}
    except Exception: db.rollback(); raise
@app.post('/api/receipts/individual')
def receive_individual(b:dict,request:Request,db:Session=Depends(get_db)):
    u=current_user(request,db); school=db.get(School,b.get('school_id')); contract=db.scalar(select(Contract).where(Contract.id==b.get('contract_id')).with_for_update()); product=db.get(Product,b.get('product_id'))
    if not school or not school.active or not contract or contract.status!='VIGENTE' or not product: raise HTTPException(400,'Confira unidade, contrato e gênero.')
    q=dec(b.get('quantity')); item=db.scalar(select(ContractItem).where(ContractItem.contract_id==contract.id,ContractItem.product_id==product.id).with_for_update())
    if not item: raise HTTPException(400,'Gênero não pertence ao contrato.')
    got=db.scalar(select(func.coalesce(func.sum(Receipt.quantity),0)).where(Receipt.contract_id==contract.id,Receipt.product_id==product.id)) or 0
    if q>Decimal(item.quantity)-Decimal(got): raise HTTPException(409,'Quantidade maior que o saldo contratual.')
    d=date.fromisoformat(b.get('received_on') or date.today().isoformat()); key=uid()
    try:
        batch=Batch(idempotency_key=key,route_id=None,contract_id=contract.id,received_on=d,user_id=u.id,mode='INDIVIDUAL'); db.add(batch); db.flush(); db.add(Receipt(batch_id=batch.id,contract_id=contract.id,product_id=product.id,school_id=school.id,quantity=q,notes=b.get('notes'))); audit(db,u,'RECEIVE_INDIVIDUAL','RECEIPT_BATCH',batch.id); db.commit(); return {'ok':True,'batch_id':batch.id}
    except Exception: db.rollback(); raise
@app.post('/api/contracts/{contract_id}/close')
def close_contract(contract_id:str,request:Request,db:Session=Depends(get_db)):
    u=current_user(request,db); admin(u)
    c=db.scalar(select(Contract).where(Contract.id==contract_id).with_for_update())
    if not c: raise HTTPException(404,'Contrato não encontrado.')
    if c.status!='VIGENTE': raise HTTPException(409,'Este contrato já está encerrado.')
    c.status='ENCERRADO'; audit(db,u,'CLOSE','CONTRACT',c.id); db.commit()
    return {'ok':True}

@app.get('/api/balances')
def balances(request:Request,contract_id:Optional[str]=None,db:Session=Depends(get_db)):
    current_user(request,db)
    if not contract_id:
        c=db.scalar(select(Contract).where(Contract.status=='VIGENTE'))
        if not c: return []
        contract_id=c.id
    rows=db.execute(select(Product,ContractItem).join(ContractItem,ContractItem.product_id==Product.id).where(ContractItem.contract_id==contract_id).order_by(Product.name)).all(); out=[]
    for p,i in rows:
        received=db.scalar(select(func.coalesce(func.sum(Receipt.quantity),0)).where(Receipt.contract_id==contract_id,Receipt.product_id==p.id)) or 0
        out.append({'product_id':p.id,'product':p.name,'unit':p.unit,'contracted':float(i.quantity),'received':float(received),'balance':float(Decimal(i.quantity)-Decimal(received)),'percent':round(float(received)/float(i.quantity)*100,1)})
    return out
@app.get('/api/dashboard')
def dashboard(request:Request,db:Session=Depends(get_db)):
    current_user(request,db); c=db.scalar(select(Contract).where(Contract.status=='VIGENTE'))
    if not c: return {'contract':None,'schools':db.scalar(select(func.count(School.id))) or 0,'routes':db.scalar(select(func.count(Route.id))) or 0,'products':db.scalar(select(func.count(Product.id))) or 0,'balances':[],'recent':[]}
    bals=balances_internal(db,c.id)
    recent=db.execute(select(Receipt,Product,School,Batch).join(Product,Product.id==Receipt.product_id).join(School,School.id==Receipt.school_id).join(Batch,Batch.id==Receipt.batch_id).order_by(Batch.created_at.desc()).limit(8)).all()
    return {'contract':asdict(c),'schools':db.scalar(select(func.count(School.id)).where(School.active.is_(True))) or 0,'routes':db.scalar(select(func.count(Route.id)).where(Route.active.is_(True))) or 0,'products':db.scalar(select(func.count(Product.id)).where(Product.active.is_(True))) or 0,'balances':bals,'recent':[{'date':b.received_on.isoformat(),'product':p.name,'school':s.name,'quantity':float(r.quantity),'unit':p.unit,'mode':b.mode} for r,p,s,b in recent]}
def balances_internal(db,cid):
    rows=db.execute(select(Product,ContractItem).join(ContractItem,ContractItem.product_id==Product.id).where(ContractItem.contract_id==cid).order_by(Product.name)).all(); out=[]
    for p,i in rows:
        got=db.scalar(select(func.coalesce(func.sum(Receipt.quantity),0)).where(Receipt.contract_id==cid,Receipt.product_id==p.id)) or 0
        out.append({'product':p.name,'unit':p.unit,'contracted':float(i.quantity),'received':float(got),'balance':float(Decimal(i.quantity)-Decimal(got))})
    return out
@app.get('/api/reports/receipts')
def report_receipts(request:Request,start:Optional[date]=None,end:Optional[date]=None,db:Session=Depends(get_db)):
    current_user(request,db); q=select(Receipt,Product,School,Batch).join(Product,Product.id==Receipt.product_id).join(School,School.id==Receipt.school_id).join(Batch,Batch.id==Receipt.batch_id)
    if start: q=q.where(Batch.received_on>=start)
    if end: q=q.where(Batch.received_on<=end)
    rows=db.execute(q.order_by(Batch.received_on.desc()).limit(2000)).all()
    return [{'date':b.received_on.isoformat(),'product':p.name,'school':s.name,'quantity':float(r.quantity),'unit':p.unit,'mode':b.mode,'batch_id':b.id,'receipt_id':r.id,'contract_id':b.contract_id,'route_id':b.route_id} for r,p,s,b in rows]
@app.post('/api/admin/users')
def create_user(b:dict,request:Request,db:Session=Depends(get_db)):
    u=current_user(request,db); admin(u); name=(b.get('name') or '').strip(); login=(b.get('login') or '').strip().lower(); password=str(b.get('password') or '')
    if not name or not login or len(password)<10: raise HTTPException(400,'Informe nome, login e senha com pelo menos 10 caracteres.')
    salt,dig=hash_password(password); x=User(id=uid(),name=name,login=login,password_salt=salt,password_hash=dig,password_scheme='scrypt',profile='OPERADOR',active=True,first_access=True,created_at=now(),updated_at=now()); db.add(x)
    try: db.commit(); audit(db,u,'CREATE','USER',x.id); db.commit(); return {'id':x.id,'name':x.name,'login':x.login,'profile':x.profile}
    except IntegrityError: db.rollback(); raise HTTPException(409,'Este login já está cadastrado.')
@app.get('/api/admin/users')
def list_users(request:Request,db:Session=Depends(get_db)):
    u=current_user(request,db); admin(u); return [{'id':x.id,'name':x.name,'login':x.login,'profile':x.profile,'active':x.active} for x in db.scalars(select(User).order_by(User.name)).all()]
@app.patch('/api/admin/users/{user_id}')
def update_user(user_id:str,b:dict,request:Request,db:Session=Depends(get_db)):
    u=current_user(request,db); admin(u); x=db.get(User,user_id)
    if not x: raise HTTPException(404,'Usuário não encontrado.')
    if x.login.lower()=='jennifer' and b.get('active') is False: raise HTTPException(400,'A conta Jennifer não pode ser bloqueada por esta tela.')
    if 'active' in b: x.active=bool(b['active'])
    if b.get('name'): x.name=b['name'].strip()
    audit(db,u,'UPDATE','USER',x.id); db.commit(); return {'ok':True}
@app.post('/api/change-password')
def change_password(b:dict,request:Request,db:Session=Depends(get_db)):
    u=current_user(request,db); old=str(b.get('current_password') or '')
    if not verify_password(old,u): raise HTTPException(400,'A senha atual não confere.')
    p=str(b.get('new_password') or '')
    if len(p)<10: raise HTTPException(400,'A nova senha deve ter pelo menos 10 caracteres.')
    u.password_salt,u.password_hash=hash_password(p); u.password_scheme='scrypt'; u.updated_at=now(); audit(db,u,'CHANGE_PASSWORD','USER',u.id); db.commit(); return {'ok':True}


# Gestão operacional complementar — migrações aditivas via metadata.create_all.
@app.patch('/api/{kind}/{record_id}')
def update_entity(kind:str,record_id:str,b:dict,request:Request,db:Session=Depends(get_db)):
    u=current_user(request,db); admin(u)
    if kind=='receipts': return update_receipt(record_id,b,request,db)
    models={'routes':Route,'schools':School,'products':Product}
    if kind=='contracts':
        x=db.get(Contract,record_id)
        if not x: raise HTTPException(404,'Contrato não encontrado.')
        if b.get('number'): x.number=str(b['number']).strip()
        if 'start_date' in b: x.start_date=date.fromisoformat(b['start_date'])
        if 'end_date' in b: x.end_date=date.fromisoformat(b['end_date'])
        if x.end_date<x.start_date: raise HTTPException(400,'O término não pode ser anterior ao início.')
        if 'items' in b:
            incoming={str(i.get('product_id')):dec(i.get('quantity')) for i in (b.get('items') or [])}
            old=db.scalars(select(ContractItem).where(ContractItem.contract_id==x.id)).all()
            for item in old:
                got=db.scalar(select(func.coalesce(func.sum(Receipt.quantity),0)).where(Receipt.contract_id==x.id,Receipt.product_id==item.product_id)) or 0
                if item.product_id not in incoming:
                    if got: raise HTTPException(409,'Não é possível remover um gênero que já possui recebimentos.')
                    db.delete(item)
                else:
                    if incoming[item.product_id] < Decimal(got): raise HTTPException(409,'A quantidade contratada não pode ficar abaixo do total já recebido.')
                    item.quantity=incoming.pop(item.product_id)
            for pid,q in incoming.items():
                if not db.get(Product,pid): raise HTTPException(400,'Gênero inválido.')
                db.add(ContractItem(contract_id=x.id,product_id=pid,quantity=q))
        audit(db,u,'UPDATE','CONTRACT',x.id); db.commit(); return asdict(x)
    model=models.get(kind)
    if not model: raise HTTPException(404,'Cadastro não encontrado.')
    x=db.get(model,record_id)
    if not x: raise HTTPException(404,'Registro não encontrado.')
    if kind=='routes':
        if 'name' in b and b['name'].strip(): x.name=b['name'].strip()
    elif kind=='schools':
        if 'name' in b and b['name'].strip(): x.name=b['name'].strip()
        if 'kind' in b: x.kind=str(b['kind']).upper()
        if 'route_id' in b:
            if not db.get(Route,b['route_id']): raise HTTPException(400,'Rota inválida.')
            x.route_id=b['route_id']
    elif kind=='products':
        if 'name' in b and b['name'].strip(): x.name=b['name'].strip()
        if 'unit' in b and b['unit'].strip(): x.unit=b['unit'].strip()
        if 'safe_monthly' in b: x.safe_monthly=Decimal(str(b['safe_monthly']))
        if 'manual_weekly' in b: x.manual_weekly=Decimal(str(b['manual_weekly'])) if b['manual_weekly'] not in ('',None) else None
    if 'active' in b: x.active=bool(b['active'])
    audit(db,u,'UPDATE',kind.upper(),x.id,json.dumps(b,ensure_ascii=False)); 
    try: db.commit(); return asdict(x)
    except IntegrityError: db.rollback(); raise HTTPException(409,'Já existe um cadastro com esses dados.')

@app.get('/api/receipts')
def list_receipts(request:Request,db:Session=Depends(get_db)):
    current_user(request,db)
    rows=db.execute(select(Receipt,Product,School,Batch).join(Product,Product.id==Receipt.product_id).join(School,School.id==Receipt.school_id).join(Batch,Batch.id==Receipt.batch_id).order_by(Batch.received_on.desc(),Batch.created_at.desc()).limit(3000)).all()
    return [{'receipt_id':r.id,'batch_id':b.id,'date':b.received_on.isoformat(),'product_id':p.id,'product':p.name,'school_id':s.id,'school':s.name,'quantity':float(r.quantity),'unit':p.unit,'mode':b.mode,'contract_id':b.contract_id,'route_id':b.route_id,'notes':r.notes} for r,p,s,b in rows]

@app.patch('/api/receipts/{receipt_id}')
def update_receipt(receipt_id:str,b:dict,request:Request,db:Session=Depends(get_db)):
    u=current_user(request,db); admin(u)
    r=db.scalar(select(Receipt).where(Receipt.id==receipt_id).with_for_update())
    if not r: raise HTTPException(404,'Recebimento não encontrado.')
    batch=db.get(Batch,r.batch_id)
    q=dec(b.get('quantity',r.quantity)); pid=b.get('product_id',r.product_id); cid=b.get('contract_id',r.contract_id)
    item=db.scalar(select(ContractItem).where(ContractItem.contract_id==cid,ContractItem.product_id==pid).with_for_update())
    if not item: raise HTTPException(400,'O gênero não pertence ao contrato informado.')
    school=db.get(School,b.get('school_id',r.school_id))
    if not school: raise HTTPException(400,'Unidade escolar inválida.')
    if batch.mode=='ROTA' and school.route_id!=batch.route_id: raise HTTPException(400,'A unidade deve pertencer à rota original.')
    got=db.scalar(select(func.coalesce(func.sum(Receipt.quantity),0)).where(Receipt.contract_id==cid,Receipt.product_id==pid,Receipt.id!=r.id)) or 0
    if q>Decimal(item.quantity)-Decimal(got): raise HTTPException(409,'A alteração ultrapassa o saldo contratual disponível.')
    before={'quantity':str(r.quantity),'product_id':r.product_id,'school_id':r.school_id,'contract_id':r.contract_id,'received_on':batch.received_on.isoformat()}
    r.quantity=q; r.product_id=pid; r.contract_id=cid; r.school_id=school.id
    if 'notes' in b: r.notes=b.get('notes')
    if 'received_on' in b: batch.received_on=date.fromisoformat(b['received_on'])
    audit(db,u,'CORRECT','RECEIPT',r.id,json.dumps({'before':before,'after':b},ensure_ascii=False)); db.commit()
    return {'ok':True}

@app.get('/api/settings')
def get_settings(request:Request,db:Session=Depends(get_db)):
    u=current_user(request,db); row=db.get(UserSetting,u.id)
    try: cfg=json.loads(row.settings_json) if row else {}
    except Exception: cfg={}
    return {'contract_days':cfg.get('contract_days',[30,15,7]),'balance_thresholds':cfg.get('balance_thresholds',[20,10,5]),'notifications':cfg.get('notifications',True)}

@app.put('/api/settings')
def put_settings(b:dict,request:Request,db:Session=Depends(get_db)):
    u=current_user(request,db)
    days=sorted({int(x) for x in b.get('contract_days',[30,15,7]) if 0<int(x)<=365},reverse=True)
    thresholds=sorted({float(x) for x in b.get('balance_thresholds',[20,10,5]) if 0<float(x)<=100},reverse=True)
    cfg={'contract_days':days,'balance_thresholds':thresholds,'notifications':bool(b.get('notifications',True))}
    row=db.get(UserSetting,u.id)
    if not row: db.add(UserSetting(user_id=u.id,settings_json=json.dumps(cfg)))
    else: row.settings_json=json.dumps(cfg); row.updated_at=now()
    db.commit(); return cfg

@app.get('/api/notifications')
def notifications(request:Request,db:Session=Depends(get_db)):
    u=current_user(request,db); row=db.get(UserSetting,u.id)
    try: cfg=json.loads(row.settings_json) if row else {}
    except Exception: cfg={}
    if cfg.get('notifications') is False: return []
    days=cfg.get('contract_days',[30,15,7]); thresholds=cfg.get('balance_thresholds',[20,10,5]); today_=date.today(); out=[]
    contracts=db.scalars(select(Contract).where(Contract.status=='VIGENTE')).all()
    for c in contracts:
        remain=(c.end_date-today_).days
        if remain<=max(days or [0]):
            detail=f'Venceu há {abs(remain)} dia(s), em {c.end_date.isoformat()}.' if remain<0 else f'Vence em {remain} dia(s), em {c.end_date.isoformat()}.'
            out.append({'type':'contract','level':'urgent' if remain<=7 else 'warn','title':f'Contrato {c.number} próximo do término','detail':detail})
        for p,i in db.execute(select(Product,ContractItem).join(ContractItem,ContractItem.product_id==Product.id).where(ContractItem.contract_id==c.id)).all():
            got=db.scalar(select(func.coalesce(func.sum(Receipt.quantity),0)).where(Receipt.contract_id==c.id,Receipt.product_id==p.id)) or 0
            pct=max(0,float((Decimal(i.quantity)-Decimal(got))/Decimal(i.quantity)*100)) if i.quantity else 0
            if any(pct<=float(t) for t in thresholds):
                out.append({'type':'balance','level':'urgent' if pct<=min(thresholds or [5]) else 'warn','title':f'Saldo baixo: {p.name}','detail':f'Contrato {c.number}: restam {pct:.1f}% ({fmt_qty(Decimal(i.quantity)-Decimal(got))} {p.unit}).'})
    return out[:100]

def fmt_qty(v): return f'{v.normalize():f}'

@app.get('/api/dashboard-contracts')
def dashboard_contracts(request:Request,db:Session=Depends(get_db)):
    current_user(request,db); out=[]
    cs=db.scalars(select(Contract).order_by(Contract.start_date.desc())).all()
    for c in cs:
        products=balances_internal(db,c.id)
        out.append({'contract':asdict(c),'products':[dict(x,percent=round(x['received']/x['contracted']*100,1) if x['contracted'] else 0) for x in products]})
    return out

@app.get('/api/contracts/{contract_id}/items')
def contract_items(contract_id:str,request:Request,db:Session=Depends(get_db)):
    current_user(request,db)
    rows=db.execute(select(Product,ContractItem).join(ContractItem,ContractItem.product_id==Product.id).where(ContractItem.contract_id==contract_id).order_by(Product.name)).all()
    return [{'product_id':p.id,'name':p.name,'unit':p.unit,'quantity':float(i.quantity)} for p,i in rows]

@app.post('/api/contracts/{contract_id}/reopen')
def reopen_contract(contract_id:str,request:Request,db:Session=Depends(get_db)):
    u=current_user(request,db); admin(u)
    c=db.scalar(select(Contract).where(Contract.id==contract_id).with_for_update())
    if not c: raise HTTPException(404,'Contrato não encontrado.')
    if c.status=='VIGENTE': return {'ok':True}
    active=db.scalar(select(Contract).where(Contract.status=='VIGENTE',Contract.id!=c.id))
    if active: raise HTTPException(409,'Já existe outro contrato vigente. Encerre-o antes de reativar este.')
    c.status='VIGENTE'; audit(db,u,'REOPEN','CONTRACT',c.id); db.commit(); return {'ok':True}
