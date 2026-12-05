# P24 development backend

Only `prize24v3` (project number `1053587140868`) / deployment
`p24-development` is configured. Functions and the default Native Firestore
database use `asia-south1`; public parameters live in `functions/.env.prize24v3`. No emulator,
production configuration or service-account keys are included.

From the repository root:

```sh
make backend-install
make backend-check
cd firebase
firebase deploy --project prize24v3 --only functions:p24,firestore:rules --non-interactive
```

The Firestore location is explicit in `firebase.json` and checked by `make config-check`.
Deployment can require billing/IAM/API setup. Do not silently upgrade a project
or use another project if deployment fails.

## Identity APIs and records

- `identitySession`: Firebase-authenticated caller; creates an ordinary Customer
  for a first Google/Apple sign-in, or resolves current protected authority.
  Returns Customer profile only for the Customer role.
- `identityAction`: `{operation, data}`. Operations are `addStaffByQr`
  (`requestId`, `customerUid`, `shopId`), `setStaffShops` (`requestId`, `uid`,
  `shopIds`), and `updateProfile` (`requestId`, optional contact `phone` string).
  No public operation grants/replaces Owner. Profile fields are allowlisted;
  contact numbers are never labeled verified or used to grant authority.
- `identityDirectory`: `{section: "shops" | "members", cursor?}`. Owner sees
  paged shops/memberships; Staff receives only the assigned shop names/status.
  Customer cannot use this endpoint. Pages contain at most 50 records, with
  `nextCursor` for each independently requested section.
- `readiness`: authenticated connection check; grants no business authority.

Protected collections: `deployment/current` (single Owner UID/deployment),
`access/{uid}` (effective role/status/shop IDs/revision), `profiles/{uid}`
(Customer data), `memberships/{uid}` (current/last membership period),
`requests/{hash}` (caller/request fingerprint and committed result), and
`audit/{eventId}` (immutable server event envelope). Shop records are consumed
from `shops/{id}`; shop creation is Phase 3. Every shop must have the current
`deploymentId`; an archived shop cannot receive a new assignment.

Only `access/{ownUid}` has a direct client **get** rule, for live role refresh.
All client writes, collection lists, audit/profile/other business reads and
Storage access are denied. Callables read authoritative role/deployment and
membership inside mutation transactions; cached claims are not role grants.
Business changes, request result and required success audits commit together.
Business rejections append a bounded failure event without the rejected mutation.
Structural requests without a valid request ID are rejected before this transaction.
Infrastructure failure rolls back the operation; it does not claim an audit exists.

## Staff QR flow (R-16)

Person signs in as Customer → shows own Firebase UID QR → Owner opens a shop's
**Add as Staff Scanner** → scans → server promotes that existing Customer and
assigns that shop. No invitations, email channel, matching emails, tokens,
expiry or separate acceptance. QR alone grants no permission.

Retries retain the request ID. Repeated frames/scans never duplicate successful
promotion. Unknown/inactive/foreign UID, wrong deployment/shop and non-Owner
actors cannot promote. Existing Staff already assigned to that shop is a no-op;
additional shops use Owner Staff management. Membership, effective role and
required audits change atomically; Customer profile/history remain untouched.
Removing the final assignment restores Customer. Prior periods remain in audit
history and new membership periods reference the preceding period.

Audit events: `CUSTOMER_REGISTERED`, `OWNER_ROLE_PROVISIONED`,
`STAFF_ADDED_BY_QR`, `STAFF_SHOP_ASSIGNED`, `STAFF_ASSIGNMENTS_CHANGED`,
`STAFF_REMOVED`, `USER_ROLE_CHANGED`, `CUSTOMER_PROFILE_UPDATED` and
`IDENTITY_ACTION_REJECTED`. Envelope: schema version, deployment, actor UID/role,
server UTC epoch milliseconds, request ID, outcome and allowlisted transition
metadata. No provider tokens, QR images or contact-phone values are logged.
Owner audit browsing/CSV follows in Phase 6; no audit editing API or rule exists.
No TTL/deletion policy is configured; privacy processing awaits approved policy.

## Trusted initial Owner provisioning

First enable Firebase Authentication and Google/Apple providers and complete a
real sign-in in the app. An operator must independently verify the intended Owner
and business before running this script with IAM-backed Application Default
Credentials. The Firebase CLI login alone does not provide ADC to Admin SDKs.
Never put a service-account key in Git or send it through chat.

```sh
cd firebase/functions
npm run build
node scripts/provision-owner.cjs prize24v3 p24-development OWNER_UID OPERATOR_REFERENCE 'Verified initial Owner' UNIQUE_REQUEST_ID
```

The script verifies an enabled Google/Apple Auth identity, requires an existing
Customer profile, and atomically grants the sole Owner with audits. Concurrent
attempts cannot produce two Owners. Repeating the existing grant has no extra
effect; replacing an Owner is refused. Recovery/transfer policy remains P-23.
The operator/reason are audit evidence, not a substitute for external verification.

## Current deployment and smoke checks

All four Functions and the restrictive Firestore rules are deployed to
`prize24v3` in `asia-south1`. An unauthenticated POST to every callable returns
401/UNAUTHENTICATED. A seven-day cleanup policy covers only generated container
images in the development `gcf-artifacts` repository; audit/data retention is unchanged.

```sh
cd firebase/functions
node scripts/check-callables.cjs
```

If a real Google/Apple Firebase ID token is supplied locally through
`P24_SMOKE_ID_TOKEN`, the same script also checks authenticated readiness without
printing the token. Never paste tokens or credentials into chat or commit them.
Latest provider inspection still returned `CONFIGURATION_NOT_FOUND`; real sign-in
and Owner/Staff acceptance have not run. The following gates remain.

## Hosted acceptance still required

1. Initialize Firebase Authentication in `prize24v3` and enable Google/Apple.
2. Complete native OAuth/client setup per the root README and Flutter Firebase guide.
3. Re-run the deployed callable smoke checks, including authenticated readiness.
4. Sign in two real test accounts, resolve both Customers, provision the verified
   Owner UID, and use a trusted development shop record (Phase 3 supplies shop UI).
5. On iOS hardware, scan Customer QR under that shop; verify Staff-only UI,
   preserved Customer data, rejection for a non-Owner and real-time final removal.
6. Verify hosted rules deny every direct write, other-user reads, audit reads and
   collection lists, while allowing only the signed-in user's own access get.
7. Confirm required audits and idempotency with a repeated request. Test a stale
   open Staff session after removal. Never substitute a mock result for this evidence.

Unit tests use a rollback-capable store double; they do not run Firebase emulators
or establish that hosted IAM, deployed rules or provider credentials work.
