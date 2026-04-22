from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
from typing import Literal, Optional
import json
import os
import re

try:
    from dotenv import load_dotenv
    load_dotenv()
except Exception:
    pass

# Initialize Gemini settings
GOOGLE_API_KEY = os.getenv("GOOGLE_API_KEY")
GEMINI_MODEL = os.getenv("GEMINI_MODEL", "gemini-1.5-flash")
if not GOOGLE_API_KEY:
    print("WARNING: GOOGLE_API_KEY environment variable is not set. AI fallback mode will be used.")

# Initialize FastAPI app
app = FastAPI(
    title="AI Crisis Assist Backend",
    description="Backend API for emergency report analysis with Gemini",
    version="2.1.0",
)

# CORS Middleware
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


# Pydantic Models
class ReportAnalysisRequest(BaseModel):
    title: str
    description: str
    location: Optional[str] = None

    class Config:
        json_schema_extra = {
            "example": {
                "title": "Fire in Building A",
                "description": "Large fire on the second floor with multiple people inside",
                "location": "123 Main St, City, State",
            }
        }


class ReportAnalysisResponse(BaseModel):
    severity: Literal["low", "medium", "high"]
    explanation: str
    elaborated_description: str

    class Config:
        json_schema_extra = {
            "example": {
                "severity": "high",
                "explanation": "This report indicates a serious emergency situation requiring immediate attention.",
                "elaborated_description": "A user reported a serious building fire in building 5 in Perambur.",
            }
        }


def parse_json_response(response_text: str) -> dict:
    """
    Parse a JSON object from Gemini output.
    Handles wrapped markdown and surrounding prose.
    """
    text = response_text.strip()

    if text.startswith("```json"):
        text = text[7:]
    if text.startswith("```"):
        text = text[3:]
    if text.endswith("```"):
        text = text[:-3]

    text = text.strip()

    try:
        return json.loads(text)
    except json.JSONDecodeError:
        match = re.search(r"\{[\s\S]*\}", text)
        if not match:
            raise ValueError("Gemini response does not contain valid JSON")
        return json.loads(match.group(0))


def normalize_severity(raw_severity: str) -> str:
    severity = raw_severity.strip().lower()
    severity_aliases = {
        "critical": "high",
        "severe": "high",
        "moderate": "medium",
        "minor": "low",
    }
    normalized = severity_aliases.get(severity, severity)
    if normalized not in {"low", "medium", "high"}:
        raise ValueError(f"Invalid severity from analysis: {raw_severity}")
    return normalized


def analyze_with_rules(title: str, description: str, location: str = None) -> dict:
    """
    Deterministic fallback classifier used when Gemini is unavailable.
    """
    text = f"{title} {description} {location or ''}".lower()

    high_keywords = [
        "fire",
        "explosion",
        "collapse",
        "collapsed",
        "gas leak",
        "chemical",
        "shooting",
        "gunshot",
        "severe bleeding",
        "unconscious",
        "trapped",
        "earthquake",
        "flood",
        "electrocution",
        "multiple injured",
        "critical",
    ]
    medium_keywords = [
        "injury",
        "injured",
        "accident",
        "crash",
        "smoke",
        "short circuit",
        "power outage",
        "road block",
        "damaged",
        "leak",
        "panic",
        "urgent",
    ]

    high_matches = [word for word in high_keywords if word in text]
    medium_matches = [word for word in medium_keywords if word in text]

    if high_matches:
        matches = ", ".join(high_matches[:3])
        return {
            "severity": "high",
            "explanation": (
                f"Rule-based high severity due to critical indicators: {matches}. "
                "Immediate emergency response is recommended."
            ),
            "elaborated_description": f"URGENT: A user reported a high-severity {title} in {location or 'Unknown Location'}. Indicators: {matches}.",
        }

    if medium_matches:
        matches = ", ".join(medium_matches[:3])
        return {
            "severity": "medium",
            "explanation": (
                f"Rule-based medium severity due to risk indicators: {matches}. "
                "Prompt assessment is recommended."
            ),
            "elaborated_description": f"A user reported a medium-severity {title} in {location or 'Unknown Location'}. Indicators: {matches}.",
        }

    return {
        "severity": "low",
        "explanation": "Rule-based low severity: no critical indicators detected in the report.",
        "elaborated_description": f"A user reported {title} in {location or 'Unknown Location'}.",
    }


def analyze_with_gemini(title: str, description: str, location: str = None) -> dict:
    """
    Use Gemini to analyze emergency report severity.
    """
    import google.generativeai as genai

    if not GOOGLE_API_KEY:
        raise RuntimeError("GOOGLE_API_KEY is not set")

    genai.configure(api_key=GOOGLE_API_KEY)
    model = genai.GenerativeModel(GEMINI_MODEL)

    prompt = f"""You are an emergency response AI assistant.

Analyze the following emergency report and classify its severity as LOW, MEDIUM, or HIGH.
Provide a brief explanation of your classification.

Title: {title}
Description: {description}
Location: {location if location else 'N/A'}

Respond ONLY in valid JSON format (no markdown, no extra text):
{{
  "severity": "LOW" or "MEDIUM" or "HIGH",
  "explanation": "brief explanation of the severity classification",
  "elaborated_description": "A professional summary like 'A user reported [title/type] in [description details] at [location]'"
}}"""

    response = model.generate_content(prompt)

    try:
        response_text = response.text.strip()
    except Exception as e:
        raise ValueError(f"Gemini returned a blocked or empty response: {str(e)}")

    if not response_text:
        raise ValueError("Gemini returned an empty response")

    result = parse_json_response(response_text)
    severity = normalize_severity(str(result.get("severity", "")))
    explanation = str(result.get("explanation", "")).strip() or "Analysis completed."
    elaborated_description = str(result.get("elaborated_description", "")).strip() or f"A user reported {title} in {location or 'Unknown Location'}."

    return {
        "severity": severity,
        "explanation": explanation,
        "elaborated_description": elaborated_description,
    }


# Routes
@app.get("/", tags=["Health"])
async def root() -> dict:
    """Health check endpoint."""
    return {
        "status": "ok",
        "message": "AI Crisis Assist Backend is running",
        "version": "2.1.0",
        "ai_model": GEMINI_MODEL,
        "ai_configured": bool(GOOGLE_API_KEY),
        "fallback_classifier": "rules",
    }


@app.post("/analyze", response_model=ReportAnalysisResponse, tags=["Analysis"])
async def analyze(request: ReportAnalysisRequest) -> ReportAnalysisResponse:
    """
    Analyze an emergency report and determine severity level.
    """
    try:
        if not request.title.strip():
            raise HTTPException(status_code=400, detail="Title cannot be empty")
        if not request.description.strip():
            raise HTTPException(status_code=400, detail="Description cannot be empty")

        location = getattr(request, "location", None)

        try:
            analysis = analyze_with_gemini(request.title, request.description, location)
        except Exception as e:
            print(f"Gemini analysis failed, using rules fallback: {str(e)}")
            analysis = analyze_with_rules(request.title, request.description, location)

        return ReportAnalysisResponse(
            severity=analysis["severity"],
            explanation=analysis["explanation"],
            elaborated_description=analysis["elaborated_description"],
        )

    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Analysis failed: {str(e)}")


if __name__ == "__main__":
    import uvicorn

    uvicorn.run(app, host="0.0.0.0", port=8080)
