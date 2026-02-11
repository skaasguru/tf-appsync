import { util } from '@aws-appsync/utils';

export function request(ctx) {
  const postId = ctx.arguments.postId;
  const userId = ctx.arguments.userId;
  const id = 'like-' + postId + '-' + userId;
  const createdAt = util.time.nowISO8601();
  const pk = 'POST#' + postId;
  const sk = 'LIKE#' + userId;
  return {
    operation: 'PutItem',
    key: util.dynamodb.toMapValues({ PK: pk, SK: sk }),
    attributeValues: util.dynamodb.toMapValues({
      id: id,
      postId: postId,
      userId: userId,
      createdAt: createdAt,
    }),
  };
}

export function response(ctx) {
  const item = ctx.result;
  return {
    id: item.id,
    postId: item.postId,
    userId: item.userId,
    createdAt: item.createdAt,
  };
}
