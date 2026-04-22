# Environment & Security Setup Guide

This guide explains how to safely manage API keys and environment variables.

## Security Rules

⚠️ **CRITICAL**: Never commit `.env` files or any files containing:
- API Keys
- Credentials
- Private access tokens
- Database passwords

## Backend Setup (.env)

### 1. Create `.env` file from template

```bash
cd backend
cp .env.example .env
```

### 2. Edit `.env` and add your secrets

```
# backend/.env
GOOGLE_API_KEY=your_actual_gemini_api_key_here
```

### 3. Verify `.env` is in `.gitignore`

```bash
cat .gitignore | grep ".env"
```

Should output:
```
.env
.env.local
```

## Frontend Setup (.env)

### 1. Create `.env` file from template

```bash
cd frontend/app
cp .env.example .env
```

### 2. Edit `.env`

For Firebase credentials (these are safe to commit):
```
# frontend/app/.env
BACKEND_URL=http://127.0.0.1:8000
FIREBASE_API_KEY=your_firebase_api_key
FIREBASE_PROJECT_ID=your_project_id
# ... other Firebase config
```

### 3. Verify `.env` is in `.gitignore`

```bash
cat .gitignore | grep ".env"
```

## .env.example Files

**What to include**: Template structure with placeholder values
```
GOOGLE_API_KEY=your_api_key_here
```

**What NOT to include**: Your actual secrets, credentials, or tokens

## Before Committing

1. **Check git status**:
```bash
git status
```

2. **Verify no `.env` files are staged**:
```bash
git diff --cached --name-only | grep ".env"
```

If any `.env` files appear, remove them:
```bash
git reset -- .env
```

3. **Add file to .gitignore if missing**:
```bash
echo ".env" >> .gitignore
git add .gitignore
git commit -m "Update gitignore to exclude .env files"
```

## If You Accidentally Commit Secrets

If you committed a `.env` file with real credentials:

1. **IMMEDIATELY regenerate all API keys** at their respective services
2. Remove the file from git history:
```bash
git filter-branch --tree-filter 'rm -f backend/.env' -- --all
```
3. Force push:
```bash
git push origin --force --all
```

## Running the Application

### Backend
```bash
cd backend
pip install -r requirements.txt
python -m dotenv run uvicorn main:app --reload
# OR
source .env  # Load environment variables
uvicorn main:app --reload
```

### Frontend
```bash
cd frontend/app
flutter pub get
flutter run -d chrome
```

## GitHub Actions / CI/CD

For CI/CD pipelines, set secrets in GitHub:

1. Go to repository Settings → Secrets and variables → Actions
2. Add new secret: `GOOGLE_API_KEY`
3. Reference in workflows: `${{ secrets.GOOGLE_API_KEY }}`

## Common Issues

### "GOOGLE_API_KEY environment variable is not set"
- Solution: Create `.env` file in backend directory
- Ensure file is named exactly `.env` (not `.env.txt`)

### ".env file was accidentally committed"
- Solution: Follow "If You Accidentally Commit Secrets" section above
- Regenerate all credentials immediately

### API Key still showing in git history
- Solution: Use `git filter-branch` to rewrite history
- Consider using GitHub's secret scanning

## Checklist Before Merging

- [ ] `.env` files are in `.gitignore`
- [ ] No `.env` files shown in `git status`
- [ ] `.env.example` files exist with only templates
- [ ] No credentials in code comments
- [ ] All API keys are in `.env` (not in code)
- [ ] `.env` is not in any commits (`git log --all -- .env`)

---

**Remember**: It's easier to prevent credential leaks than to recover from them!
