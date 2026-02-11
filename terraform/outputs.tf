output "appsync_api_id" {
  description = "AppSync API ID"
  value       = aws_appsync_graphql_api.main.id
}

output "appsync_api_url" {
  description = "AppSync GraphQL endpoint URL"
  value       = aws_appsync_graphql_api.main.uris["GRAPHQL"]
}

output "appsync_api_key" {
  description = "AppSync API key for demo requests"
  value       = aws_appsync_api_key.main.key
  sensitive   = true
}

output "dynamodb_table_name" {
  description = "DynamoDB table name"
  value       = aws_dynamodb_table.main.name
}

output "lambda_get_post_arn" {
  description = "ARN of the getPost Lambda function"
  value       = aws_lambda_function.get_post.arn
}

output "lambda_create_user_arn" {
  description = "ARN of the createUser Lambda function"
  value       = aws_lambda_function.create_user.arn
}

output "lambda_add_comment_arn" {
  description = "ARN of the addComment Lambda function"
  value       = aws_lambda_function.add_comment.arn
}
