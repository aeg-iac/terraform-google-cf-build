
resource "google_service_account" "cloud_function_build" {
  account_id   = var.cloud_function_build_service_account_name
  display_name = "Cloud function build service account"
}

resource "google_project_iam_member" "cloud_function_build" {
  project = var.project_id
  role    = "roles/logging.logWriter"
  member  = google_service_account.cloud_function_build.member
}

# Cloud Functions creates and reads its own source buckets, limit the project level grant to them.
resource "google_project_iam_member" "cloud_function_build_storage_object_viewer" {
  project = var.project_id
  role    = "roles/storage.objectViewer"
  member  = google_service_account.cloud_function_build.member

  condition {
    title       = "cloud-function-source-buckets"
    description = "Only objects in the buckets Cloud Functions creates for function sources"
    expression  = "resource.type == \"storage.googleapis.com/Object\" && (resource.name.startsWith(\"projects/_/buckets/gcf-v2-sources-\") || resource.name.startsWith(\"projects/_/buckets/gcf-v2-uploads-\") || resource.name.startsWith(\"projects/_/buckets/run-sources-\"))"
  }
}
