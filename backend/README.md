# AI Crisis Assist Backend

Production-ready FastAPI backend for emergency report analysis using Google Vertex AI (Gemini).

## Prerequisites

- Python 3.10+
- Google Cloud API Key (Gemini API)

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

3. Set up environment variables:

**Option A: Using .env file (Recommended)**

Copy `.env.example` to `.env` and add your API key:
```bash
cp .env.example .env
```

Then edit `.env`:
```
GOOGLE_API_KEY=your_actual_gemini_api_key_here
```

**Option B: Export directly**
```bash
export GOOGLE_API_KEY="your-google-api-key-here"
```

**Get your API key:**
1. Visit https://ai.google.dev/
2. Click "Get API key"
3. Create a new API key for Gemini
4. Copy it to your `.env` file

⚠️ **IMPORTANT**: Never commit `.env` file. It's in `.gitignore` for security.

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

Response:
```json
{
  "status": "ok",
  "message": "AI Crisis Assist Backend is running (Vertex AI enabled)",
  "version": "2.0.0",
  "ai_model": "Gemini 1.5 Flash"
}
```

### Analyze Report (with Vertex AI)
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
  "explanation": "This is a critical emergency requiring immediate evacuation and emergency services dispatch. Multiple occupants are in danger."
}
```

## Severity Levels

- **high**: Critical emergencies requiring immediate action
- **medium**: Moderate emergencies requiring prompt response
- **low**: Low-severity situations requiring standard procedures

## Testing with curl

```bash
curl -X POST "http://localhost:8000/analyze" \
  -H "Content-Type: application/json" \
  -d '{
    "title": "Fire in Building A",
    "description": "Large fire with multiple people inside"
  }'
```

## AI Model

- **Model**: Gemini 1.5 Flash
- **Provider**: Google Generative AI
- **Analysis**: Real-time text analysis for emergency severity classification

## Error Handling

- If the AI service fails, the API returns a fallback response with medium severity
- All validation errors return 400 Bad Request
- Server errors return 500 Internal Server Error

## Environment Variables

- `GOOGLE_API_KEY`: Your Google Generative AI API key (required)

## Features

✅ Real-time AI analysis using Google Gemini
✅ JSON-based severity classification
✅ Comprehensive error handling with fallback
✅ Production-ready FastAPI backend
✅ CORS enabled for frontend integration
✅ Automatic API documentation (Swagger & ReDoc)

## Deployment

For production deployment to Google Cloud Run:

1. Create a `.env.production` file with your API key
2. Deploy using `gcloud run deploy`
3. Set environment variables in Cloud Run configuration

## Architecture

```
FastAPI App
    ↓
Request Validation (Pydantic)
    ↓
Gemini AI Analysis
    ↓
Response Formatting
    ↓
JSON Response to Client
```

## Future Enhancements

- Add database persistence (Cloud Firestore)
- Implement request caching
- Add authentication (Firebase Auth)
- Add request rate limiting
- Add detailed logging and monitoring
