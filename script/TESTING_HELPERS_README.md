# Testing Helper Scripts

This directory contains helper scripts for setting up and testing the GitLab CI/CD pipeline.

## Scripts

### 1. setup_test_repository.sh

Creates a test repository with sample services for validating the GitLab CI/CD pipeline.

**Usage:**
```bash
./script/setup_test_repository.sh [directory] [num_services]
```

**Parameters:**
- `directory` (optional): Path where test repository will be created (default: `./test-gitlab-repo`)
- `num_services` (optional): Number of sample services to create (default: `3`)

**Example:**
```bash
# Create test repo with 3 services in default location
./script/setup_test_repository.sh

# Create test repo with 5 services in custom location
./script/setup_test_repository.sh ./my-test-repo 5
```

**What it creates:**
- Git repository with initial commit
- `docker/` directory with sample services and Dockerfiles
- `src/` directory structure matching the real repository
- `deploy/build-container.sh` mock build script
- `.gitlab-ci.yml` pipeline configuration
- `README.md` with instructions

**After running:**
1. Navigate to the created directory
2. Create a GitLab repository
3. Add remote: `git remote add origin <gitlab-url>`
4. Configure CI/CD variables in GitLab
5. Push: `git push -u origin main`

---

### 2. setup_aws_oidc.sh

Configures AWS to trust GitLab as an OIDC identity provider and creates an IAM role for CI/CD.

**Usage:**
```bash
./script/setup_aws_oidc.sh <gitlab-project-path> [role-name]
```

**Parameters:**
- `gitlab-project-path` (required): GitLab project path (e.g., `mygroup/myproject`)
- `role-name` (optional): IAM role name (default: `GitLabCIRole`)

**Environment Variables:**
- `GITLAB_URL`: GitLab instance URL (default: `https://gitlab.com`)
- `AWS_REGION`: AWS region (default: `us-east-1`)

**Example:**
```bash
# For gitlab.com project
./script/setup_aws_oidc.sh myusername/my-test-project

# For self-hosted GitLab with custom role name
GITLAB_URL=https://gitlab.mycompany.com ./script/setup_aws_oidc.sh mygroup/myproject CustomRoleName

# With custom AWS region
AWS_REGION=us-west-2 ./script/setup_aws_oidc.sh mygroup/myproject
```

**Prerequisites:**
- AWS CLI installed and configured
- AWS credentials with permissions to:
  - Create OIDC identity providers
  - Create IAM roles and policies
  - Attach policies to roles

**What it does:**
1. Creates OIDC identity provider in AWS IAM
2. Creates IAM role with trust policy for GitLab
3. Creates and attaches ECR permissions policy
4. Outputs role ARN for GitLab CI/CD variables

**After running:**
1. Copy the output `AWS_ROLE_ARN` value
2. In GitLab, go to: Settings > CI/CD > Variables
3. Add variable `AWS_ROLE_ARN` with the copied value
4. Add variable `AWS_REGION` with your AWS region

---

## Complete Testing Workflow

### Step 1: Set up AWS OIDC

```bash
# Configure AWS OIDC for your GitLab project
./script/setup_aws_oidc.sh myusername/my-test-project
```

Save the output `AWS_ROLE_ARN` value.

### Step 2: Create Test Repository

```bash
# Create test repository
./script/setup_test_repository.sh ./test-gitlab-repo 3

# Navigate to test repository
cd test-gitlab-repo
```

### Step 3: Create GitLab Repository

1. Go to GitLab and create a new project
2. Copy the repository URL

### Step 4: Configure GitLab CI/CD Variables

1. In GitLab, go to: Settings > CI/CD > Variables
2. Add the following variables:
   - `AWS_ROLE_ARN`: (from Step 1 output)
   - `AWS_REGION`: `us-east-1` (or your preferred region)

### Step 5: Push to GitLab

```bash
# Add GitLab remote
git remote add origin <your-gitlab-repo-url>

# Push to GitLab
git push -u origin main
```

### Step 6: Verify Pipeline

1. Go to GitLab project > CI/CD > Pipelines
2. Verify the pipeline runs successfully
3. Check that services are detected and built

### Step 7: Test Different Scenarios

**Test change detection:**
```bash
# Make a change to a service
echo "# Updated" >> docker/test-service-1/Dockerfile
git add .
git commit -m "Update test-service-1"
git push
```

**Test manual trigger with all services:**
1. In GitLab, go to: CI/CD > Pipelines
2. Click "Run pipeline"
3. Add variable: `MANUAL_SERVICES` = `all`
4. Click "Run pipeline"

**Test manual trigger with specific services:**
1. In GitLab, go to: CI/CD > Pipelines
2. Click "Run pipeline"
3. Add variable: `MANUAL_SERVICES` = `test-service-1,test-service-2`
4. Click "Run pipeline"

**Test merge request:**
```bash
# Create feature branch
git checkout -b feature/test-change
echo "# Feature" >> docker/test-service-2/Dockerfile
git add .
git commit -m "Feature change"
git push -u origin feature/test-change
```

Then create a merge request in GitLab UI.

---

## Troubleshooting

### AWS OIDC Setup Issues

**Error: "AWS CLI not found"**
- Install AWS CLI: https://aws.amazon.com/cli/

**Error: "AWS credentials not configured"**
- Run `aws configure` and provide your credentials

**Error: "Access Denied"**
- Ensure your AWS user has permissions to create IAM resources

### Test Repository Issues

**Error: "Permission denied"**
- Make scripts executable: `chmod +x script/*.sh`

**Pipeline doesn't trigger:**
- Check GitLab CI/CD variables are set correctly
- Verify `.gitlab-ci.yml` exists in repository root
- Check pipeline is not disabled in GitLab settings

**AWS authentication fails in pipeline:**
- Verify `AWS_ROLE_ARN` variable is correct
- Check trust policy allows your GitLab project
- Ensure OIDC provider is created in correct AWS account

---

## Cleanup

### Remove Test Repository
```bash
rm -rf ./test-gitlab-repo
```

### Remove AWS Resources
```bash
# Delete IAM role
aws iam detach-role-policy --role-name GitLabCIRole --policy-arn <policy-arn>
aws iam delete-role --role-name GitLabCIRole

# Delete IAM policy
aws iam delete-policy --policy-arn <policy-arn>

# Delete OIDC provider (optional - can be reused)
aws iam delete-open-id-connect-provider --open-id-connect-provider-arn <provider-arn>
```

---

## Additional Resources

- [GitLab CI/CD Documentation](https://docs.gitlab.com/ee/ci/)
- [AWS OIDC with GitLab](https://docs.gitlab.com/ee/ci/cloud_services/aws/)
- [GitLab CI/CD Variables](https://docs.gitlab.com/ee/ci/variables/)
- [AWS IAM OIDC Identity Providers](https://docs.aws.amazon.com/IAM/latest/UserGuide/id_roles_providers_create_oidc.html)
