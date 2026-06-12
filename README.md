# oyd-exercise-8-1 — Least-Privilege IAM Module

> Exercise 8.1 · Optimizaciones y Desempeño — Cloud Deployment Automation · June 11, 2026

Replaces wildcard IAM policies on a media-processing service with a least-privilege Terraform module. Two components — an EC2 app server and a Lambda job processor — each receive scoped roles with only the permissions they actually need.

---

## Architecture

```
┌─────────────────────────────────────────────────────┐
│                   AWS (us-east-1)                   │
│                                                     │
│  ┌──────────────┐        ┌───────────────────────┐  │
│  │  EC2 Instance│        │    Lambda Function    │  │
│  │  app-server  │        │    job-processor      │  │
│  └──────┬───────┘        └──────────┬────────────┘  │
│         │ app-server-role            │ job-processor-role
│         │ (ec2.amazonaws.com)        │ (lambda.amazonaws.com)
│         ▼                           ▼               │
│  s3:GetObject                sqs:ReceiveMessage     │
│  s3:PutObject                sqs:DeleteMessage      │
│  s3:DeleteObject             sqs:GetQueueAttributes │
│  s3:ListBucket               s3:PutObject           │
│         │                    (results/* only)       │
│         ▼                           ▼               │
│  ┌──────────────────────────────────────────────┐   │
│  │           S3 Bucket: andre-media-dev-media   │   │
│  └──────────────────────────────────────────────┘   │
│                             ▲                       │
│  ┌──────────────────────────┴───────────────────┐   │
│  │        SQS Queue: andre-media-dev-jobs       │   │
│  └──────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────┘
```

---

## Repository structure

```
oyd-exercise-8-1/
├── main.tf                     # Root config: S3, SQS, module wiring, outputs
├── variables.tf                # project, environment
├── versions.tf                 # Terraform >= 1.6
├── dev.tfvars                  # project = "andre-media"
├── infra/
│   └── modules/
│       └── iam/
│           ├── main.tf         # IAM roles, policies, attachments, instance profile
│           ├── variables.tf    # project, environment, s3_bucket_arn, sqs_queue_arn
│           └── outputs.tf      # app_server_role_arn, instance_profile_name, job_processor_role_arn
└── evidence/
    └── apply.txt               # terraform apply output (9 resources added)
```

---

## IAM module

### `app-server` (EC2)

| Resource | Name |
|---|---|
| `aws_iam_role` | `andre-media-dev-app-server` |
| `aws_iam_policy` | `andre-media-dev-app-server-policy` |
| `aws_iam_role_policy_attachment` | — |
| `aws_iam_instance_profile` | `andre-media-dev-app-server-profile` |

Permissions:

```
s3:GetObject, s3:PutObject, s3:DeleteObject  →  arn:aws:s3:::andre-media-dev-media/*
s3:ListBucket                                →  arn:aws:s3:::andre-media-dev-media
```

### `job-processor` (Lambda)

| Resource | Name |
|---|---|
| `aws_iam_role` | `andre-media-dev-job-processor` |
| `aws_iam_policy` | `andre-media-dev-job-processor-policy` |
| `aws_iam_role_policy_attachment` | — |

Permissions:

```
sqs:ReceiveMessage, sqs:DeleteMessage, sqs:GetQueueAttributes  →  <queue ARN>
s3:PutObject                                                   →  arn:aws:s3:::andre-media-dev-media/results/*
```

---

## Usage

### Prerequisites

- Terraform >= 1.6
- AWS credentials configured (`aws configure` or environment variables)

### Deploy

```bash
terraform fmt -recursive
terraform init
terraform validate
terraform apply -var-file=dev.tfvars -auto-approve
```

### Destroy

```bash
terraform destroy -var-file=dev.tfvars -auto-approve
```

---

## Outputs

| Output | Value |
|---|---|
| `app_server_role_arn` | ARN of the EC2 IAM role |
| `app_server_instance_profile_name` | Name of the EC2 instance profile |
| `job_processor_role_arn` | ARN of the Lambda IAM role |

---

## Acceptance criteria

- [x] `terraform validate` passes with no errors
- [x] `terraform apply` adds 9 resources (2 roles, 2 policies, 2 attachments, 1 instance profile, 1 S3 bucket, 1 SQS queue)
- [x] `app_server` trust principal is `ec2.amazonaws.com`
- [x] `job_processor` trust principal is `lambda.amazonaws.com`
- [x] No `Action = "*"` or `Resource = "*"` in either policy
- [x] `job_processor` S3 write scoped to `/results/*` only
- [x] `aws_iam_instance_profile` exists for `app_server` only
- [x] All three outputs are defined and non-empty after apply
- [x] `evidence/apply.txt` committed with successful resource creation

---

## Evidence

Apply complete! Resources: 9 added, 0 changed, 0 destroyed.

Outputs:

app_server_instance_profile_name = "andre-media-dev-app-server-profile"
app_server_role_arn = "arn:aws:iam::672755422477:role/andre-media-dev-app-server"
job_processor_role_arn = "arn:aws:iam::672755422477:role/andre-media-dev-job-processor"
