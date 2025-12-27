from fastapi import FastAPI, HTTPException, UploadFile, File
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles
from pydantic import BaseModel
from typing import List
import os
import shutil
import model_loader

app = FastAPI()

# Enable CORS for React Frontend
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # For dev, allow all. In prod, specify ["http://localhost:3000"]
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Ensure uploads directory exists
UPLOAD_DIR = "uploads"
os.makedirs(UPLOAD_DIR, exist_ok=True)

# Mount uploads to be served at /files
app.mount("/files", StaticFiles(directory=UPLOAD_DIR), name="files")

# Data models
class SymptomRequest(BaseModel):
    symptoms: List[str]

class DiseaseResponse(BaseModel):
    disease: str
    confidence: float
    recommended_treatment: str = "Consult a doctor"

# Load model on startup
@app.on_event("startup")
async def startup_event():
    model_loader.load_model()

@app.get("/")
def read_root():
    return {"message": "HealthRecord AI & Storage Service is running"}

@app.post("/upload")
async def upload_file(file: UploadFile = File(...)):
    # We will save the file using its original name for simplicity,
    # OR better: the frontend sends the hash? 
    # Let's save it by filename to keep it simple, React will query by filename/hash.
    # User asked for "file appears also". 
    
    file_location = f"{UPLOAD_DIR}/{file.filename}"
    with open(file_location, "wb+") as file_object:
        shutil.copyfileobj(file.file, file_object)
        
    return {"filename": file.filename, "info": f"file '{file.filename}' saved at '{file_location}'", "url": f"http://localhost:8000/files/{file.filename}"}

@app.post("/predict", response_model=DiseaseResponse)
def predict_disease_endpoint(request: SymptomRequest):
    disease, confidence = model_loader.predict_disease(request.symptoms)
    
    if disease == "Model not loaded":
        raise HTTPException(status_code=503, detail="Model not loaded")
        
    return DiseaseResponse(
        disease=disease,
        confidence=confidence,
        recommended_treatment=f"Standard treatment for {disease} (Consult Doctor)"
    )
