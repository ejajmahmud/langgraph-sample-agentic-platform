# Integration Testing Checklist

This document provides a step-by-step checklist for performing integration testing of the GitLab CI/CD pipeline in a personal GitLab account.

## Prerequisites

Before starting integration testing, ensure you have:

- [ ] GitLab account (GitLab.com or self-hosted)
- [ ] AWS account with administrative access
- [ ] AWS CLI installed and configured locally
- [ ] Git installed locally
- [ ] Docker installed locally (optional, for local testing)
- [ ] Access to create GitLab repositories
- [ ] Access to create AWS IAM resources

## Testing Workflow Overview

```
1. Set up AWS OIDC → 2. Create Test Repo → 3. Configure Variables → 4. Run Tests → 5. Verify Results
```

---

## Task 10.1: Set up Test Repository

### Step 1: Run the Repository Setup Script

```bash
# Navigate to the project root
cd /path/to/agentic-platform

# Run the setup script
./script/setup_test_repository.sh ./test-gitlab-repo 3

# Navigate to the test repository
cd ./test-gitlab-repo
```

**Verification:**
- [ ] Directory `test-gitlab-repo` created
- [ ] Git repository initialized
- [ ] Docker directories created (docker/test-service-1, test-service-2, test-service-3)
- [ ] Dockerfiles exist in each service directory
- [ ] deploy/build-container.sh exists and is executable
- [ ] .gitlab-ci.yml exists
- [ ] Initial commit created

### Step 2: Create GitLab Repository

1. Go to GitLab.com (or your GitLab instance)
2. Click "New project" → "Create blank project"
3. Configure:
   - Project name: `agentic-platform-test`
   - Visibility: Private
   - Initialize with README: No
4. Click "Create project"
5. Note your project path (e.g., `username/agentic-platform-test`)

**Verification:**
- [ ] GitLab repository created
- [ ] Project path noted (format: `username/project` or `group/project`)
- [ ] Repository URL copied

### Step 3: Add GitLab Remote and Push

```bash
# Add GitLab remote (replace with your repository URL)
git remote add origin git@gitlab.com:YOUR_USERNAME/agentic-platform-test.git

# Push to GitLab
git push -u origin main
```

**Verification:**
- [ ] Code pushed to GitLab successfully
- [ ] Files visible in GitLab repository
- [ ] Pipeline triggered automatically (may fail due to missing variables)

---

## Task 10.2: Set up AWS OIDC Integration

### Step 1: Run the AWS OIDC Setup Script

```bash
# Navigate back to project root
cd /path/to/agentic-platform

# Run the OIDC setup script (replace with your GitLab project path)
./script/setup_aws_oidc.sh YOUR_USERNAME/agentic-platform-test

# Optional: Specify custom role name and region
# AWS_REGION=us-west-2 ./script/setup_aws_oidc.sh YOUR_USERNAME/agentic-platform-test CustomRoleName
```

**Verification:**
- [ ] Script completed successfully
- [ ] OIDC provider created in AWS
- [ ] IAM role created
- [ ] ECR permissions policy attached
- [ ] Role ARN displayed in output

### Step 2: Save the Role ARN

Copy the `AWS_ROLE_ARN` value from the script output. It should look like:
```
arn:aws:iam::123456789012:role/GitLabCIRole
```

**Verification:**
- [ ] Role ARN copied and saved
- [ ] AWS region noted (default: us-east-1)

### Step 3: Verify AWS Configuration

```bash
# Verify OIDC provider exists
aws iam list-open-id-connect-providers

# Verify role exists
aws iam get-role --role-name GitLabCIRole

# Verify policy is attached
aws iam list-attached-role-policies --role-name GitLabCIRole
```

**Verification:**
- [ ] OIDC provider listed
- [ ] Role exists with correct trust policy
- [ ] ECR policy attached to role

---

## Task 10.3: Configure GitLab CI/CD Variables

### Step 1: Navigate to GitLab Variables Settings

1. Go to your GitLab project
2. Navigate to: Settings → CI/CD
3. Expand the "Variables" section
4. Click "Add variable"

### Step 2: Add AWS_ROLE_ARN Variable

Configure:
- Key: `AWS_ROLE_ARN`
- Value: `arn:aws:iam::123456789012:role/GitLabCIRole` (your actual ARN)
- Type: Variable
- Environment scope: All (default)
- Protect variable: ✓ (checked)
- Mask variable: ☐ (unchecked)

Click "Add variable"

### Step 3: Add AWS_REGION Variable

Configure:
- Key: `AWS_REGION`
- Value: `us-east-1` (or your preferred region)
- Type: Variable
- Environment scope: All (default)
- Protect variable: ☐ (unchecked)
- Mask variable: ☐ (unchecked)

