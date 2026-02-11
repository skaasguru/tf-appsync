data "archive_file" "get_post" {
  type        = "zip"
  source_dir  = "${path.module}/../lambda/get_post"
  output_path = "${path.module}/build/get_post.zip"
}

data "archive_file" "create_user" {
  type        = "zip"
  source_dir  = "${path.module}/../lambda/create_user"
  output_path = "${path.module}/build/create_user.zip"
}

data "archive_file" "add_comment" {
  type        = "zip"
  source_dir  = "${path.module}/../lambda/add_comment"
  output_path = "${path.module}/build/add_comment.zip"
}

resource "aws_iam_role" "lambda" {
  name = "${var.project_name}-lambda-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
      }
    ]
  })
}

resource "aws_iam_role_policy" "lambda_dynamodb" {
  name = "${var.project_name}-lambda-dynamodb"
  role = aws_iam_role.lambda.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "dynamodb:GetItem",
          "dynamodb:PutItem",
          "dynamodb:Query",
          "dynamodb:BatchGetItem"
        ]
        Resource = [
          aws_dynamodb_table.main.arn,
          "${aws_dynamodb_table.main.arn}/index/*"
        ]
      },
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "arn:aws:logs:*:*:*"
      }
    ]
  })
}

resource "aws_lambda_function" "get_post" {
  filename         = data.archive_file.get_post.output_path
  function_name    = "${var.project_name}-get-post"
  role             = aws_iam_role.lambda.arn
  handler          = "main.handler"
  source_code_hash = data.archive_file.get_post.output_base64sha256
  runtime          = "python3.11"

  environment {
    variables = {
      TABLE_NAME = aws_dynamodb_table.main.name
    }
  }
}

resource "aws_lambda_function" "create_user" {
  filename         = data.archive_file.create_user.output_path
  function_name    = "${var.project_name}-create-user"
  role             = aws_iam_role.lambda.arn
  handler          = "main.handler"
  source_code_hash = data.archive_file.create_user.output_base64sha256
  runtime          = "python3.11"

  environment {
    variables = {
      TABLE_NAME = aws_dynamodb_table.main.name
    }
  }
}

resource "aws_lambda_function" "add_comment" {
  filename         = data.archive_file.add_comment.output_path
  function_name    = "${var.project_name}-add-comment"
  role             = aws_iam_role.lambda.arn
  handler          = "main.handler"
  source_code_hash = data.archive_file.add_comment.output_base64sha256
  runtime          = "python3.11"

  environment {
    variables = {
      TABLE_NAME = aws_dynamodb_table.main.name
    }
  }
}
