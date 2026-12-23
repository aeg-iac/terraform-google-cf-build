
resource "google_artifact_registry_repository" "cloud_function" {
  for_each = toset(var.regions)

  project       = var.project_id
  location      = each.value
  repository_id = var.artifact_registry_repository_id
  format        = "DOCKER"
  description   = "Cloud function build images"
}

resource "google_artifact_registry_repository_iam_member" "cloud_function_build" {
  for_each = google_artifact_registry_repository.cloud_function

  project    = each.value.project
  location   = each.value.location
  repository = each.value.name
  role       = "roles/artifactregistry.writer"
  member     = google_service_account.cloud_function_build.member
}
