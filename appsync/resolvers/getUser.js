import { util } from '@aws-appsync/utils';

export function request(ctx) {
  const { id } = ctx.args;
  return {
    operation: 'GetItem',
    key: util.dynamodb.toMapValues({
      PK: `USER#${id}`,
      SK: 'METADATA',
    }),
  };
}

export function response(ctx) {
  const item = ctx.result;
  if (!item) return null;
  return {
    id: item.id,
    username: item.username,
    createdAt: item.createdAt,
  };
}
