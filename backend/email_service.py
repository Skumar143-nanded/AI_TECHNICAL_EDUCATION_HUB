
import smtplib
from email.message import EmailMessage

from config import settings


def send_otp_email(receiver_email: str, otp: str):

    if not all([
        settings.SMTP_HOST,
        settings.SMTP_USERNAME,
        settings.SMTP_PASSWORD,
        settings.SMTP_FROM_EMAIL
    ]):
        raise RuntimeError("Email SMTP settings are incomplete")

    message = EmailMessage()

    message["Subject"] = "AI Technical Education Hub - Password Reset OTP"
    message["From"] = settings.SMTP_FROM_EMAIL
    message["To"] = receiver_email

    message.set_content(
        f"""
Hello,

Your password reset OTP is: {otp}

This OTP is valid for 5 minutes.

Do not share this OTP with anyone.

If you did not request a password reset, please ignore this email.

AI Technical Education Hub
        """
    )

    with smtplib.SMTP(
        settings.SMTP_HOST,
        settings.SMTP_PORT,
        timeout=20
    ) as server:

        if settings.SMTP_USE_TLS:
            server.starttls()

        server.login(
            settings.SMTP_USERNAME,
            settings.SMTP_PASSWORD
        )

        server.send_message(message)
