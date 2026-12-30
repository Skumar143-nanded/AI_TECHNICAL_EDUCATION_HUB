
from pathlib import Path

from pydantic_settings import BaseSettings, SettingsConfigDict


BASE_DIR = Path(__file__).resolve().parent
DEFAULT_CA_CERT = BASE_DIR / "certificates" / "isrgrootx1.pem"


class Settings(BaseSettings):
    APP_NAME: str = "AI Technical Education Hub"

    # Local MySQL default; Production overrides through environment.
    DATABASE_URL: str = (
        "mysql+pymysql://root@127.0.0.1:3306/gramin_ai_hub"
    )

    # Production must supply a strong secret through environment.
    SECRET_KEY: str = "CHANGE_THIS_TO_A_LONG_RANDOM_SECRET_KEY"
    ALGORITHM: str = "HS256"
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 1440

    # Never create or modify production tables automatically.
    AUTO_CREATE_TABLES: bool = False

    # Use bundled CA certificate unless explicitly overridden.
    DATABASE_SSL_CA: str = ""

    # EMAIL / SMTP SETTINGS
    SMTP_HOST: str = ""
    SMTP_PORT: int = 587
    SMTP_USERNAME: str = ""
    SMTP_PASSWORD: str = ""
    SMTP_FROM_EMAIL: str = ""
    SMTP_USE_TLS: bool = True

    GEMINI_API_KEY: str = ""
    JUDGE0_API_URL: str = "https://ce.judge0.com"
    JUDGE0_API_KEY: str = ""
    CORS_ALLOW_LOCALHOST: bool = False
    CORS_ORIGINS: str = (
        "http://localhost:3000,"
        "http://localhost:5173,"
        "http://localhost:8080,"
        "https://aihub.slachewar.workers.dev"
    )

    model_config = SettingsConfigDict(
        env_file=".env",
        extra="ignore"
    )

    @property
    def allowed_origins(self):
        return [
            origin.strip()
            for origin in self.CORS_ORIGINS.split(",")
            if origin.strip()
        ]


settings = Settings()
