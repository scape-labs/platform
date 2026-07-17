# Infrastructure Project

## Project Overview

This is an Infrastructure as Code (IaC) project that manages infrastructure deployments for various applications and services. The project is organized into multiple deployment methodologies:

- **Kubernetes**: Using Kustomize and ArgoCD ApplicationSets to manage deployments
- **Terraform**: For infrastructure provisioning
- **Docker**: For containerization configurations
- **Applications**: Contains application definitions and configurations

The project appears to be for a company called "scape-labs" and manages services like sendai, wirepay, omega, metabase, ai-webhooks, and others.

## Architecture

The infrastructure project is organized into several key directories:

### Kubernetes
Contains Kustomize configurations for various services including:
- ApplicationSets for automated deployments
- Services like alloy, ai-webhooks, metabase, omega, sendai, wirepay, etc.
- Uses ArgoCD ApplicationSets for GitOps deployment strategy
- Targeting Kubernetes cluster at `https://kubernetes.default.svc`

### Terraform
Contains Terraform configurations for infrastructure provisioning:
- bulksms configuration

### Applications
Contains application definitions organized into three subdirectories:
- **appsets**: Contains ApplicationSet definitions for operations, production, and staging
- **base**: Contains base Kustomize configurations for applications and their services (sendai with backend/frontend, wirepay)
- **environments**: Environment-specific configurations with production, staging, and operations directories

The application structure follows a layered approach:
1. Base configurations in `/applications/apps/{appname}[/{service}]` with common resources like services
2. Environment-specific configurations in `/applications/apps/{appname}/{env}[/{service}]` that reference the base configurations
3. ApplicationSet definitions in `/applications/appsets/{env}.yaml` that generate ArgoCD applications based on the environment directories

## Applications Structure Details

The applications directory implements a GitOps approach with the following patterns:

### Pattern 1: Single-Service Applications (e.g., wirepay)
- **Base**: `/applications/apps/wirepay/` contains the foundational Kubernetes resources
- **Environment**: `/applications/apps/production/wirepay/` contains production-specific kustomization
- **Generation**: ApplicationSet discovers from `/applications/apps/production/*`, creating `x-wirepay-production` ArgoCD application

### Pattern 2: Multi-Service Applications (e.g., sendai)
- **Base**: `/applications/apps/sendai/{service}/` contains service-specific base configurations (e.g., backend/, frontend/)
- **Environment**: `/applications/apps/production/sendai/{service}/` contains per-environment configurations
- **Generation**: ApplicationSet discovers from `/applications/apps/production/sendai/*`, creating `x-sendai-backend-production` and `x-sendai-frontend-production` ArgoCD applications

### Current Structure Examples:

- `/applications/apps/wirepay/service.yaml` - Base service definition for single-service app
- `/applications/apps/sendai/backend/service.yaml` - Base backend service definition for multi-service app
- `/applications/apps/sendai/frontend/service.yaml` - Base frontend service definition for multi-service app
- `/applications/apps/production/sendai/kustomization.yaml` - Root kustomization for multi-service app
- `/applications/apps/production/sendai/backend/kustomization.yaml` - Production backend config
- `/applications/apps/production/sendai/frontend/kustomization.yaml` - Production frontend config
- `/applications/appsets/{environment}.yaml` - ApplicationSet definitions using git generators to discover environment overlays

## Technologies Used

- Kubernetes with ArgoCD for GitOps
- Kustomize for Kubernetes configuration management
- Terraform for infrastructure provisioning
- GitHub Actions for CI/CD
- Netbird for VPN connectivity (as seen in workflow files)

## Deployment Strategy

The project uses a GitOps approach with ArgoCD ApplicationSets, where:
1. ApplicationSets generate ArgoCD Applications based on directory structure and kustomization files
2. GitHub Actions workflows handle automated deployments
3. Terraform handles infrastructure provisioning
4. Configurations are organized by environment (production, staging, operations) and service
5. Applications follow a layered configuration approach with base configs and environment overrides

## Key Files and Configurations

- `/applications/applications.yaml`: Root app-of-apps Argo CD Application that points at `/applications/appsets`
- `/applications/appsets/{environment}.yaml`: ApplicationSet definitions with git generators for environment discovery
- `/applications/apps/{appname}[/{service}]/`: Base application/service configurations (templates for services, deployments, etc.)
- `/applications/apps/{appname}/{env}[/{service}]/`: Environment-specific overrides using kustomization
- `/terraform/{service}/`: Terraform configurations for infrastructure

## Building and Running

This infrastructure project is designed to be deployed through CI/CD pipelines rather than manually built. The key operations are:

### Kubernetes deployments
- Uses ArgoCD ApplicationSets to automatically deploy based on files committed to the repository
- Applications are synced with the Git repository and deployed to the Kubernetes cluster
- The ApplicationSets in `/applications/appsets/{env}.yaml` use git generators to automatically discover and deploy environment configurations

### Adding a new single-service application
1. Create base configuration in `/applications/apps/{appname}/`
2. Create per-environment kustomization in `/applications/apps/{appname}/{env}/`
3. Application will be automatically picked up by the appropriate ApplicationSet generator

### Adding a new multi-service application
1. Create base configurations in `/applications/apps/{appname}/{service}/` for each service
2. Create per-environment kustomizations in `/applications/apps/{appname}/{env}/{service}/` for each service
3. Services will be automatically picked up by the ApplicationSet generator in `/applications/appsets/{env}.yaml`

### Terraform operations
- For Terraform configurations, use standard Terraform commands from within the appropriate service directory:
  ```bash
  cd terraform/{service}
  terraform init
  terraform plan
  terraform apply
  ```

### GitHub Actions
- Pushing to the repository triggers the appropriate CI/CD workflows
- Changes to terraform files trigger the terraform workflow for that service
- Deployment workflows handle the application deployment process based on the changed paths

## Development Conventions

- GitOps methodology using ArgoCD
- Infrastructure as Code with both Kubernetes manifests and Terraform
- Environment-specific configurations in the applications/environments directory
- Service-specific directories that follow a consistent structure
- GitHub Actions workflows for CI/CD automation
- Layered configuration approach with base templates and environment overrides
- Consistent naming pattern for generated ArgoCD application names based on path structure