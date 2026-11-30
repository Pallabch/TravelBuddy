ALTER TABLE "profile" ADD COLUMN "name" text DEFAULT '' NOT NULL;
ALTER TABLE "profile" ADD COLUMN "email" text DEFAULT '' NOT NULL;

-- One-time copy from the current auth provider. Later reads use profile.
UPDATE "profile" AS p
SET "name" = u.name, "email" = u.email
FROM neon_auth."user" AS u
WHERE u.id::text = p.user_id;
