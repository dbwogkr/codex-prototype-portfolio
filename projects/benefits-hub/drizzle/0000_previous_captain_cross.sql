CREATE TABLE `bookmarks` (
	`owner_id` text NOT NULL,
	`post_id` text NOT NULL,
	PRIMARY KEY(`owner_id`, `post_id`)
);
--> statement-breakpoint
CREATE TABLE `posts` (
	`id` text PRIMARY KEY NOT NULL,
	`owner_id` text NOT NULL,
	`title` text NOT NULL,
	`category` text NOT NULL,
	`reward` text NOT NULL,
	`duration` text NOT NULL,
	`deadline` text NOT NULL,
	`url` text NOT NULL,
	`url_key` text,
	`content` text NOT NULL,
	`status` text NOT NULL,
	`source` text NOT NULL,
	`created_at` integer NOT NULL,
	`updated_at` integer NOT NULL
);
--> statement-breakpoint
CREATE INDEX `posts_owner_created` ON `posts` (`owner_id`,`created_at`);--> statement-breakpoint
CREATE UNIQUE INDEX `posts_owner_url` ON `posts` (`owner_id`,`url_key`);