Click "Add variable"

**Verification:**
- [ ] AWS_ROLE_ARN variable added
- [ ] AWS_REGION variable added
- [ ] Variables visible in Settings → CI/CD → Variables

---

## Task 10.4: Test Push to Main Branch with Changes

### Step 1: Make Changes to a Service

```bash
cd test-gitlab-repo

# Make a change to test-service-1
echo "# Updated at $(date)" >> docker/test-service-1/Dockerfile

# Commit and push
git add docker/test-service-1/Dockerfile
git commit -m "Update test-service-1 Dockerfile"
git push origin main
```

### Step 2: Monitor Pipeline Execution

1. Go to GitLab project → CI/CD → Pipelines
2. Click on the latest pipeline
3. Watch the pipeline progress through stages

**Verification:**
- [ ] Pipeline triggered automatically
- [ ] detect-changes job runs successfully
- [ ] Only test-service-1 detected for building
- [ ] build job runs successfully
- [ ] Container pushed to ECR
- [ ] summary job displays correct information
- [ ] Pipeline completes with success status

### Step 3: Verify ECR Image

```bash
# List ECR repositories
aws ecr describe-repositories --region us-east-1

# List images in test-service-1 repository
aws ecr list-images --repository-name agentic-platform-test-service-1 --region us-east-1
```

**Verification:**
- [ ] ECR repository `agentic-platform-test-service-1` exists
- [ ] Image with commit SHA tag exists
- [ ] Image with `latest` tag exists

---

## Task 10.5: Test Push with Core Changes

### Step 1: Make Changes to Core Files

```bash
# Make a change to a core file
echo "# Core update at $(date)" >> src/agentic_platform/core/__init__.py

# Commit and push
git add src/agentic_platform/core/__init__.py
git commit -m "Update core module"
git push origin main
```

### Step 2: Monitor Pipeline Execution

1. Go to GitLab project → CI/CD → Pipelines
2. Click on the latest pipeline
3. Watch the pipeline progress

**Verification:**
- [ ] Pipeline triggered automatically
- [ ] detect-changes job detects core changes
- [ ] All services (test-service-1, test-service-2, test-service-3) marked for building
- [ ] build job creates parallel jobs for all services
- [ ] All build jobs run in parallel
- [ ] All containers pushed to ECR
- [ ] summary job lists all built services
- [ ] Pipeline completes with success status

### Step 3: Verify All ECR Images

```bash
# Verify all repositories exist
aws ecr describe-repositories --region us-east-1 | grep agentic-platform-test-service

# Check each service
for i in 1 2 3; do
  echo "Checking test-service-$i..."
  aws ecr list-images --repository-name agentic-platform-test-service-$i --region us-east-1
done
```

**Verification:**
- [ ] All three ECR repositories exist
- [ ] All repositories have latest images
- [ ] Image tags match commit SHA

---

## Task 10.6: Test Merge Request Trigger

### Step 1: Create Feature Branch

```bash
# Create and checkout feature branch
git checkout -b feature/test-mr

# Make a change to test-service-2
echo "# Feature update at $(date)" >> docker/test-service-2/Dockerfile

# Commit and push
git add docker/test-service-2/Dockerfile
git commit -m "Feature: Update test-service-2"
git push -u origin feature/test-mr
```

### Step 2: Create Merge Request

1. Go to GitLab project
2. Click "Create merge request" (or navigate to Merge requests → New merge request)
3. Configure:
   - Source branch: `feature/test-mr`
   - Target branch: `main`
   - Title: "Test MR: Update test-service-2"
4. Click "Create merge request"

### Step 3: Monitor Pipeline on MR

1. In the merge request, go to the "Pipelines" tab
2. Click on the pipeline
3. Watch the pipeline progress

**Verification:**
- [ ] Pipeline triggered on merge request creation
- [ ] detect-changes job runs successfully
- [ ] Only test-service-2 detected for building
- [ ] build job runs successfully
- [ ] Container pushed to ECR
- [ ] summary job displays correct information
- [ ] Pipeline completes with success status
- [ ] Merge request shows pipeline status

---

## Task 10.7: Test Manual Trigger with "all"

### Step 1: Trigger Pipeline Manually

1. Go to GitLab project → CI/CD → Pipelines
2. Click "Run pipeline"
3. Configure:
   - Branch: `main`
   - Add variable:
     - Key: `MANUAL_SERVICES`
     - Value: `all`
4. Click "Run pipeline"

### Step 2: Monitor Pipeline Execution

1. Click on the newly created pipeline
2. Watch the pipeline progress

