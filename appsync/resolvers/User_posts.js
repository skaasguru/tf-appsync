import { util } from '@aws-appsync/utils';

export function request(ctx) {
  const userId = ctx.source.id;
  return {
    operation: 'Query',
    index: 'gsi_by_author',
    query: {
      expression: 'AUTHOR_PK = :pk',
      expressionValues: util.dynamodb.toMapValues({
        ':pk': `AUTHOR#${userId}`,
      }),
    },
    scanIndexForward: false,
  };
}

export function response(ctx) {
  const items = ctx.result.items || [];
  return items.map((item) => ({
    id: item.id,
    authorId: item.authorId,
    title: item.title,
    content: item.content,
    createdAt: item.createdAt,
  }));
}
