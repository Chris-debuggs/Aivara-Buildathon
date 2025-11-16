# Frontend Connection Issues - Complete Fix Guide

## Problem
Frontend (Next.js on port 3000) cannot connect to backend (FastAPI on port 8000) for patient and doctor dashboards.

## Root Causes

1. **Missing Frontend Environment Variables** → Backend URL not configured
2. **Backend Not Running** → No API to connect to
3. **CORS Issues** → Browser blocks cross-origin requests
4. **API Client Not Using Right Endpoints** → Wrong or missing routes
5. **Token Not Being Stored** → Authentication fails
6. **Database Empty** → No data to display

## Complete Fix (Do These Steps in Order)

### Step 1: Create Frontend Environment File

Create `frontend/.env.local`:

```bash
# In frontend directory:
cat > .env.local << EOF
# Backend API Configuration
NEXT_PUBLIC_API_URL=http://localhost:8000
NEXT_PUBLIC_API_BASE_URL=http://localhost:8000/api

# Optional: If using separate doctor endpoint
NEXT_PUBLIC_DOCTOR_API_URL=http://localhost:8000/doctor

# Environment
NEXT_ENV=development
EOF
```

### Step 2: Start Backend in a Separate Terminal

```bash
# Terminal 1: Backend
cd C:\Users\cnevi\OneDrive\Desktop\Final\Aivara
python -m uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

Wait until you see:
```
INFO:     Uvicorn running on http://0.0.0.0:8000
```

### Step 3: Start Frontend in a Separate Terminal

```bash
# Terminal 2: Frontend
cd C:\Users\cnevi\OneDrive\Desktop\Final\Aivara\frontend
npm run dev
```

Wait until you see:
```
✓ Ready in XXXms
```

### Step 4: Test Backend API Directly

Open a browser and go to:
- http://localhost:8000/docs (Swagger UI for API testing)
- http://localhost:8000/openapi.json (API specification)

Both should work.

### Step 5: Clear Frontend Cache and Hard Refresh

1. Open http://localhost:3000 in browser
2. Press **F12** to open DevTools
3. Go to **Application** tab
4. Click **Local Storage** → **http://localhost:3000**
5. Click **Clear All**
6. Close DevTools
7. Press **Ctrl+Shift+R** (hard refresh)

### Step 6: Test Patient Flow

1. Click **Register** → Create new account
2. Fill in email, password, full name
3. Click **Register**
4. Should redirect to Dashboard
5. Click **Upload Report** → Upload a test PDF or image
6. Check if report appears in dashboard

If this works, frontend-backend connection is established.

### Step 7: Test Doctor Flow

1. Open Incognito Window (Ctrl+Shift+N)
2. Go to http://localhost:3000/doctor/login
3. Use test credentials:
   - Email: `ravi.kumar@kmchhospitals.com`
   - Password: `Doctor@123`
4. Should see Doctor Dashboard with pending reports
5. If no pending reports, share a patient report to this doctor first

### Step 8: Verify All Connections Working

Open DevTools **Network** tab and check:
- ✓ Requests to `http://localhost:8000/reports/` returning data
- ✓ Requests to `http://localhost:8000/auth/token` returning token
- ✓ Requests to `http://localhost:8000/doctor/reports/pending` returning reports
- ✓ No **401 (Unauthorized)** errors
- ✓ No **CORS** errors

## If Still Not Working

### Debug: Check Backend Logs

Look at Terminal 1 (backend) for errors:

```
ERROR: POST /auth/token - 404 Not Found
ERROR: Column 'user_id' not found in database
ERROR: CORS not configured properly
```

**Fix each error based on the message.**

### Debug: Check Frontend Logs

In browser DevTools **Console** tab, look for:

```javascript
GET http://localhost:8000/reports/ 404 (Not Found)
Cross-Origin Request Blocked
Token undefined
Failed to fetch data
```

**Common fixes:**

| Error | Fix |
|-------|-----|
| `404 Not Found` | Backend endpoint doesn't exist - check API routes |
| `Cross-Origin Request Blocked` | CORS not enabled - verify `app/main.py` has CORS middleware |
| `undefined is not an object` | Token not stored - check localStorage in DevTools |
| `Failed to fetch` | Backend not running - start it in terminal |

### Debug: Test Individual Endpoints

In browser console, run:

```javascript
// Test if API URL is configured
console.log('API URL:', process.env.NEXT_PUBLIC_API_URL);

// Test if token exists
console.log('Token:', localStorage.getItem('token'));
console.log('User:', localStorage.getItem('user'));

// Test API call (replace TOKEN with actual token)
fetch('http://localhost:8000/reports/', {
  headers: {
    'Authorization': 'Bearer TOKEN_HERE'
  }
})
.then(r => r.json())
.then(console.log)
.catch(console.error);
```

### Debug: Rebuild Frontend

If env vars not loading:

```bash
cd frontend
rm -rf .next node_modules/.cache
npm run dev
```

## Working Connection Checklist

- [ ] Backend running on http://localhost:8000
- [ ] Frontend running on http://localhost:3000
- [ ] `.env.local` file created in `frontend/` directory
- [ ] NEXT_PUBLIC_API_URL=http://localhost:8000 in `.env.local`
- [ ] Browser cache cleared (DevTools → Clear All)
- [ ] Can login as patient
- [ ] Can upload report
- [ ] Report appears in dashboard
- [ ] Can login as doctor
- [ ] Doctor dashboard shows pending reports
- [ ] Network tab shows 200 OK responses
- [ ] No CORS or 401 errors in console

## API Endpoints Being Used

### Patient Flow
- `POST /auth/register` - Register patient
- `POST /auth/token` - Patient login
- `GET /reports/` - Get patient's reports
- `POST /reports/upload` - Upload report
- `GET /reports/{id}` - Get report details

### Doctor Flow
- `POST /doctor/register_doctor` - Register doctor
- `POST /doctor/token_doctor` - Doctor login
- `GET /doctor/reports/pending` - Get pending reports
- `GET /doctor/reports/{id}` - Get report for review
- `POST /doctor/reports/{id}/review` - Submit review

## If Backend Returns Errors

### Error: "Table 'user' does not exist"
**Fix**: Database not initialized
```bash
# Backend will auto-create tables on startup
# If it fails, check database permissions
```

### Error: "Cannot find module 'services.ollama_service'"
**Fix**: Missing Python dependencies
```bash
pip install -r requirements.txt
```

### Error: "CORS blocked request"
**Fix**: CORS not configured or frontend URL not in allowed origins
- Check `app/main.py` has CORS middleware
- Verify `http://localhost:3000` is in `allow_origins`

## Quick Reference Commands

**Start Backend:**
```bash
python -m uvicorn app.main:app --reload
```

**Start Frontend:**
```bash
cd frontend && npm run dev
```

**Build Production:**
```bash
# Backend: No build needed (Python)
# Frontend:
cd frontend && npm run build && npm start
```

**Test API in CLI:**
```bash
# Register
curl -X POST http://localhost:8000/auth/register \
  -H "Content-Type: application/json" \
  -d '{"email":"test@test.com","password":"Test123!","full_name":"Test User"}'

# Login (returns token)
curl -X POST http://localhost:8000/auth/token \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "username=test@test.com&password=Test123!"

# Get reports (replace TOKEN)
curl -H "Authorization: Bearer TOKEN" \
  http://localhost:8000/reports/
```

---

**Still having issues?** Provide:
1. Backend terminal output with the error
2. Frontend console error (DevTools → Console)
3. Network request that fails (DevTools → Network tab)
4. Your `.env.local` file content (without sensitive data)

Then I can provide specific fixes.
