import { util } from '@aws-appsync/utils';

export function request(ctx) {
  return {
    operation: 'Query',
    index: 'gsi_list',
    query: {
      expression: 'GSI_PK = :gsiPk',
      expressionValues: util.dynamodb.toMapValues({
        ':gsiPk': 'USER',
      }),
    },
    scanIndexForward: true,
  };
}

export function response(ctx) {
  const items = ctx.result.items || [];
  return items.map((item) => ({
    id: item.id,
    username: item.username,
    createdAt: item.createdAt,
  }));
}
