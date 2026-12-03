# Notes server · Tutorial 7
# Start:    py run.py  (Windows)   ·   python3 run.py  (Mac / WSL)
# Swagger:  http://127.0.0.1:8000/docs

from threading import Lock

from fastapi import FastAPI, HTTPException, Response
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel

# ---------- The server, and its Swagger page ----------
app = FastAPI(
    title="שרת הפתקים",
    description="שרת לתרגול 7. מחזיק פתקים בזיכרון. כאן אפשר לנסות כל נקודת קצה.",
    version="1.0.0",
    docs_url="/docs",
)

# ---------- Allow an app that runs in Chrome ----------
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)


# ---------- What a note looks like ----------
class NewNote(BaseModel):
    text: str


class Note(BaseModel):
    id: int
    text: str


# ---------- The data (in memory) ----------
notes = [
    Note(id=1, text="לקנות חלב"),
    Note(id=2, text="ללמוד לבוחן"),
]
next_id = 3
notes_lock = Lock()


# ---------- Endpoints ----------
@app.get("/", tags=["בדיקה"], summary="האם השרת עובד?")
def home():
    return {"message": "השרת עובד!"}


@app.get("/notes", tags=["פתקים"], summary="כל הפתקים")
def get_notes() -> list[Note]:
    return notes.copy()


@app.get("/notes/{note_id}", tags=["פתקים"], summary="פתק אחד לפי מספר")
def get_note(note_id: int) -> Note:
    for note in notes.copy():
        if note.id == note_id:
            return note
    raise HTTPException(status_code=404, detail="אין פתק כזה")


@app.post("/notes", status_code=201, tags=["פתקים"], summary="הוספת פתק")
def add_note(new_note: NewNote) -> Note:
    global next_id
    text = new_note.text.strip()
    if text == "":
        raise HTTPException(status_code=400, detail="פתק ריק")
    with notes_lock:
        note = Note(id=next_id, text=text)
        notes.append(note)
        next_id += 1
    return note


@app.delete("/notes/{note_id}", status_code=204, tags=["פתקים"], summary="מחיקת פתק")
def delete_note(note_id: int) -> Response:
    with notes_lock:
        notes.remove(get_note(note_id))
    return Response(status_code=204)
