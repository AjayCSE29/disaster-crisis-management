#!/bin/bash

# Setup script for AI Crisis Assist
# Run this after cloning the repository

echo "🔐 AI Crisis Assist Setup Script"
echo "================================="
echo ""

# Backend setup
echo "📦 Setting up backend..."
cd backend

if [ ! -f ".env" ]; then
    echo "Creating .env file from .env.example..."
    cp .env.example .env
    echo "⚠️  IMPORTANT: Edit backend/.env and add your GOOGLE_API_KEY"
    echo "   Get it from: https://ai.google.dev/"
else
    echo "✓ backend/.env already exists"
fi

echo ""
echo "Installing Python dependencies..."
python3 -m venv venv
source venv/bin/activate  # On Windows: venv\Scripts\activate
pip install -r requirements.txt
echo "✓ Backend dependencies installed"

cd ..

# Frontend setup
echo ""
echo "📱 Setting up frontend..."
cd frontend/app

if [ ! -f ".env" ]; then
    echo "Creating .env file from .env.example..."
    cp .env.example .env
    echo "✓ Frontend .env created (Firebase config is optional for local dev)"
else
    echo "✓ frontend/app/.env already exists"
fi

echo "Installing Flutter dependencies..."
flutter pub get
echo "✓ Frontend dependencies installed"

cd ../..

# Verification
echo ""
echo "✅ Setup Complete!"
echo ""
echo "📋 Next steps:"
echo "1. Edit backend/.env and add your GOOGLE_API_KEY"
echo "2. Verify .env files are in .gitignore (already added)"
echo "3. Start backend: cd backend && source venv/bin/activate && uvicorn main:app --reload"
echo "4. Start frontend: cd frontend/app && flutter run -d chrome"
echo ""
echo "🔒 Security reminder:"
echo "   - Never commit .env files"
echo "   - Never share your API keys"
echo "   - Use .env.example for templates only"
echo ""
