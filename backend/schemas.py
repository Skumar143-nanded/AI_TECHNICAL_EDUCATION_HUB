
from typing import Optional

from pydantic import (
    BaseModel,
    EmailStr,
    ConfigDict,
    Field
)


# =====================================
# COMMON SCHEMA
# =====================================

class ORMModel(BaseModel):

    model_config = ConfigDict(
        from_attributes=True
    )


# =====================================
# REGISTRATION
# =====================================

class RegisterIn(BaseModel):

    full_name: str = Field(min_length=2, max_length=120)

    email: EmailStr

    mobile: Optional[str] = None

    password: str = Field(min_length=8, max_length=128)

    # Student Academic Details
    branch: str = Field(min_length=2, max_length=120)

    course: str = Field(min_length=2, max_length=120)

    academic_year: int = Field(ge=1, le=6)

    semester: int = Field(ge=1, le=12)

    role: str = "student"


# =====================================
# LOGIN
# =====================================

class LoginIn(BaseModel):

    email: EmailStr

    password: str


# =====================================
# USER RESPONSE
# =====================================

class UserOut(ORMModel):

    id: int

    full_name: str

    email: EmailStr

    mobile: Optional[str] = None

    role: str

    is_active: bool


# =====================================
# TOKEN RESPONSE
# =====================================

class TokenOut(BaseModel):

    access_token: str

    token_type: str = "bearer"

    user: UserOut


# =====================================
# STUDENT PROFILE
# =====================================

class StudentProfileIn(BaseModel):

    enrollment_no: Optional[str] = None

    branch: Optional[str] = None

    course: Optional[str] = None

    academic_year: Optional[int] = None

    semester: Optional[int] = None


# =====================================
# LECTURER PROFILE
# =====================================

class LecturerProfileIn(BaseModel):

    employee_id: Optional[str] = None

    department: Optional[str] = None

    designation: Optional[str] = None


# =====================================
# FORGOT PASSWORD - OTP SCHEMAS
# =====================================

class ForgotPasswordRequest(BaseModel):

    email: EmailStr


class VerifyOTPRequest(BaseModel):

    email: EmailStr

    otp: str = Field(
        min_length=6,
        max_length=6,
        pattern=r"^[0-9]{6}$"
    )


class ResetPasswordRequest(BaseModel):

    email: EmailStr

    otp: str = Field(
        min_length=6,
        max_length=6,
        pattern=r"^[0-9]{6}$"
    )

    new_password: str = Field(
        min_length=8,
        max_length=128
    )

    confirm_password: str = Field(
        min_length=8,
        max_length=128
    )
