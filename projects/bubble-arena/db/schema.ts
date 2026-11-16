// Intentionally empty by default.
// Add Drizzle tables here when the site actually needs a database.
// See examples/d1/db/schema.ts for an opt-in example.
import { sqliteTable,text,integer,index } from 'drizzle-orm/sqlite-core';
export const profiles=sqliteTable('profiles',{id:text('id').primaryKey(),name:text('name').notNull(),color:integer('color').notNull().default(0)});
export const rooms=sqliteTable('rooms',{id:text('id').primaryKey(),state:text('state').notNull(),version:integer('version').notNull().default(0),updated:integer('updated').notNull()},t=>[index('idx_rooms_updated').on(t.updated)]);
