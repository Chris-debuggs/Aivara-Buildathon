# Docker Setup Guide

This guide explains how to run the Aivara application using Docker and Docker Compose.

## Quick Start

### 1. Prerequisites
- Docker installed ([get Docker](https://www.docker.com/get-started))
- Docker Compose v2+ (usually installed with Docker Desktop)
- `.env` file configured (copy from `.env.example`)

### 2. Setup Environment Variables

```bash
# Copy the example env file
cp .env.example .env

# Edit `.env` with your actual credentials:
# - POSTGRES_PASSWORD: secure password for database
# - SECRET_KEY: secure random key for FastAPI (generate one: openssl rand -hex 32)
# - OPENROUTER_API_KEY: if using OpenRouter API
# - OLLAMA_BASE_URL: adjust if running Ollama differently
```

### 3. Build and Start Services

```bash
# Build the backend Docker image
docker-compose build

# Start all services (PostgreSQL + FastAPI backend)
docker-compose up -d

# Check logs
docker-compose logs -f backend
docker-compose logs -f postgres
```

### 4. Verify Services are Running

```bash
# List running containers
docker-compose ps

# Test backend health
curl http://localhost:8000/docs
```

## Configuration Details

### PostgreSQL (Database)

- **Image**: `postgres:16-alpine` (lightweight)
- **Container**: `aivara-postgres`
- **Port**: `5432` (accessible from host via `localhost:5432`)
- **Credentials**: Set in `.env`
  - User: `POSTGRES_USER` (default: `aivara_user`)
  - Password: `POSTGRES_PASSWORD` (default: `aivara_password`)
  - Database: `POSTGRES_DB` (default: `aivara_db`)
- **Volume**: `postgres_data` (persistent storage)
- **Health Check**: Runs `pg_isready` every 10 seconds

### FastAPI Backend

- **Base Image**: `python:3.12-slim-buster`
- **Container**: `aivara-backend`
- **Port**: `8000`
- **Dependencies**: Depends on PostgreSQL being healthy
- **Volumes**:
  - `./uploads` → `/app/uploads` (for uploaded reports)
  - `./vectorstore` → `/app/vectorstore` (for ChromaDB)
  - `./logs` → `/app/logs` (for application logs)
- **Environment Variables**: Automatically configured from `.env`

### Optional: Ollama Service

To run Ollama in Docker (uncomment in `docker-compose.yml`):

```bash
# Uncomment the `ollama` service in docker-compose.yml
# Change OLLAMA_BASE_URL in `.env` to: http://ollama:11434
docker-compose up -d

# Pull models (in separate terminal)
docker-compose exec ollama ollama pull llama3.2
docker-compose exec ollama ollama pull embeddinggemma:latest
```

**Note**: Ollama can be resource-intensive. If running on host machine instead:
- Keep `OLLAMA_BASE_URL=http://host.docker.internal:11434` (Docker Desktop)
- Or `OLLAMA_BASE_URL=http://172.17.0.1:11434` (Linux)
- Ensure Ollama runs on host: `ollama serve`

## Common Operations

### View Logs
```bash
# All services
docker-compose logs -f

# Specific service
docker-compose logs -f backend
docker-compose logs -f postgres
```

### Stop Services
```bash
# Stop all containers (keeps volumes)
docker-compose stop

# Stop and remove containers (keeps volumes)
docker-compose down

# Remove everything including volumes (⚠️ deletes database data)
docker-compose down -v
```

### Access Database

From host machine:
```bash
# Using psql (if installed)
psql -h localhost -U aivara_user -d aivara_db -p 5432

# Or use the container
docker-compose exec postgres psql -U aivara_user -d aivara_db
```

### Rebuild Backend

After code changes:
```bash
docker-compose build backend
docker-compose up -d backend
```

### Run Backend Tests

```bash
docker-compose exec backend python -m pytest tests/ -v
```

## Production Deployment

### Security Checklist

- [ ] Change `POSTGRES_PASSWORD` to a strong password
- [ ] Generate a secure `SECRET_KEY`: `openssl rand -hex 32`
- [ ] Set `ENVIRONMENT=production`
- [ ] Configure proper logging and monitoring (Sentry, DataDog, etc.)
- [ ] Enable HTTPS/TLS (use reverse proxy like Nginx)
- [ ] Set up automated backups for `postgres_data` volume
- [ ] Configure rate limiting in FastAPI
- [ ] Review CORS settings for frontend URL

### Running on a Server

1. Install Docker and Docker Compose on the server
2. Clone the repository
3. Copy `.env.example` to `.env` and configure securely
4. Start services: `docker-compose up -d`
5. Set up a reverse proxy (Nginx/Caddy) for HTTPS
6. Configure firewall rules (only allow 80/443 for HTTP/HTTPS, internal only for 5432)
7. Set up automated backups:
   ```bash
   # Backup PostgreSQL
   docker-compose exec postgres pg_dump -U aivara_user aivara_db > backup.sql
   
   # Backup volumes
   docker run --rm -v aivara_postgres_data:/data -v $(pwd):/backup \
     alpine tar czf /backup/postgres-backup.tar.gz /data
   ```

### Scaling Notes

For production with multiple backend instances:
1. Use `docker-compose` with multiple replicas or Kubernetes
2. Use a load balancer (Nginx/HAProxy)
3. Use external PostgreSQL database (RDS, Azure Database, etc.)
4. Use managed vector store (Pinecone, Weaviate) instead of local ChromaDB
5. Use cloud storage (S3, Azure Blob) for file uploads

## Troubleshooting

### Backend can't connect to PostgreSQL
```bash
# Check PostgreSQL is healthy
docker-compose ps postgres

# Check logs
docker-compose logs postgres

# Verify CONNECTION string in backend logs
docker-compose logs backend | grep DATABASE_URL
```

### Ports already in use
```bash
# Change ports in docker-compose.yml or override in .env
# Or find and stop the conflicting service:
lsof -i :8000  # macOS/Linux
netstat -ano | findstr :8000  # Windows
```

### Out of disk space
```bash
# Clean up unused Docker resources
docker system prune -a

# Check volume sizes
docker system df

# Remove old volumes if needed (⚠️ will lose data)
docker volume prune
```

### Ollama connection timeout
- Ensure Ollama is running on host: `ollama serve`
- Check firewall isn't blocking port 11434
- If using Docker Desktop, use `host.docker.internal:11434` for Mac/Windows

## Next Steps

1. **Frontend**: Containerize Next.js frontend
   ```dockerfile
   # frontend/Dockerfile
   FROM node:20-alpine AS builder
   WORKDIR /app
   COPY frontend/package*.json ./
   RUN npm install
   COPY frontend . 
   RUN npm run build
   
   FROM node:20-alpine
   WORKDIR /app
   COPY --from=builder /app/.next /app/.next
   COPY --from=builder /app/public /app/public
   COPY --from=builder /app/node_modules /app/node_modules
   COPY frontend/package*.json ./
   EXPOSE 3000
   CMD ["npm", "start"]
   ```

2. **Add to docker-compose.yml**:
   ```yaml
   frontend:
     build:
       context: ./frontend
       dockerfile: Dockerfile
     container_name: aivara-frontend
     ports:
       - "3000:3000"
     environment:
       NEXT_PUBLIC_API_URL: http://localhost:8000
     depends_on:
       - backend
     networks:
       - aivara-network
   ```

3. **Monitoring**: Add services like Prometheus, Grafana, Sentry
4. **CI/CD**: Set up GitHub Actions to build and push Docker images to registry (Docker Hub, ECR, etc.)

---

For questions or issues, check Docker documentation: https://docs.docker.com/
