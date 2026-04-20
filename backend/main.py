from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
from typing import Literal

# Initialize FastAPI app
app = FastAPI(
    title="AI Crisis Assist Backend",
    description="Backend API for emergency report analysis",
    version="1.0.0",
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

    class Config:
        json_schema_extra = {
            "example": {
                "title": "Fire in Building A",
                "description": "Large fire on the second floor with multiple people inside"
            }
        }


class ReportAnalysisResponse(BaseModel):
    severity: Literal["low", "medium", "high"]
    explanation: str

    class Config:
        json_schema_extra = {
            "example": {
                "severity": "high",
                "explanation": "This report indicates a serious emergency situation requiring immediate attention."
            }
        }


# Helper Functions
def analyze_report(title: str, description: str) -> dict:
    """
    Mock AI analysis function for report severity classification.
    
    Args:
        title: Emergency report title
        description: Emergency report description
    
    Returns:
        Dictionary with severity level and explanation
    """
    # Combine title and description for analysis
    text = f"{title} {description}".lower()
    
    # High severity keywords
    high_keywords = ["fire", "explosion", "accident", "crash", "collision", "death", "dead", "critical"]
    
    # Medium severity keywords
    medium_keywords = ["injury", "injured", "damage", "damaged", "hurt", "bleeding", "stuck", "trapped"]
    
    # Determine severity
    severity = "low"
    
    if any(keyword in text for keyword in high_keywords):
        severity = "high"
    elif any(keyword in text for keyword in medium_keywords):
        severity = "medium"
    
    # Generate explanation
    explanations = {
        "high": "This report indicates a serious emergency situation requiring immediate attention and emergency services.",
        "medium": "This report indicates a moderate emergency situation that requires prompt response and assessment.",
        "low": "This report indicates a low-severity situation. Standard procedures should be followed."
    }
    
    return {
        "severity": severity,
        "explanation": explanations[severity]
    }


# Routes
@app.get("/", tags=["Health"])
async def root() -> dict:
    """Health check endpoint."""
    return {
        "status": "ok",
        "message": "AI Crisis Assist Backend is running",
        "version": "1.0.0"
    }


@app.post("/analyze", response_model=ReportAnalysisResponse, tags=["Analysis"])
async def analyze(request: ReportAnalysisRequest) -> ReportAnalysisResponse:
    """
    Analyze an emergency report and determine severity level.
    
    Args:
        request: ReportAnalysisRequest containing title and description
    
    Returns:
        ReportAnalysisResponse with severity and explanation
    """
    try:
        # Validate input
        if not request.title.strip():
            raise HTTPException(status_code=400, detail="Title cannot be empty")
        
        if not request.description.strip():
            raise HTTPException(status_code=400, detail="Description cannot be empty")
        
        # Perform analysis
        analysis = analyze_report(request.title, request.description)
        
        return ReportAnalysisResponse(
            severity=analysis["severity"],
            explanation=analysis["explanation"]
        )
    
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Analysis failed: {str(e)}")


if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)
