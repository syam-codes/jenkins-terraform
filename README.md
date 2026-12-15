# Jenkins + Terraform: Parameterized Azure Pipeline

This repository demonstrates a Jenkins Declarative Pipeline that manages an Azure resource group. Select `init`, `plan`, `apply`, or `destroy` from the `ACTION` job parameter. The pipeline formats and validates the Terraform configuration, shows a plan, and requires a Jenkins approval before applying or destroying infrastructure.

## Repository layout

```text
.
├── Jenkinsfile
└── terraform/
    ├── main.tf
    ├── outputs.tf
    ├── variables.tf
    └── versions.tf
```

## Prerequisites

- A Jenkins agent with Terraform 1.5 or later installed and available on `PATH`.
- Jenkins Pipeline and Credentials Binding plugins.
- An Azure service principal authorized to manage the target resource group. Scope its permissions as narrowly as possible; creating a resource group requires suitable permissions at the subscription scope.
- An authorized Jenkins user/group named `terraform-approvers` (or update the `submitter` value in the `Jenkinsfile` to match your Jenkins authorization setup).

## Configure Jenkins

1. In **Manage Jenkins → Credentials**, add four **Secret text** credentials in the scope available to this job:
   - `azure-client-id` — service principal application/client ID
   - `azure-client-secret` — service principal client secret
   - `azure-tenant-id` — Azure tenant ID
   - `azure-subscription-id` — Azure subscription ID
2. Do not put credential values in the repository, job parameters, or logs. The pipeline binds them only around Terraform operations that contact Azure; Terraform's AzureRM provider reads the `ARM_*` environment variables.
3. Create a Pipeline job pointing at this repository and select **Pipeline script from SCM**. Ensure the Jenkins agent has the required Terraform version.
4. Configure Jenkins authorization so only trusted users can approve the `Approval` stage.

## Run the job

Start **Build with Parameters**:

- `ACTION=init` initializes Terraform and does not require the Azure parameters.
- `ACTION=plan` requires `AZURE_LOCATION` and `RESOURCE_GROUP_NAME`, then displays the proposed changes without applying them.
- `ACTION=apply` creates a saved plan, waits for approval, then applies that exact plan.
- `ACTION=destroy` creates a saved destroy plan, waits for approval, then applies that exact plan to remove the managed resource group.

Failed commands fail the Jenkins build. Successful, failed, and aborted runs report their final status in the build log. Concurrent builds are disabled to avoid competing state operations, and the temporary saved plan is removed at the end of each run.

## State and cleanup

The sample uses Terraform's default local state, which is suitable only for a simple demonstration on a persistent Jenkins workspace. For shared or production use, configure a secured remote backend with locking and durable state storage before running infrastructure actions. Protect state and plan files because they can contain sensitive data.

No Azure resources are created by `init` or `plan`. If you run `apply` for testing, run `destroy` with the same `AZURE_LOCATION` and `RESOURCE_GROUP_NAME` and approve the destroy operation afterward. Confirm the resource group has been removed in Azure. The `.gitignore` excludes local state, plans, provider downloads, and variable files.