**Verification:**
- [ ] Pipeline triggered manually
- [ ] detect-changes job detects manual trigger with "all"
- [ ] All services marked for building
- [ ] build job creates parallel jobs for all services
- [ ] All build jobs run successfully
- [ ] summary job lists all built services
- [ ] Pipeline completes with success status

---

## Task 10.8: Test Manual Trigger with Specific Services

### Step 1: Trigger Pipeline with Specific Services

1. Go to GitLab project → CI/CD → Pipelines
2. Click "Run pipeline"
3. Configure:
   - Branch: `main`
   - Add variable:
     - Key: `MANUAL_SERVICES`
     - Value: `test-service-1,test-service-3`
4. Click "Run pipeline"

### Step 2: Monitor Pipeline Execution

1. Click on the newly created pipeline
2. Watch the pipeline progress

**Verification:**
- [ ] Pipeline triggered manually
- [ ] detect-changes job parses comma-separated list
- [ ] Only test-service-1 and test-service-3 marked for building
- [ ] build job creates parallel jobs for specified services only
- [ ] Only specified services built
- [ ] summary job lists only built services
- [ ] Pipeline completes with success status

---

## Task 10.9: Test Push with No Changes

### Step 1: Make Non-Service Change

```bash
# Make a change that doesn't affect any service
echo "# Documentation update" >> README.md

# Commit and push
git add README.md
git commit -m "Update README"
git push origin main
```

### Step 2: Monitor Pipeline Execution

1. Go to GitLab project → CI/CD → Pipelines
2. Click on the latest pipeline
3. Watch the pipeline progress

**Verification:**
- [ ] Pipeline triggered automatically
- [ ] detect-changes job runs successfully
- [ ] No services detected for building
- [ ] build job skipped (not created)
- [ ] summary job runs
- [ ] summary indicates "No services were built"
- [ ] Pipeline completes with success status

---

## Task 10.10: Test Cold Start Scenario

### Step 1: Delete ECR Repositories

```bash
# Delete all test ECR repositories
for i in 1 2 3; do
  echo "Deleting agentic-platform-test-service-$i..."
  aws ecr delete-repository \
    --repository-name agentic-platform-test-service-$i \
    --region us-east-1 \
    --force
done

# Verify deletion
aws ecr describe-repositories --region us-east-1 | grep agentic-platform-test-service || echo "All repositories deleted"
```

### Step 2: Trigger Pipeline

```bash
# Make a small change to trigger pipeline
echo "# Cold start test at $(date)" >> README.md
git add README.md
git commit -m "Test cold start scenario"
git push origin main
```

### Step 3: Monitor Pipeline Execution

1. Go to GitLab project → CI/CD → Pipelines
2. Click on the latest pipeline
3. Watch the pipeline progress

**Verification:**
- [ ] Pipeline triggered automatically
- [ ] detect-changes job runs successfully
- [ ] All services detected as missing ECR repositories
- [ ] All services marked for building (reason: missing ECR repository)
- [ ] build job creates parallel jobs for all services
- [ ] Build script creates ECR repositories automatically
- [ ] All containers pushed to newly created ECR repositories
- [ ] summary job lists all built services
- [ ] Pipeline completes with success status

### Step 4: Verify ECR Repositories Created

```bash
# Verify all repositories were created
aws ecr describe-repositories --region us-east-1 | grep agentic-platform-test-service

# Check images in each repository
for i in 1 2 3; do
  echo "Checking test-service-$i..."
  aws ecr list-images --repository-name agentic-platform-test-service-$i --region us-east-1
done
```

**Verification:**
- [ ] All three ECR repositories exist
- [ ] All repositories have images
- [ ] Images have correct tags

---

## Final Verification Checklist

After completing all test scenarios, verify:

### Pipeline Functionality
- [ ] Service auto-discovery works correctly
- [ ] Change detection identifies modified services
- [ ] Core changes trigger all services
- [ ] Service-specific changes trigger only affected services
- [ ] ECR repository validation detects missing repositories
- [ ] Parallel builds execute independently
- [ ] Build failures don't block other builds
- [ ] Summary reports accurate information

### AWS Integration
- [ ] OIDC authentication works
- [ ] ECR repositories created automatically
- [ ] Images pushed successfully
- [ ] Image tags include commit SHA and latest
- [ ] IAM permissions sufficient for all operations

### GitLab Integration
- [ ] Automatic triggers work (push to main, develop, tags)
- [ ] Merge request triggers work
- [ ] Manual triggers work with all parameter variations
- [ ] Variables passed correctly between jobs
- [ ] Artifacts preserved and accessible
- [ ] Pipeline status reported correctly

