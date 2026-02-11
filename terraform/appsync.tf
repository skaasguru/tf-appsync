resource "aws_appsync_graphql_api" "main" {
  authentication_type = "API_KEY"
  name                = var.project_name
  schema              = file("${path.module}/../graphql/schema.graphql")
}

resource "aws_appsync_api_key" "main" {
  api_id  = aws_appsync_graphql_api.main.id
  expires = timeadd(timestamp(), "8760h")
}

# IAM role for AppSync to access DynamoDB
data "aws_iam_policy_document" "appsync_dynamodb_assume" {
  statement {
    effect = "Allow"
    principals {
      type        = "Service"
      identifiers = ["appsync.amazonaws.com"]
    }
    actions = ["sts:AssumeRole"]
  }
}

resource "aws_iam_role" "appsync_dynamodb" {
  name               = "${var.project_name}-appsync-dynamodb"
  assume_role_policy = data.aws_iam_policy_document.appsync_dynamodb_assume.json
}

data "aws_iam_policy_document" "appsync_dynamodb" {
  statement {
    effect = "Allow"
    actions = [
      "dynamodb:GetItem",
      "dynamodb:PutItem",
      "dynamodb:Query",
      "dynamodb:Scan",
      "dynamodb:UpdateItem",
      "dynamodb:DeleteItem",
      "dynamodb:BatchGetItem",
      "dynamodb:BatchWriteItem"
    ]
    resources = [
      aws_dynamodb_table.main.arn,
      "${aws_dynamodb_table.main.arn}/index/*"
    ]
  }
}

resource "aws_iam_role_policy" "appsync_dynamodb" {
  name   = "${var.project_name}-appsync-dynamodb"
  role   = aws_iam_role.appsync_dynamodb.id
  policy = data.aws_iam_policy_document.appsync_dynamodb.json
}

# IAM role for AppSync to invoke Lambda
resource "aws_iam_role" "appsync_lambda" {
  name               = "${var.project_name}-appsync-lambda"
  assume_role_policy = data.aws_iam_policy_document.appsync_dynamodb_assume.json
}

data "aws_iam_policy_document" "appsync_lambda_invoke" {
  statement {
    effect = "Allow"
    actions = [
      "lambda:InvokeFunction"
    ]
    resources = [
      aws_lambda_function.get_post.arn,
      aws_lambda_function.create_user.arn,
      aws_lambda_function.add_comment.arn
    ]
  }
}

resource "aws_iam_role_policy" "appsync_lambda_invoke" {
  name   = "${var.project_name}-appsync-lambda-invoke"
  role   = aws_iam_role.appsync_lambda.id
  policy = data.aws_iam_policy_document.appsync_lambda_invoke.json
}

# Data source names must match [_A-Za-z][_0-9A-Za-z]* (no hyphens)
locals {
  ds_name_prefix = replace(var.project_name, "-", "_")
}

# Data sources
resource "aws_appsync_datasource" "dynamodb" {
  api_id           = aws_appsync_graphql_api.main.id
  name             = "${local.ds_name_prefix}_dynamodb"
  type             = "AMAZON_DYNAMODB"
  service_role_arn = aws_iam_role.appsync_dynamodb.arn
  dynamodb_config {
    table_name = aws_dynamodb_table.main.name
  }
}

resource "aws_appsync_datasource" "lambda_get_post" {
  api_id           = aws_appsync_graphql_api.main.id
  name             = "${local.ds_name_prefix}_lambda_get_post"
  type             = "AWS_LAMBDA"
  service_role_arn = aws_iam_role.appsync_lambda.arn
  lambda_config {
    function_arn = aws_lambda_function.get_post.arn
  }
}

resource "aws_appsync_datasource" "lambda_create_user" {
  api_id           = aws_appsync_graphql_api.main.id
  name             = "${local.ds_name_prefix}_lambda_create_user"
  type             = "AWS_LAMBDA"
  service_role_arn = aws_iam_role.appsync_lambda.arn
  lambda_config {
    function_arn = aws_lambda_function.create_user.arn
  }
}

resource "aws_appsync_datasource" "lambda_add_comment" {
  api_id           = aws_appsync_graphql_api.main.id
  name             = "${local.ds_name_prefix}_lambda_add_comment"
  type             = "AWS_LAMBDA"
  service_role_arn = aws_iam_role.appsync_lambda.arn
  lambda_config {
    function_arn = aws_lambda_function.add_comment.arn
  }
}

# Lambda permissions for AppSync to invoke
resource "aws_lambda_permission" "get_post" {
  statement_id  = "AllowExecutionFromAppSync"
  action         = "lambda:InvokeFunction"
  function_name  = aws_lambda_function.get_post.function_name
  principal      = "appsync.amazonaws.com"
  source_arn     = "${aws_appsync_graphql_api.main.arn}/*"
}

resource "aws_lambda_permission" "create_user" {
  statement_id  = "AllowExecutionFromAppSync"
  action         = "lambda:InvokeFunction"
  function_name  = aws_lambda_function.create_user.function_name
  principal      = "appsync.amazonaws.com"
  source_arn     = "${aws_appsync_graphql_api.main.arn}/*"
}

resource "aws_lambda_permission" "add_comment" {
  statement_id  = "AllowExecutionFromAppSync"
  action         = "lambda:InvokeFunction"
  function_name  = aws_lambda_function.add_comment.function_name
  principal      = "appsync.amazonaws.com"
  source_arn     = "${aws_appsync_graphql_api.main.arn}/*"
}

