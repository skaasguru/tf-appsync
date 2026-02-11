import { util } from '@aws-appsync/utils';

export function request(ctx) {
  const postId = ctx.source.id;
  return {
    operation: 'Query',
    query: {
      expression: 'PK = :pk AND begins_with(SK, :sk)',
      expressionValues: util.dynamodb.toMapValues({
        ':pk': `POST#${postId}`,
        ':sk': 'COMMENT#',
      }),
    },
  };
}

export function response(ctx) {
  const items = ctx.result.items || [];
  return items.map((item) => ({
    id: item.id,
    postId: item.postId,
    authorId: item.authorId,
    content: item.content,
    createdAt: item.createdAt,
  }));
}
