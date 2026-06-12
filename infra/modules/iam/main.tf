# --- app-server (EC2) ---

resource "aws_iam_role" "app_server" {
  name = "${var.project}-${var.environment}-app-server"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_policy" "app_server" {
  name = "${var.project}-${var.environment}-app-server-policy"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject"
        ]
        Resource = "${var.s3_bucket_arn}/*"
      },
      {
        Effect   = "Allow"
        Action   = ["s3:ListBucket"]
        Resource = var.s3_bucket_arn
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "app_server" {
  role       = aws_iam_role.app_server.name
  policy_arn = aws_iam_policy.app_server.arn
}

resource "aws_iam_instance_profile" "app_server" {
  name = "${var.project}-${var.environment}-app-server-profile"
  role = aws_iam_role.app_server.name
}

# --- job-processor (Lambda) ---

resource "aws_iam_role" "job_processor" {
  name = "${var.project}-${var.environment}-job-processor"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "lambda.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_policy" "job_processor" {
  name = "${var.project}-${var.environment}-job-processor-policy"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "sqs:ReceiveMessage",
          "sqs:DeleteMessage",
          "sqs:GetQueueAttributes"
        ]
        Resource = var.sqs_queue_arn
      },
      {
        Effect   = "Allow"
        Action   = ["s3:PutObject"]
        Resource = "${var.s3_bucket_arn}/results/*"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "job_processor" {
  role       = aws_iam_role.job_processor.name
  policy_arn = aws_iam_policy.job_processor.arn
}
