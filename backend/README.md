# AI Crisis Assist Backend

Production-ready FastAPI backend for emergency report analysis.

## Setup

1. Create virtual environment:
```bash
python3 -m venv venv
source venv/bin/activate  # On Windows: venv\Scripts\activate
```

2. Install dependencies:
```bash
pip install -r requirements.txt
```

## Run

```bash
uvicorn main:app --reload
```

Server will be available at `http://localhost:8000`

## API Documentation

- **Swagger UI**: http://localhost:8000/docs
- **ReDoc**: http://localhost:8000/redoc

## Endpoints

### Health Check
```
GET /
```

### Analyze Report
```
POST /analyze
Content-Type: application/json

{
  "title": "Fire in Building A",
  "description": "Large fire on second floor with multiple people inside"
}
```

Response:
```json
{
  "severity": "high",
  "explanation": "This report indicates a serious emergency situation requiring immediate attention and emergency services."
}
```

## Severity Levels

- **high**: Critical emergencies (fire, explosion, accident, crash, death)
- **medium**: Moderate emergencies (injury, damage, bleeding, trapped)
- **low**: Low-severity situations

## Testing with curl

```bash
curl -X POST "http://localhost:8000/analyze" \
  -H "Content-Type: application/json" \
  -d '{
    "title": "Fire in Building A",
    "description": "Large fire with multiple people inside"
  }'
```

## Future Enhancements

- Integrate Vertex AI for advanced NLP analysis
- Add authentication (Firebase Auth)
- Add database persistence (Cloud Firestore)
- Add logging and monitoring
- Deploy to Google Cloud Run
