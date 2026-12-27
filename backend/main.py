
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from database import Base, engine
from config import settings
import models

# Import existing routers
from exam_routes import router as exam_router
from video_routes import router as video_router
from tutor_routes import router as tutor_router
from project_routes import router as project_router
from viva_routes import router as viva_router
from placement_routes import router as placement_router
from subscription_routes import router as subscription_router
from auth_routes import router as auth_router
from lecturer_routes import router as lecturer_router
from admin_routes import router as admin_router
from admin_reports_routes import router as admin_reports_router
from branch_routes import router as branch_router
from course_routes import router as course_router
from program_routes import router as program_router
from subject_routes import router as subject_router
from resource_routes import router as resource_router
from practical_routes import router as practical_router
from coding_routes import router as coding_router
from notification_routes import router as notification_router
from student_profile_routes import router as student_profile_router
from upload_routes import router as upload_router
from student_progress_routes import router as student_progress_router
from hod_routes import router as hod_router

# Create FastAPI application
app = FastAPI(
    title=settings.APP_NAME,
    description="AI Technical Education Hub Backend API",
    version="1.0.0"
)

# CORS configuration
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.allowed_origins,
    allow_origin_regex=(
        r"^https?://(localhost|127\.0\.0\.1)(:\d+)?$"
        if settings.CORS_ALLOW_LOCALHOST
        else None
    ),
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Create database tables
if settings.AUTO_CREATE_TABLES:
    Base.metadata.create_all(bind=engine)

# Register API routers
app.include_router(auth_router)
app.include_router(lecturer_router)
app.include_router(admin_router)
app.include_router(admin_reports_router)
app.include_router(hod_router)
app.include_router(branch_router)
app.include_router(course_router)
app.include_router(program_router)
app.include_router(subject_router)
app.include_router(resource_router)
app.include_router(upload_router)
app.include_router(practical_router)
app.include_router(coding_router)
app.include_router(exam_router)
app.include_router(video_router)
app.include_router(tutor_router)
app.include_router(project_router)
app.include_router(viva_router)
app.include_router(placement_router)
app.include_router(subscription_router)
app.include_router(notification_router)
app.include_router(student_profile_router)
app.include_router(student_progress_router)

# Home API
@app.get("/")
def home():
    return {
        "message": "Welcome to AI Technical Education Hub API",
        "status": "Running",
        "version": "1.0.0"
    }

# Health check API
@app.get("/health")
def health_check():
    return {
        "status": "healthy",
        "application": "AI Technical Education Hub"
    }
