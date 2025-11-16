#!/bin/bash

# Frontend Connection Diagnostic Script
# Run this to verify frontend-backend connectivity

echo "=== Aivara Frontend Connection Diagnostic ==="
echo ""

# Check if backend is running
echo "1. Checking Backend Connection..."
BACKEND_HEALTH=$(curl -s -o /dev/null -w "%{http_code}" http://localhost:8000/docs)
if [ "$BACKEND_HEALTH" = "200" ]; then
  echo "✓ Backend is running on http://localhost:8000"
else
  echo "✗ Backend not responding (HTTP $BACKEND_HEALTH)"
  echo "  Fix: Start backend with: python -m uvicorn app.main:app --reload"
fi

echo ""
echo "2. Checking CORS Configuration..."
CORS_TEST=$(curl -s -X OPTIONS http://localhost:8000/ \
  -H "Origin: http://localhost:3000" \
  -H "Access-Control-Request-Method: GET" \
  -o /dev/null -w "%{http_code}")

if [ "$CORS_TEST" = "200" ]; then
  echo "✓ CORS appears to be configured"
else
  echo "⚠ CORS may not be configured (HTTP $CORS_TEST)"
fi

echo ""
echo "3. Checking Frontend .env.local..."
if [ -f "frontend/.env.local" ]; then
  echo "✓ frontend/.env.local exists"
  echo "  Content:"
  grep "NEXT_PUBLIC_API" frontend/.env.local | sed 's/^/    /'
else
  echo "✗ frontend/.env.local not found"
  echo "  Create it with: cp frontend/.env.example frontend/.env.local"
fi

echo ""
echo "4. Checking Frontend is running..."
FRONTEND_HEALTH=$(curl -s -o /dev/null -w "%{http_code}" http://localhost:3000)
if [ "$FRONTEND_HEALTH" = "200" ] || [ "$FRONTEND_HEALTH" = "308" ]; then
  echo "✓ Frontend is running on http://localhost:3000"
else
  echo "✗ Frontend not responding (HTTP $FRONTEND_HEALTH)"
  echo "  Fix: Start frontend with: cd frontend && npm run dev"
fi

echo ""
echo "5. Testing API Endpoints..."
echo "  Testing /auth/register endpoint..."
AUTH_TEST=$(curl -s -X POST http://localhost:8000/auth/register \
  -H "Content-Type: application/json" \
  -d '{"email":"test@test.com","password":"Test123!","full_name":"Test"}' \
  -o /dev/null -w "%{http_code}")
if [ "$AUTH_TEST" = "201" ] || [ "$AUTH_TEST" = "400" ]; then
  echo "  ✓ Auth endpoint responding"
else
  echo "  ✗ Auth endpoint not responding (HTTP $AUTH_TEST)"
fi

echo ""
echo "=== Summary ==="
echo "If all checks pass, the connection should work."
echo "If not, check the specific error messages above."
echo ""
echo "Common fixes:"
echo "1. Start backend: python -m uvicorn app.main:app --reload"
echo "2. Start frontend: cd frontend && npm run dev"
echo "3. Verify .env.local: frontend/.env.local with NEXT_PUBLIC_API_URL=http://localhost:8000"
echo "4. Clear browser cache: Open DevTools > Application > Clear All"
