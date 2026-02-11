import { util } from '@aws-appsync/utils';

export function request(ctx) {
  const id = util.autoId();
  const authorId = ctx.arguments.input.authorId;
  const title = ctx.arguments.input.title;
  const content = ctx.arguments.input.content;
  const createdAt = util.time.nowISO8601();
  const pk = 'POST#' + id;
  const sk = 'METADATA';
  const gsiSk = createdAt + '#' + id;
  const authorPk = 'AUTHOR#' + authorId;
  const authorSk = createdAt + '#' + id;
  return {
    operation: 'PutItem',
    key: util.dynamodb.toMapValues({ PK: pk, SK: sk }),
    attributeValues: util.dynamodb.toMapValues({
      id: id,
      authorId: authorId,
      title: title,
      content: content,
      createdAt: createdAt,
      GSI_PK: 'POST',
      GSI_SK: gsiSk,
      AUTHOR_PK: authorPk,
      AUTHOR_SK: authorSk,
    }),
  };
}

export function response(ctx) {
  const item = ctx.result;
  return {
    id: item.id,
    authorId: item.authorId,
    title: item.title,
    content: item.content,
    createdAt: item.createdAt,
  };
}
