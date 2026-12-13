from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from app.presentation.api.routers.shift_router import router as shift_router

app = FastAPI(title="Növbə Qrafiki API", version="1.0.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(shift_router)


@app.get("/health")
def health():
    return {"status": "ok"}
