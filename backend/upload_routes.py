
import os
import uuid

from fastapi import APIRouter, UploadFile, File, Depends, HTTPException
from fastapi.staticfiles import StaticFiles

from security import get_current_user
from models import User

router = APIRouter(
    prefix="/uploads",
    tags=["File Upload"]
)

UPLOAD_DIR = "uploads"

os.makedirs(UPLOAD_DIR, exist_ok=True)


@router.post("/pdf")
async def upload_pdf(
    file: UploadFile = File(...),
    current_user: User = Depends(get_current_user)
):
    if not file.filename:
        raise HTTPException(
            status_code=400,
            detail="Please select a PDF file"
        )

    if not file.filename.lower().endswith(".pdf"):
        raise HTTPException(
            status_code=400,
            detail="Only PDF files are allowed"
        )

    content = await file.read()

    if not content.startswith(b"%PDF-"):
        raise HTTPException(
            status_code=400,
            detail="Invalid PDF file"
        )

    if len(content) > 10 * 1024 * 1024:
        raise HTTPException(
            status_code=400,
            detail="PDF size must be less than 10 MB"
        )

    filename = f"{uuid.uuid4().hex}.pdf"
    file_path = os.path.join(UPLOAD_DIR, filename)

    with open(file_path, "wb") as pdf_file:
        pdf_file.write(content)

    return {
        "message": "PDF uploaded successfully",
        "file_url": f"http://127.0.0.1:8000/uploads/files/{filename}"
    }


@router.get("/files/{filename}")
async def get_uploaded_file(
    filename: str,
    current_user: User = Depends(get_current_user)
):
    from fastapi.responses import FileResponse

    if not filename.endswith(".pdf") or os.path.basename(filename) != filename:
        raise HTTPException(status_code=400, detail="Invalid filename")

    file_path = os.path.join(UPLOAD_DIR, filename)

    if not os.path.isfile(file_path):
        raise HTTPException(status_code=404, detail="PDF not found")

    return FileResponse(
        file_path,
        media_type="application/pdf",
        filename=filename
    )
