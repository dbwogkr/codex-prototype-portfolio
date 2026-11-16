import { sqliteTable, text, integer, index, primaryKey, uniqueIndex } from 'drizzle-orm/sqlite-core';

export const posts = sqliteTable('posts', {
  id: text('id').primaryKey(), ownerId: text('owner_id').notNull(),
  title: text('title').notNull(), category: text('category').notNull(),
  reward: text('reward').notNull(), duration: text('duration').notNull(),
  deadline: text('deadline').notNull(), url: text('url').notNull(), urlKey: text('url_key'),
  content: text('content').notNull(), status: text('status').notNull(),
  source: text('source').notNull(), createdAt: integer('created_at').notNull(),
  updatedAt: integer('updated_at').notNull(),
}, table => [index('posts_owner_created').on(table.ownerId, table.createdAt), uniqueIndex('posts_owner_url').on(table.ownerId, table.urlKey)]);

export const bookmarks = sqliteTable('bookmarks', {
  ownerId: text('owner_id').notNull(), postId: text('post_id').notNull(),
}, table => [primaryKey({ columns: [table.ownerId, table.postId] })]);
