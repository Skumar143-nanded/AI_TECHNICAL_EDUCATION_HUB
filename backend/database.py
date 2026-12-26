from sqlalchemy import create_engine
from sqlalchemy.orm import declarative_base, sessionmaker

from config import settings


# Configure TLS verification when a CA certificate is provided.
connect_args = {}

if settings.DATABASE_SSL_CA:
    connect_args = {
        "ssl_ca": settings.DATABASE_SSL_CA,
        "ssl_verify_cert": True,
        "ssl_verify_identity": True,
    }


engine = create_engine(
    settings.DATABASE_URL,
    connect_args=connect_args,
    pool_pre_ping=True,
    pool_recycle=3600,
)

SessionLocal = sessionmaker(
    autocommit=False,
    autoflush=False,
    bind=engine,
)

Base = declarative_base()


def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()
