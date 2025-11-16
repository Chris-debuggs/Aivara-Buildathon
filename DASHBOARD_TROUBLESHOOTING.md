# Dashboard Issues - Diagnosis & Fixes

## Identified Issues

### 1. **Missing `/reports` endpoint in Reports Router**
   - **Problem**: Frontend calls `api.getReports()` which hits `/reports/` endpoint
   - **Location**: `frontend/lib/api.ts` → `api.getReports()`
   - **Expected**: GET `/api/reports/` should return list of reports
   - **Status**: Need to verify route exists

### 2. **Doctor Dashboard API Endpoint**
   - **Frontend**: Calls `api.getDoctorPendingReports()` → `/doctor/reports/pending`
   - **Backend**: Route exists in `api/routes/doctor.py` at `@router.get("/reports/pending")`
   - **Issue**: Make sure authorization is working correctly

### 3. **Frontend useReports Hook**
   - **Status**: Hooks look correct
   - **Issue**: May fail if API returns 401 or 500 errors

### 4. **API Client Configuration**
   - **Base URL**: `process.env.NEXT_PUBLIC_API_URL || 'http://localhost:8000'`
   - **Issue**: Frontend needs NEXT_PUBLIC_API_URL env var set in `.env.local` or `.env`

### 5. **CORS Configuration**
   - **Status**: Configured in `app/main.py`
   - **Origins**: localhost:3000, localhost:3001, 127.0.0.1:3000, 127.0.0.1:3001
   - **Issue**: Should work but verify no credential issues

## Quick Diagnostic Steps

1. **Check Backend is Running**:
   ```bash
   # In a terminal at project root
   python -m uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
   ```

2. **Check API Endpoints**:
   ```bash
   curl -H "Authorization: Bearer YOUR_TOKEN" http://localhost:8000/reports/
   curl -H "Authorization: Bearer YOUR_TOKEN" http://localhost:8000/doctor/reports/pending
   ```

3. **Check Frontend Env**:
   ```bash
   # In frontend/.env.local or frontend/.env
   NEXT_PUBLIC_API_URL=http://localhost:8000
   ```

4. **Check Browser Console** (in DevTools):
   - Look for 401, 404, 500 errors
   - Check Network tab for failed API calls
   - Check if Authorization header is being sent

## Common Issues & Fixes

### Issue A: "Doctor and other things are not working"

**Symptoms**:
- Dashboard shows no reports
- Doctor dashboard shows no pending reports
- 404 or 401 errors in browser console

**Root Causes**:
1. Backend not running
2. Token not stored in localStorage
3. API endpoint mismatch
4. CORS issue
5. Database is empty

**Fixes**:

#### Fix 1: Ensure Backend is Running
```bash
# Terminal 1: Start backend
cd C:\Users\cnevi\OneDrive\Desktop\Final\Aivara
python -m uvicorn app.main:app --reload
```

#### Fix 2: Check Frontend Environment Variables
```bash
# frontend/.env.local (create if doesn't exist)
NEXT_PUBLIC_API_URL=http://localhost:8000
```

#### Fix 3: Verify Database Tables Exist
```bash
# Backend will auto-create tables on startup
# But check if it failed by looking for errors in backend logs
```

#### Fix 4: Test API Manually
```bash
# Get a token first (register then login)
curl -X POST http://localhost:8000/auth/register \
  -H "Content-Type: application/json" \
  -d '{"email":"test@test.com","password":"Test123!","full_name":"Test User"}'

# Then login
curl -X POST http://localhost:8000/auth/token \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "username=test@test.com&password=Test123!"

# Then use the token to fetch reports
curl -H "Authorization: Bearer YOUR_TOKEN_HERE" \
  http://localhost:8000/reports/
```

#### Fix 5: Clear Browser Cache
1. Open DevTools (F12)
2. Go to Application → Local Storage
3. Delete all entries for `localhost:3000`
4. Hard refresh (Ctrl+Shift+R)

#### Fix 6: Check Database Connection
In `config.py`, ensure:
```python
DATABASE_URL = os.getenv(
    "DATABASE_URL",
    "sqlite:///./test.db"  # Default SQLite
)
```

## API Endpoint Checklist

Patient Dashboard needs:
- [ ] `GET /reports/` - List all patient reports
- [ ] `POST /reports/upload` - Upload new report
- [ ] `GET /reports/{id}` - Get report details
- [ ] `POST /ai/analyze/{id}` - Reanalyze report

Doctor Dashboard needs:
- [ ] `POST /doctor/register_doctor` - Register doctor
- [ ] `POST /doctor/token_doctor` - Doctor login
- [ ] `GET /doctor/reports/pending` - Get pending reports
- [ ] `GET /doctor/reports/{id}` - Get report to review
- [ ] `POST /doctor/reports/{id}/review` - Submit review

## If Dashboard Still Not Working

### Debug Step 1: Enable Detailed Logging
In `frontend/lib/api.ts`, add logging to interceptors:
```typescript
this.client.interceptors.response.use(
  (response) => {
    console.log('[API Response]', response.config.url, response.status);
    return response;
  },
  (error: AxiosError) => {
    console.error('[API Error]', error.config?.url, error.status, error.response?.data);
    return Promise.reject(error);
  }
);
```

### Debug Step 2: Check Backend Logs
Watch backend terminal for errors:
```
ERROR processing request...
ValidationError: ...
SQLAlchemyError: ...
```

### Debug Step 3: Test Database
```bash
# If using SQLite
sqlite3 ./test.db ".tables"

# If using PostgreSQL
psql -U aivara_user -d aivara_db -c "\dt"
```

## Next Steps if Issues Persist

1. Provide:
   - Browser console errors (screenshot)
   - Network tab failed requests
   - Backend console output
   - Frontend `.env` or `.env.local` content

2. I can then:
   - Debug specific API endpoints
   - Fix model/schema mismatches
   - Ensure proper authentication flow
   - Update API client if needed

---

**Quick Start to Test Everything**:

Terminal 1 - Start Backend:
```bash
cd C:\Users\cnevi\OneDrive\Desktop\Final\Aivara
python -m uvicorn app.main:app --reload
```

Terminal 2 - Start Frontend:
```bash
cd C:\Users\cnevi\OneDrive\Desktop\Final\Aivara\frontend
npm run dev
```

Then:
1. Open http://localhost:3000
2. Register/Login
3. Upload a report
4. Check if dashboard shows the report
5. Share report to doctor
6. Login as doctor
7. Check doctor dashboard for pending reports

If any step fails, check browser console and backend logs for error messages.
