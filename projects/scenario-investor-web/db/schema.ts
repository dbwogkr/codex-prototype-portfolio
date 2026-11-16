import { sqliteTable, text, integer, index } from 'drizzle-orm/sqlite-core';
export const profiles=sqliteTable('profiles',{
  userId:text('user_id').primaryKey(),
  settingsJson:text('settings_json').notNull(),
  updatedAt:integer('updated_at').notNull()
});
export const reports=sqliteTable('reports',{
  id:text('id').primaryKey(),userId:text('user_id').notNull(),title:text('title').notNull(),
  inputJson:text('input_json').notNull(),resultJson:text('result_json').notNull(),
  summaryJson:text('summary_json').notNull(),createdAt:integer('created_at').notNull()
},t=>[index('reports_owner_date').on(t.userId,t.createdAt)]);
export const rateLimits=sqliteTable('rate_limits',{
  key:text('key').primaryKey(),count:integer('count').notNull(),expiresAt:integer('expires_at').notNull()
},t=>[index('rate_limits_expiry').on(t.expiresAt)]);
