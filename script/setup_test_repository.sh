#!/bin/bash

# Test Repository Setup Script
# This script creates a sample repository structure for testing the GitLab CI/CD pipeline

set -e

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration
TEST_REPO_DIR="${1:-./test-gitlab-repo}"
NUM_SERVICES="${2:-3}"

echo -e "${BLUE}=== GitLab CI/CD Test Repository Setup ===${NC}"
echo ""

# Create test repository directory
echo -e "${GREEN}Creating test repository directory: ${TEST_REPO_DIR}${NC}"
mkdir -p "${TEST_REPO_DIR}"
cd "${TEST_REPO_DIR}"

# Initialize git repository
echo -e "${GREEN}Initializing git repository...${NC}"
if [ ! -d .git ]; then
    git init
    git config user.email "test@example.com"
    git config user.name "Test User"
fi

# Create docker directory structure
echo -e "${GREEN}Creating docker directory structure...${NC}"
mkdir -p docker

# Create sample services
for i in $(seq 1 ${NUM_SERVICES}); do
    SERVICE_NAME="test-service-${i}"
    SERVICE_DIR="docker/${SERVICE_NAME}"
    
    echo -e "${BLUE}  Creating service: ${SERVICE_NAME}${NC}"
    mkdir -p "${SERVICE_DIR}"
    
    # Create sample Dockerfile
    cat > "${SERVICE_DIR}/Dockerfile" <<EOF
# Sample Dockerfile for ${SERVICE_NAME}
FROM python:3.11-slim

WORKDIR /app

# Install dependencies
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy application code
COPY . .

# Expose port
EXPOSE 8000

# Run application
CMD ["python", "app.py"]
EOF

    # Create sample requirements.txt
    cat > "${SERVICE_DIR}/requirements.txt" <<EOF
fastapi==0.104.1
uvicorn==0.24.0
pydantic==2.5.0
EOF

    # Create sample app.py
    cat > "${SERVICE_DIR}/app.py" <<EOF
from fastapi import FastAPI

app = FastAPI()

@app.get("/")
def read_root():
    return {"service": "${SERVICE_NAME}", "status": "healthy"}

@app.get("/health")
def health_check():
    return {"status": "ok"}
EOF

done

# Create src directory structure (matching the real repository)
echo -e "${GREEN}Creating src directory structure...${NC}"
mkdir -p src/agentic_platform/service
mkdir -p src/agentic_platform/agent
mkdir -p src/agentic_platform/core

# Create sample core files
cat > src/agentic_platform/core/__init__.py <<EOF
"""Core platform utilities"""
__version__ = "1.0.0"
EOF

# Create sample service files
for i in $(seq 1 ${NUM_SERVICES}); do
    SERVICE_NAME="test-service-${i}"
    SERVICE_DIR="src/agentic_platform/service/${SERVICE_NAME}"
    
    mkdir -p "${SERVICE_DIR}"
    cat > "${SERVICE_DIR}/__init__.py" <<EOF
"""${SERVICE_NAME} service implementation"""
EOF
    
    cat > "${SERVICE_DIR}/service.py" <<EOF
"""Main service logic for ${SERVICE_NAME}"""

class ${SERVICE_NAME^}Service:
    def __init__(self):
        self.name = "${SERVICE_NAME}"
    
    def process(self, data):
        return {"service": self.name, "data": data}
EOF
done

# Create deploy directory with build script
echo -e "${GREEN}Creating deploy directory...${NC}"
mkdir -p deploy

cat > deploy/build-container.sh <<'EOF'
#!/bin/bash

# Mock build script for testing
# In a real scenario, this would build and push to ECR

set -e

SERVICE_NAME=$1

if [ -z "$SERVICE_NAME" ]; then
    echo "Error: Service name required"
    exit 1
fi

echo "Building container for service: $SERVICE_NAME"
echo "Checking docker directory: docker/$SERVICE_NAME"

if [ ! -d "docker/$SERVICE_NAME" ]; then
    echo "Error: Service directory not found"
    exit 1
fi

if [ ! -f "docker/$SERVICE_NAME/Dockerfile" ]; then
    echo "Error: Dockerfile not found"
    exit 1
fi

echo "Building Docker image..."
echo "Tagging image..."
echo "Pushing to ECR..."
echo "Build completed successfully for $SERVICE_NAME"
EOF

chmod +x deploy/build-container.sh

# Create .gitlab-ci.yml (copy from parent if exists, otherwise create minimal)
echo -e "${GREEN}Creating .gitlab-ci.yml...${NC}"
if [ -f "../.gitlab-ci.yml" ]; then
    cp ../.gitlab-ci.yml .
    echo -e "${YELLOW}  Copied .gitlab-ci.yml from parent directory${NC}"
else
    cat > .gitlab-ci.yml <<'EOF'
# GitLab CI/CD Pipeline for Container Builds
# This is a minimal template - replace with actual pipeline configuration

stages:
  - detect-changes
  - build
  - summary

variables:
  AWS_REGION: "us-east-1"

detect-changes:
  stage: detect-changes
  image: amazon/aws-cli:latest
  script:
    - echo "Detecting changes..."
    - echo "SERVICES_TO_BUILD=[\"test-service-1\"]" > build.env
  artifacts:
    reports:
      dotenv: build.env

build:
  stage: build
  image: docker:latest
  script:
    - echo "Building service..."
  rules:
    - if: '$SERVICES_TO_BUILD != ""'

summary:
  stage: summary
  image: alpine:latest
  script:
    - echo "Build summary"
  when: always
EOF
    echo -e "${YELLOW}  Created minimal .gitlab-ci.yml template${NC}"
fi

# Create README
cat > README.md <<EOF
# GitLab CI/CD Test Repository

This is a test repository for validating the GitLab CI/CD pipeline.

## Structure

- \`docker/\` - Service Dockerfiles
- \`src/\` - Source code
- \`deploy/\` - Deployment scripts
- \`.gitlab-ci.yml\` - Pipeline configuration

## Services

EOF

for i in $(seq 1 ${NUM_SERVICES}); do
    echo "- test-service-${i}" >> README.md
done

cat >> README.md <<EOF

## Testing

1. Configure GitLab CI/CD variables:
   - AWS_REGION
   - AWS_ROLE_ARN

2. Push to main branch or create merge request

3. Monitor pipeline execution

## Manual Trigger

Trigger manually with:
- MANUAL_SERVICES="all" - Build all services
- MANUAL_SERVICES="changed" - Build changed services only
- MANUAL_SERVICES="test-service-1,test-service-2" - Build specific services
EOF

# Create initial commit
echo -e "${GREEN}Creating initial commit...${NC}"
git add .
git commit -m "Initial commit: Test repository setup with ${NUM_SERVICES} services"

echo ""
echo -e "${GREEN}=== Setup Complete ===${NC}"
echo ""
echo -e "${BLUE}Test repository created at: ${TEST_REPO_DIR}${NC}"
echo -e "${BLUE}Services created: ${NUM_SERVICES}${NC}"
echo ""
echo -e "${YELLOW}Next steps:${NC}"
echo "1. cd ${TEST_REPO_DIR}"
echo "2. Create a GitLab repository"
echo "3. Add remote: git remote add origin <gitlab-url>"
echo "4. Configure CI/CD variables in GitLab"
echo "5. Push: git push -u origin main"
echo ""
