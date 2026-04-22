@echo off
REM Setup script for AI Crisis Assist (Windows)
REM Run this after cloning the repository

echo.
echo 🔐 AI Crisis Assist Setup Script (Windows)
echo =========================================
echo.

REM Backend setup
echo 📦 Setting up backend...
cd backend

if not exist ".env" (
    echo Creating .env file from .env.example...
    copy .env.example .env
    echo ⚠️  IMPORTANT: Edit backend\.env and add your GOOGLE_API_KEY
    echo    Get it from: https://ai.google.dev/
) else (
    echo ✓ backend\.env already exists
)

echo.
echo Installing Python dependencies...
python -m venv venv
call venv\Scripts\activate.bat
pip install -r requirements.txt
echo ✓ Backend dependencies installed

cd..

REM Frontend setup
echo.
echo 📱 Setting up frontend...
cd frontend\app

if not exist ".env" (
    echo Creating .env file from .env.example...
    copy .env.example .env
    echo ✓ Frontend .env created
) else (
    echo ✓ frontend\app\.env already exists
)

echo Installing Flutter dependencies...
flutter pub get
echo ✓ Frontend dependencies installed

cd ..\..

REM Verification
echo.
echo ✅ Setup Complete!
echo.
echo 📋 Next steps:
echo 1. Edit backend\.env and add your GOOGLE_API_KEY
echo 2. Verify .env files are in .gitignore (already added)
echo 3. Start backend: cd backend ^&^& venv\Scripts\activate.bat ^&^& uvicorn main:app --reload
echo 4. Start frontend: cd frontend\app ^&^& flutter run -d chrome
echo.
echo 🔒 Security reminder:
echo    - Never commit .env files
echo    - Never share your API keys
echo    - Use .env.example for templates only
echo.
pause
