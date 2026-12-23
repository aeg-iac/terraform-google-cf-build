# terraform-google-cf-build

This Terraform module gives the cloud functions (Cloud Run functions / Cloud Functions 2nd gen) of a GCP project a dedicated **build service account** with only the permissions a build needs, so functions can be built and deployed without a default service account doing the build.

```mermaid
flowchart LR
  deployer(Cloud Function<br>Deployment)
  style deployer stroke-dasharray: 5 5

  subgraph m1["[terraform-google-cf-build]"]
    sa(Build Service Account)
    repo1(Artifact Registry<br>region1)
    repo2(Artifact Registry<br>region2)
    logging(Cloud Logging)
    source("Function source objects<br>gcf-v2-sources-*<br>gcf-v2-uploads-*<br>run-sources-*")
  end
  style m1 stroke-dasharray: 5 5,white-space: nowrap

  sa -.->|"artifactregistry.writer"| repo1
  sa -.->|"artifactregistry.writer"| repo2
  sa -.->|"logging.logWriter"| logging
  sa -.->|"storage.objectViewer"| source

  deployer -.->|"build with"| sa
```

## What this module does

For the project `project_id`, the module creates and grants the following, and nothing more:

1. **Creates the build service account** (`cloud_function_build_service_account_name`, default `cloud-function-build`). A function uses it by setting `build_config.service_account`.
2. **Lets it write build logs**: `roles/logging.logWriter` on the project.
3. **Lets it read the function source**: `roles/storage.objectViewer` on the project, with an IAM condition that limits it to objects in the buckets named `gcf-v2-sources-*`, `gcf-v2-uploads-*` and `run-sources-*`. Objects in any other bucket stay unreadable.
4. **Lets it push the build images**: creates an Artifact Registry Docker repository (`artifact_registry_repository_id`, default `gcf-artifacts`) in each of the `regions`, and grants `roles/artifactregistry.writer` on those repositories only, not on the project.

The build service account can therefore write logs, read function source objects in the buckets above, and push images to the repositories in the listed regions.

## What this module does not do

- It does not create the function's **runtime** service account. To also avoid the default one at runtime, set `service_config.service_account_email` (and the `event_trigger` service account, if any) on each function.
- It does not create or manage the **source bucket**. The bucket the function source is uploaded to must have a name starting with `gcf-v2-sources-`, `gcf-v2-uploads-` or `run-sources-`, otherwise the build service account can not read it.
- It does not grant any permission to the identity that **deploys** the function.

## Variables

| Variable                                  | Default Value |
|-------------------------------------------|---------------|
| project_id                                | |
| cloud_function_build_service_account_name | `"cloud-function-build"` |
| regions                                   | |
| artifact_registry_repository_id           | `"gcf-artifacts"` |

## Resources

All resources are created in the project `project_id`.

- `google_service_account.cloud_function_build`: Service account used to build cloud functions
- `google_project_iam_member.cloud_function_build`: Grant `roles/logging.logWriter` to the service account
- `google_project_iam_member.cloud_function_build_storage_object_viewer`: Grant `roles/storage.objectViewer` to the service account, with an IAM condition that limits it to the objects in the buckets `gcf-v2-sources-*`, `gcf-v2-uploads-*` and `run-sources-*`
- `google_artifact_registry_repository.cloud_function`: Docker repository `artifact_registry_repository_id` for each region, to store the build images
- `google_artifact_registry_repository_iam_member.cloud_function_build`: Grant `roles/artifactregistry.writer` on each repository (not on the project) to the service account

The default `artifact_registry_repository_id` is `gcf-artifacts`, the repository Cloud Functions stores images in by default, so functions do not need `build_config.docker_repository`. Creating the repository fails if a region already has a repository with that id (for example one left by an earlier function deployment). Import it first (`terraform import`), or set another `artifact_registry_repository_id` and use `docker_repositories` as the `docker_repository` of the functions.

## Outputs

| Output                                      | Description |
|---------------------------------------------|-------------|
| cloud_function_build_service_account_email  | Email of the build service account |
| cloud_function_build_service_account_id     | `projects/<project>/serviceAccounts/<email>`, for `build_config.service_account` |
| cloud_function_build_service_account_member | `serviceAccount:<email>`, for IAM bindings |
| docker_repositories                         | Map of region to `projects/<project>/locations/<region>/repositories/<repo>`, for `build_config.docker_repository` |

## How to use

```tf
module "cloud_function_build" {
  source = "git::https://github.com/aeg-iac/terraform-google-cf-build.git?ref=v1.0.0"

  project_id = "my-project"
  regions    = ["asia-northeast1", "us-central1"]
}
```

Then point a cloud function to the build service account:

```tf
resource "google_cloudfunctions2_function" "main" {
  name     = "my-function"
  location = "asia-northeast1"

  build_config {
    runtime         = "python311"
    entry_point     = "main"
    service_account = module.cloud_function_build.cloud_function_build_service_account_id

    source {
      storage_source {
        bucket = "gcf-v2-sources-123456789012-asia-northeast1"
        object = google_storage_bucket_object.source.name
      }
    }
  }
}
```

The identity that deploys the function may also need `roles/iam.serviceAccountUser` on the build service account (act-as permission). Grant it outside this module to the deploying user or service account if the deployment is rejected with a permission error on the build service account.

## Release

### v1.0.0

* First public release
# terraform-google-cf-build
