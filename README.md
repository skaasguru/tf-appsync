# AppSync Demo (Post, Comment, User, Likes)

AWS AppSync demo with **Lambda resolvers** (Python) and **DynamoDB resolvers** (JavaScript). All data is stored in a single DynamoDB table in **on-demand** capacity mode. Infrastructure is defined with **Terraform**.

## Architecture

- **GraphQL API**: User (with `posts`), Post (with `comments`, `likes`, `likeCount`), Comment, Like; queries and mutations.
- **Lambda (Python)**: `getPost`, `createUser`, `addComment`.
- **DynamoDB + JavaScript resolvers**: `getUser`, `listUsers`, `listPosts`, `getCommentsByPost`, `getLikesForPost`, `createPost`, `likePost`.

```mermaid
flowchart LR
  Client[Client]
  AppSync[AppSync API]
  LambdaGP[Lambda getPost]
  LambdaCU[Lambda createUser]
  LambdaAC[Lambda addComment]
  DDB[DynamoDB]
  Client --> AppSync
  AppSync -->|getPost| LambdaGP
  AppSync -->|createUser| LambdaCU
  AppSync -->|addComment| LambdaAC
  AppSync -->|getUser listUsers listPosts getCommentsByPost getLikesForPost createPost likePost - JS| DDB
  LambdaGP --> DDB
  LambdaCU --> DDB
  LambdaAC --> DDB
```

## Prerequisites

- [Terraform](https://www.terraform.io/downloads) >= 1.5
- [AWS CLI](https://aws.amazon.com/cli/) configured (credentials and region)
- Python 3.11+ (only if you run Lambda code locally; Terraform uses `archive_file` to zip)

## Deploy

From the repository root:

```bash
cd terraform
terraform init
terraform plan -out=tfplan
terraform apply tfplan
```

Save the outputs (API URL and API key) for the demo (from repo root):

```bash
export APPSYNC_URL=$(cd terraform && terraform output -raw appsync_api_url)
export APPSYNC_KEY=$(cd terraform && terraform output -raw appsync_api_key)
```

## Demo: Show Lambda and DynamoDB (JavaScript) resolvers

Use the same `APPSYNC_URL` and `APPSYNC_KEY` from the deploy step.

### 1. Create a user (Lambda)

```bash
curl -s -X POST "$APPSYNC_URL" \
  -H "Content-Type: application/json" \
  -H "x-api-key: $APPSYNC_KEY" \
  -d '{
    "query": "mutation CreateUser($input: CreateUserInput!) { createUser(input: $input) { id username createdAt } }",
    "variables": { "input": { "username": "alice" } }
  }'
```

Copy the returned `id` (e.g. `USER_ID`) for the next steps.

### 2. Create a post (DynamoDB JS)

```bash
curl -s -X POST "$APPSYNC_URL" \
  -H "Content-Type: application/json" \
  -H "x-api-key: $APPSYNC_KEY" \
  -d '{
    "query": "mutation CreatePost($input: CreatePostInput!) { createPost(input: $input) { id authorId title content createdAt } }",
    "variables": { "input": { "authorId": "'"$USER_ID"'", "title": "First post", "content": "Hello world" } }
  }'
```

Copy the returned post `id` (e.g. `POST_ID`).

### 3. Get a post (Lambda)

```bash
curl -s -X POST "$APPSYNC_URL" \
  -H "Content-Type: application/json" \
  -H "x-api-key: $APPSYNC_KEY" \
  -d '{
    "query": "query GetPost($id: ID!) { getPost(id: $id) { id authorId title content createdAt } }",
    "variables": { "id": "'"$POST_ID"'" }
  }'
```

### 4. List posts (DynamoDB JS)

```bash
curl -s -X POST "$APPSYNC_URL" \
  -H "Content-Type: application/json" \
  -H "x-api-key: $APPSYNC_KEY" \
  -d '{
    "query": "query ListPosts { listPosts { id authorId title content createdAt } }"
  }'
```

### 5. Add a comment (Lambda)

```bash
curl -s -X POST "$APPSYNC_URL" \
  -H "Content-Type: application/json" \
  -H "x-api-key: $APPSYNC_KEY" \
  -d '{
    "query": "mutation AddComment($input: AddCommentInput!) { addComment(input: $input) { id postId authorId content createdAt } }",
    "variables": { "input": { "postId": "'"$POST_ID"'", "authorId": "'"$USER_ID"'", "content": "Nice post!" } }
  }'
```

### 6. Get comments by post (DynamoDB JS)

```bash
curl -s -X POST "$APPSYNC_URL" \
  -H "Content-Type: application/json" \
  -H "x-api-key: $APPSYNC_KEY" \
  -d '{
    "query": "query GetCommentsByPost($postId: ID!) { getCommentsByPost(postId: $postId) { id postId authorId content createdAt } }",
    "variables": { "postId": "'"$POST_ID"'" }
  }'
```

### 7. Like a post (DynamoDB JS)

```bash
curl -s -X POST "$APPSYNC_URL" \
  -H "Content-Type: application/json" \
  -H "x-api-key: $APPSYNC_KEY" \
  -d '{
    "query": "mutation LikePost($postId: ID!, $userId: ID!) { likePost(postId: $postId, userId: $userId) { id postId userId createdAt } }",
    "variables": { "postId": "'"$POST_ID"'", "userId": "'"$USER_ID"'" }
  }'
```

### 8. Get likes for post (DynamoDB JS)

```bash
curl -s -X POST "$APPSYNC_URL" \
  -H "Content-Type: application/json" \
  -H "x-api-key: $APPSYNC_KEY" \
  -d '{
    "query": "query GetLikesForPost($postId: ID!) { getLikesForPost(postId: $postId) { id postId userId createdAt } }",
    "variables": { "postId": "'"$POST_ID"'" }
  }'
```

### 9. Nested query example: listUsers with posts, comments, and like count

You can query `listUsers` and get each user's posts, with comment content and number of likes per post:

```bash
curl -s -X POST "$APPSYNC_URL" \
  -H "Content-Type: application/json" \
  -H "x-api-key: $APPSYNC_KEY" \
  -d '{
    "query": "query ListUsersWithPosts { listUsers { id username posts { id title content comments { content } likes { id } likeCount } } }"
  }'
```

Example GraphQL query:

```graphql
query ListUsersWithPosts {
  listUsers {
    id
    username
    posts {
      id
      title
      content
      comments { content }
      likes { id }
      likeCount
    }
  }
}
```

### Optional: AWS CLI

You can also call the API with the AWS CLI:

```bash
aws appsync execute-graphql-api \
  --api-id "$(cd terraform && terraform output -raw appsync_api_id)" \
  --query "query ListUsers { listUsers { id username createdAt } }" \
  --authentication-type API_KEY \
  --api-key "$APPSYNC_KEY"
```

## Teardown

```bash
cd terraform
terraform destroy
```

Confirm when prompted. This removes the AppSync API, Lambdas, DynamoDB table, and IAM roles.
