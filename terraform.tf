
terraform {
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 7.0"
    }
  }
}

variable "project_id" {
  type = string
}

variable "cloud_function_build_service_account_name" {
  description = "Service account name (account id) used by Cloud Build to build cloud functions"
  type        = string
  default     = "cloud-function-build"
}

variable "regions" {
  description = "Google Cloud regions to create an Artifact Registry repository in"
  type        = list(string)
}

variable "artifact_registry_repository_id" {
  description = "Artifact Registry repository id created in each region to store cloud function build images"
  type        = string
  default     = "gcf-artifacts"
}

output "cloud_function_build_service_account_email" {
  value = google_service_account.cloud_function_build.email
}

output "cloud_function_build_service_account_id" {
  description = "Fully qualified service account id (projects/<project>/serviceAccounts/<email>), the format `build_config.service_account` of google_cloudfunctions2_function expects"
  value       = google_service_account.cloud_function_build.id
}

output "cloud_function_build_service_account_member" {
  description = "Fully qualified service account member (e.g., `serviceAccount:<email>`), used in IAM bindings"
  value       = google_service_account.cloud_function_build.member
}

output "docker_repositories" {
  description = "Map of region to Artifact Registry repository id (projects/<project>/locations/<region>/repositories/<repo>), the format `build_config.docker_repository` of google_cloudfunctions2_function expects"
  value       = { for region, repository in google_artifact_registry_repository.cloud_function : region => repository.id }
}