### Edge Cases
- [ ] Empty build list handled correctly
- [ ] New branch (no previous commit) handled
- [ ] Invalid service names in manual trigger handled
- [ ] Missing docker directory handled
- [ ] Git history issues handled gracefully

---

## Troubleshooting Common Issues

### Issue: Pipeline fails with "AWS_ROLE_ARN not set"

**Solution:**
1. Verify variable is set in Settings → CI/CD → Variables
2. Check variable name matches exactly (case-sensitive)
3. Ensure variable is not scoped to specific environment

### Issue: AWS authentication fails

**Solution:**
1. Verify AWS_ROLE_ARN value is correct
2. Check IAM role trust policy includes your GitLab project path
3. Verify OIDC provider exists in AWS
4. Check trust policy condition matches your branch/tag pattern

### Issue: ECR push fails with "Access Denied"

**Solution:**
1. Verify ECR permissions policy is attached to IAM role
2. Check policy allows operations on `agentic-platform-*` repositories
3. Verify AWS_REGION matches where ECR repositories exist

### Issue: Build script not found

**Solution:**
1. Verify deploy/build-container.sh exists in repository
2. Check file is executable (chmod +x)
3. Ensure file is committed and pushed to GitLab

### Issue: Service not detected

**Solution:**
1. Verify docker/{service}/Dockerfile exists
2. Check directory structure matches expected pattern
3. Review detect-changes job logs for discovery output

### Issue: Parallel builds not working

**Solution:**
1. Check SERVICES_TO_BUILD artifact contains valid JSON array
2. Verify jq is installed in build job
3. Review build job logs for parsing errors

---

## Cleanup

After completing integration testing:

### Remove Test Repository from GitLab

1. Go to GitLab project → Settings → General
2. Expand "Advanced"
3. Click "Delete project"
4. Confirm deletion

### Remove AWS Resources

```bash
# Delete ECR repositories
for i in 1 2 3; do
  aws ecr delete-repository \
    --repository-name agentic-platform-test-service-$i \
    --region us-east-1 \
    --force 2>/dev/null || true
done

# Detach policy from role
POLICY_ARN=$(aws iam list-attached-role-policies --role-name GitLabCIRole --query 'AttachedPolicies[0].PolicyArn' --output text)
aws iam detach-role-policy --role-name GitLabCIRole --policy-arn $POLICY_ARN

# Delete role
aws iam delete-role --role-name GitLabCIRole

# Delete policy
aws iam delete-policy --policy-arn $POLICY_ARN

# Optionally delete OIDC provider (can be reused for other projects)
# PROVIDER_ARN=$(aws iam list-open-id-connect-providers --query 'OpenIDConnectProviderList[?contains(Arn, `gitlab.com`)].Arn' --output text)
# aws iam delete-open-id-connect-provider --open-id-connect-provider-arn $PROVIDER_ARN
```

### Remove Local Test Repository

```bash
cd /path/to/agentic-platform
rm -rf test-gitlab-repo
```

**Verification:**
- [ ] GitLab repository deleted
- [ ] ECR repositories deleted
- [ ] IAM role deleted
- [ ] IAM policy deleted
- [ ] Local test repository removed

---

## Test Results Summary

Document your test results:

| Test Scenario | Status | Notes |
|---------------|--------|-------|
| 10.1 Set up test repository | ☐ Pass ☐ Fail | |
| 10.2 Set up AWS OIDC | ☐ Pass ☐ Fail | |
| 10.3 Configure variables | ☐ Pass ☐ Fail | |
| 10.4 Push with service changes | ☐ Pass ☐ Fail | |
| 10.5 Push with core changes | ☐ Pass ☐ Fail | |
| 10.6 Merge request trigger | ☐ Pass ☐ Fail | |
| 10.7 Manual trigger "all" | ☐ Pass ☐ Fail | |
| 10.8 Manual trigger specific | ☐ Pass ☐ Fail | |
| 10.9 Push with no changes | ☐ Pass ☐ Fail | |
| 10.10 Cold start scenario | ☐ Pass ☐ Fail | |

---

## Next Steps

After successful integration testing:

1. Document any issues or improvements needed
2. Update pipeline configuration if necessary
3. Create customer deployment guide
4. Prepare for production deployment
5. Schedule knowledge transfer session

---

## Additional Resources

- [GitLab CI/CD Documentation](https://docs.gitlab.com/ee/ci/)
- [AWS OIDC with GitLab](https://docs.gitlab.com/ee/ci/cloud_services/aws/)
- [Testing Guide](./TESTING_GUIDE.md)
- [Helper Scripts README](../script/TESTING_HELPERS_README.md)