# Resolvers - Lambda (getPost, createUser, addComment)
# No request/response template = Direct Lambda: AppSync sends context object directly as Lambda event
resource "aws_appsync_resolver" "get_post" {
  api_id      = aws_appsync_graphql_api.main.id
  type        = "Query"
  field       = "getPost"
  data_source = aws_appsync_datasource.lambda_get_post.name
}

resource "aws_appsync_resolver" "create_user" {
  api_id      = aws_appsync_graphql_api.main.id
  type        = "Mutation"
  field       = "createUser"
  data_source = aws_appsync_datasource.lambda_create_user.name
}

resource "aws_appsync_resolver" "add_comment" {
  api_id      = aws_appsync_graphql_api.main.id
  type        = "Mutation"
  field       = "addComment"
  data_source = aws_appsync_datasource.lambda_add_comment.name
}

# Resolvers - DynamoDB with JavaScript runtime
locals {
  resolver_dir = "${path.module}/../appsync/resolvers"
}

resource "aws_appsync_resolver" "get_user" {
  api_id      = aws_appsync_graphql_api.main.id
  type        = "Query"
  field       = "getUser"
  data_source = aws_appsync_datasource.dynamodb.name
  code        = file("${local.resolver_dir}/getUser.js")
  runtime {
    name            = "APPSYNC_JS"
    runtime_version = "1.0.0"
  }
}

resource "aws_appsync_resolver" "list_users" {
  api_id      = aws_appsync_graphql_api.main.id
  type        = "Query"
  field       = "listUsers"
  data_source = aws_appsync_datasource.dynamodb.name
  code        = file("${local.resolver_dir}/listUsers.js")
  runtime {
    name            = "APPSYNC_JS"
    runtime_version = "1.0.0"
  }
}

resource "aws_appsync_resolver" "list_posts" {
  api_id      = aws_appsync_graphql_api.main.id
  type        = "Query"
  field       = "listPosts"
  data_source = aws_appsync_datasource.dynamodb.name
  code        = file("${local.resolver_dir}/listPosts.js")
  runtime {
    name            = "APPSYNC_JS"
    runtime_version = "1.0.0"
  }
}

resource "aws_appsync_resolver" "get_comments_by_post" {
  api_id      = aws_appsync_graphql_api.main.id
  type        = "Query"
  field       = "getCommentsByPost"
  data_source = aws_appsync_datasource.dynamodb.name
  code        = file("${local.resolver_dir}/getCommentsByPost.js")
  runtime {
    name            = "APPSYNC_JS"
    runtime_version = "1.0.0"
  }
}

resource "aws_appsync_resolver" "get_likes_for_post" {
  api_id      = aws_appsync_graphql_api.main.id
  type        = "Query"
  field       = "getLikesForPost"
  data_source = aws_appsync_datasource.dynamodb.name
  code        = file("${local.resolver_dir}/getLikesForPost.js")
  runtime {
    name            = "APPSYNC_JS"
    runtime_version = "1.0.0"
  }
}

resource "aws_appsync_resolver" "create_post" {
  api_id      = aws_appsync_graphql_api.main.id
  type        = "Mutation"
  field       = "createPost"
  data_source = aws_appsync_datasource.dynamodb.name
  code        = file("${local.resolver_dir}/createPost.js")
  runtime {
    name            = "APPSYNC_JS"
    runtime_version = "1.0.0"
  }
}

resource "aws_appsync_resolver" "like_post" {
  api_id      = aws_appsync_graphql_api.main.id
  type        = "Mutation"
  field       = "likePost"
  data_source = aws_appsync_datasource.dynamodb.name
  code        = file("${local.resolver_dir}/likePost.js")
  runtime {
    name            = "APPSYNC_JS"
    runtime_version = "1.0.0"
  }
}

# Field resolvers for nested types
resource "aws_appsync_resolver" "user_posts" {
  api_id      = aws_appsync_graphql_api.main.id
  type        = "User"
  field       = "posts"
  data_source = aws_appsync_datasource.dynamodb.name
  code        = file("${local.resolver_dir}/User_posts.js")
  runtime {
    name            = "APPSYNC_JS"
    runtime_version = "1.0.0"
  }
}

resource "aws_appsync_resolver" "post_comments" {
  api_id      = aws_appsync_graphql_api.main.id
  type        = "Post"
  field       = "comments"
  data_source = aws_appsync_datasource.dynamodb.name
  code        = file("${local.resolver_dir}/Post_comments.js")
  runtime {
    name            = "APPSYNC_JS"
    runtime_version = "1.0.0"
  }
}

resource "aws_appsync_resolver" "post_likes" {
  api_id      = aws_appsync_graphql_api.main.id
  type        = "Post"
  field       = "likes"
  data_source = aws_appsync_datasource.dynamodb.name
  code        = file("${local.resolver_dir}/Post_likes.js")
  runtime {
    name            = "APPSYNC_JS"
    runtime_version = "1.0.0"
  }
}

resource "aws_appsync_resolver" "post_like_count" {
  api_id      = aws_appsync_graphql_api.main.id
  type        = "Post"
  field       = "likeCount"
  data_source = aws_appsync_datasource.dynamodb.name
  code        = file("${local.resolver_dir}/Post_likeCount.js")
  runtime {
    name            = "APPSYNC_JS"
    runtime_version = "1.0.0"
  }
}
