BEGIN;

--
-- Function: gen_random_uuid_v7()
-- Source: https://gist.github.com/kjmph/5bd772b2c2df145aa645b837da7eca74
-- License: MIT (copyright notice included on the generator source code).
--
create or replace function gen_random_uuid_v7()
returns uuid
as $$
begin
  -- use random v4 uuid as starting point (which has the same variant we need)
  -- then overlay timestamp
  -- then set version 7 by flipping the 2 and 1 bit in the version 4 string
  return encode(
    set_bit(
      set_bit(
        overlay(uuid_send(gen_random_uuid())
                placing substring(int8send(floor(extract(epoch from clock_timestamp()) * 1000)::bigint) from 3)
                from 1 for 6
        ),
        52, 1
      ),
      53, 1
    ),
    'hex')::uuid;
end
$$
language plpgsql
volatile;

--
-- ACTION CREATE TABLE
--
CREATE TABLE "account_passkey" (
    "id" uuid PRIMARY KEY DEFAULT gen_random_uuid_v7(),
    "authUserId" uuid NOT NULL,
    "relyingParty" text NOT NULL,
    "credentialId" text NOT NULL,
    "publicKey" bytea NOT NULL,
    "signCount" bigint NOT NULL,
    "backupEligible" boolean NOT NULL,
    "aaguid" uuid NOT NULL,
    "keysNonce" bytea NOT NULL,
    "keysCipherText" bytea NOT NULL,
    "createdAt" timestamp without time zone NOT NULL,
    "lastUsedAt" timestamp without time zone
);

-- Indexes
CREATE INDEX "account_passkey_person_idx" ON "account_passkey" USING btree ("authUserId");
CREATE UNIQUE INDEX "account_passkey_credential_idx" ON "account_passkey" USING btree ("credentialId");

--
-- ACTION CREATE TABLE
--
CREATE TABLE "passkey_ceremony" (
    "id" uuid PRIMARY KEY DEFAULT gen_random_uuid_v7(),
    "authUserId" uuid,
    "relyingParty" text NOT NULL,
    "challenge" bytea NOT NULL,
    "createdAt" timestamp without time zone NOT NULL
);

-- Indexes
CREATE INDEX "passkey_ceremony_created_idx" ON "passkey_ceremony" USING btree ("createdAt");


--
-- MIGRATION VERSION FOR halkyone_halkyon
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('halkyone_halkyon', '20261221020443011-passkeys', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261221020443011-passkeys', "timestamp" = now();

--
-- MIGRATION VERSION FOR halkyone_base
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('halkyone_base', '20261221005533522-passkeys', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261221005533522-passkeys', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod', '20261016112037532', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261016112037532', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod_auth_idp
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod_auth_idp', '20261125164232178', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261125164232178', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod_offline_sync
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod_offline_sync', '20261205012547539', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261205012547539', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod_auth_core
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod_auth_core', '20261016112140362', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261016112140362', "timestamp" = now();


COMMIT;
