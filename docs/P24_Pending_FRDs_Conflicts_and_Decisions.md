# P24 — FRD Reconciliation, Conflicts & Decision Register

### Confirmed configuration amendment — 2026-12-08 (R-17/R-18)

User decision: this deployment operates in India only. Shop setup does not ask for
timezone or currency: use fixed `Asia/Kolkata` and `INR` server defaults. Shop-local
day boundaries remain authoritative; device timezone never sets eligibility.

Owner may edit a milestone threshold at any time. Preserve its stable milestone
ID, prior definition versions, cumulative credited visits and all earned reward
snapshots. For an unearned milestone, when the new threshold has already been
passed, it becomes due on the next eligible credited visit. Example: changing
7 to 2 while a customer has 5 visits makes the target visit 6. Configuration edits
do not immediately credit visits or issue gifts. Raising a threshold uses the new
future threshold. A previously earned stable milestone is not earned again.
“Tomorrow” means the next eligible check-in (subject to the existing shop-local
one-visit/day cap), not an automatic calendar-day award. This does not introduce
recurring/modulo rewards. Phase 4 must evaluate the current terms and progress
atomically; the Phase 3 pure target-policy tests do not prove a deployed check-in.

These decisions supersede the timezone/currency input and restricted milestone-edit
proposals below. Shop lifecycle/archive, reward quantities, inventory, library-change
settlement and deletion proposals remain unapproved. Current configuration uses
versioned immutable IDs, never threshold text as the permanent milestone identity.


**Review date:** 2026-12-01  
**Project / technology:** P24 / Flutter + Firebase  
**Status:** Ten FRDs drafted and reconciled for review; requirements are not frozen  
**Sources:** Six supplied FRD bodies, consolidated KB v3.6, and explicit user decisions in this session

## 1. Outcome and Authority

The folder originally contained six FRDs. This pass reconciles them and adds Customer Profile & QR Identity and the three previously recommended FRDs. There are now ten domain specifications. Existing filenames are retained; the numbering below completes the previously ambiguous sequence.

| Classification | Meaning |
|---|---|
| CONFIRMED | Explicit confirmed KB rule or subsequent user decision recorded here |
| PROPOSED | A completed default for review; drafting it does not approve product behavior |
| OPEN POLICY INPUT | A required value, authority or policy not inferable from supplied sources |
| RESOLVED / PARTIAL / OPEN | Conflict disposition, independent of whether a proposed resolution was drafted |

Authority: subsequent explicit user decision → confirmed KB rule → compatible existing FRD detail. Recommendations never override confirmed behavior. Technical collection/event examples remain illustrative until the TDD selects one schema.

This pass completes review drafts, not implementation, live provisioning, external messaging, publication or privacy-policy approval. No SRS/TDD is claimed complete. External links already in the KB were not rechecked by this local requirements task.

## 2. Actual FRD Inventory and Domain Ownership

| ID | Domain and document | Status / ownership |
|---|---|---|
| FRD-01 | [Shop Management](FRD-01-Shop-Management) | Reconciled v1.2; shop setup, whole-library link, scanner entry |
| FRD-02 | [Streak & Check-in](FRD-02-Streak-Check-in) | Reconciled v1.2; credited visits, daily/bill guards, milestones |
| FRD-03 | [Gift & Rewards](FRD-03-Gift-Rewards) | Reconciled v1.2; library/bucket/item, both allocation origins, handover |
| FRD-04 | [Customer Profile & QR Identity](FRD-04-Customer-Profile-QR-Identity) | New v1.0; own profile/UID QR, progress and rewards |
| FRD-05 | [Authentication & Role-Based Access Control](FRD-Authentication-Role-Based-Access-Control) | Reconciled v1.1; existing filename retained; identity/session/role enforcement |
| FRD-06 | [Followers & Messaging](FRD-06-Followers-Messaging) | Reconciled v1.1; follow/unfollow, FCM installations/topics, broadcasts |
| FRD-07 | [Audit Logs](FRD-07-Audit-Logs) | Reconciled v1.2; immutable events, Owner read/CSV, failures |
| FRD-08 | [Staff Management](FRD-08-Staff-Management) | v1.1; shop-scoped Customer UID QR onboarding, membership, assignments/removal |
| FRD-09 | [White-label & Owner Provisioning](FRD-09-White-Label-Owner-Provisioning) | New v1.0; branded deployment, isolation, Owner setup/recovery |
| FRD-10 | [Account Lifecycle & Privacy](FRD-10-Account-Lifecycle-Privacy) | New v1.0; proposed suspension/deletion/retention lifecycle |

FRD-05 describes authentication contracts but delegates operational QR onboarding/membership to FRD-08. Customer presentation lives in FRD-04 and its feature domain; there is no overlapping Customer Application FRD. Owner provisioning/transfer belongs to FRD-09; privacy to FRD-10.

## 3. Confirmed Reconciliation Decisions

| ID | Binding behavior | Source / affected FRDs |
|---|---|---|
| R-01 | One Owner per branded app; multiple shops; protected Firestore Owner assignment | KB §§1–3; 01/05/09 |
| R-02 | Google/Apple Customer sign-in; optional phone; Customer QR is Firebase UID | KB §§1/3/5/7; 02/03/04/05/07 |
| R-03 | Cumulative eligible visits per shop, no missed-day reset; one credited visit/customer/shop/shop-local day | KB §§0/7; 01/02/04/07 |
| R-04 | Same-shop duplicate bill rejected across customers/dates; same number at another shop allowed | KB §§1/7/11, Audit §9; 02/07 |
| R-05 | Owner configures milestones; one earned entitlement/customer/shop/milestone; no recurring reset/modulo-five rule | KB §§6/7; 01/02/03 |
| R-06 | Shop links a whole selected library; library → bucket → item; milestone picker shows all active buckets | KB §§6/7; 01/02/03 |
| R-07 | Ordinary visit has no gift picker; milestone persists pending entitlement and needs Owner final allocation | KB §7; 02/03/07/08 |
| R-08 | Independent scanner: authorized shop/bucket → Customer UID QR → item; no check-in bill form, visit change or milestone consumption | KB §8; 01/02/03/07/08 |
| R-09 | Staff operates assigned shops only, both scanners; no library/stock CRUD, final milestone or handover permission | KB §§3/5/8; 01/02/03/05/08 |
| R-10 | Staff hides/preserves Customer data; partial unassignment keeps Staff; final unassignment restores Customer with same UID | KB §3; 01–08 |
| R-11 | Allocation and redemption separate; Owner confirms every gift handover | KB §§1/8/9; 03/04/07/08 |
| R-12 | First eligible visit creates shop follow; unfollow allowed; Owner broadcasts to all followers of one shop via FCM topics, no individual targeting | KB §10; 02/04/06/07 |
| R-13 | Owner-only immutable audits/CSV, failed critical actions and allocation/redemption audited separately; indefinite privacy-qualified retention | KB §11; all |
| R-14 | Current backend role/assignment enforces revocation; hidden UI/cached tokens never establish permission | KB §§2/3/12; 01/02/03/05/08/09 |
| R-15 | Owner enables independent allocation per bucket at creation/edit; enabled bucket permits Owner/assigned Staff direct allocation, no later Owner approval per Staff allocation | User 2026-12-01; supersedes KB O-03; 01/03/05/07/08 |
| R-16 | Customer signs in first and shows Firebase UID QR; Owner scans via Add as Staff Scanner under each shop, directly activating Staff for that shop. Invitation delivery/token/expiry/acceptance proposals are superseded; same UID/history and removal rules remain | User 2026-12-03; 01/04/05/07/08 |
| R-17 | India-only operation: fixed Asia/Kolkata and INR; no timezone/currency setup inputs | User 2026-12-08; 01/02/03/09 |
| R-18 | Owner edits milestone thresholds at any time; preserve stable IDs, versions, cumulative visits and earned rewards. Lowering 7 to 2 at 5 visits makes the next eligible visit (6) due; no reset, instant issuance or recurring reward | User 2026-12-08; 01/02/03/04/07 |
| R-19 | One user document contains profile, role and shop assignments. Trusted Firestore administration changes the initial Owner role in that document. Keep shops, libraries, buckets and items in root collections; current milestones live in shops with immutable versions in audit. Preserve IDs and history during migration | User 2026-12-18 approved [migration plan](firestore-migration-plan.md); 01/03/05/08/09 |
| R-20 | Check-in requires a nonblank bill number with trimmed edge whitespace, preserved case and leading zeros, and a positive INR amount with at most two decimal places (integer paise) | User 2026-12-21; confirms P-06; 02/07 |
| R-21 | A second distinct bill for the same customer/shop/local day is rejected and audited; no visit or completed bill reservation is created | User 2026-12-21; confirms P-07; 02/07 |
| R-22 | Gift definitions have unlimited availability; physical stock, reservation and consumption tracking are excluded from Phase 5 | User 2026-12-21; replaces P-04; 03 |
| R-23 | Each independent request allocates one unit, at most one per Customer/item/shop/India calendar day, enforced at commit | User 2026-12-21; resolves P-26 limit; 01/02/03/04/07/08 |
| R-24 | Pending milestone entitlements survive library changes and select from the currently connected active library; existing allocations retain their item snapshots | User 2026-12-21; resolves P-03 settlement; 01/02/03/04/07 |
| R-25 | An eligible check-in after unfollow reactivates that shop relationship, keeping first-follow, visit and reward history. The marketing preference continues to control delivery | User 2026-12-23; replaces P-17; 02/04/06/07 |
| R-26 | Staff/Owner roles pause Customer marketing delivery across installations. Preserve follows and restore eligible subscriptions on return to Customer | User 2026-12-23; confirms P-16; 04/06/08 |
| R-27 | Owner sends immediate public text broadcasts to one shop's FCM topic with title 1–100, body 1–1,000 characters and at most ten submitted broadcasts per shop/India day. Customer preference and device permission control eligibility | User 2026-12-23; confirms Phase 6 P-21; 06/07 |
| R-28 | Owner audit uses India-local display and date, shop, actor and event filters. Server generates safe filtered CSV and audits exports | User 2026-12-23; confirms Phase 6 P-22; 07 |

### 3.1 Session Decision Evidence

| Date | User instruction | Treatment |
|---|---|---|
| 2026-12-01 | “Draft recommended defaults for review” | Authorizes proposals, not product approval |
| 2026-12-01 | “owner have to enable it on bucket”, during creating/editing; “Once that is enabled, owner and staff can allocate it”; “Staff dont need permission from owner afterwards” | CONFIRMED R-15 / P-05 / D-13; replaces O-03 |
| 2026-12-03 | “He must sign into app ... customer ... QR code of user ID - Firebase ID ... Owner can scan it ... Add as Staff Scanner ... under each shop” | CONFIRMED R-16; replaces invitation onboarding and P-18 defaults |
| 2026-12-18 | Requested one user collection with role and approved the Firestore simplification plan | CONFIRMED R-19 for current configuration; remaining phase storage targets are documented for implementation review |
| 2026-12-21 | Selected unlimited gift definitions, one independent unit per Customer/item/shop/day, and current active library for pending milestones | CONFIRMED R-22/R-23/R-24 |

R-15 applies to independent allocations. Owner milestone confirmation and handover remain required. Use an Owner-controlled `independentAllocationEnabled` switch: no implicit opt-in. Validate the current switch and Staff assignment server-side at commit. Disabling blocks new independent allocations without rewriting past allocations/redemptions. This switch does not restrict milestone selection.

## 4. Original Conflicts — Disposition

Original C-01…C-12 IDs remain traceable. Drafted resolutions are not approvals.

| ID / priority | Verified issue | Disposition |
|---|---|---|
| C-01 / Critical | Staff marketing pause | RESOLVED R-26: preserve follows and pause delivery while Staff |
| C-02 / High | Later check-in after unfollow | RESOLVED R-25: an eligible check-in reactivates the follow |
| C-03 / Critical | Staff milestone vs Owner approval | RESOLVED R-07: durable pending entitlement; Owner can allocate later |
| C-04 / High | Independent gift vs streak | RESOLVED R-08: no count/reset/milestone consumption |
| C-05 / High | Allocated gift vs redeemed history | PARTIAL: states distinct R-11; Customer pending/available presentation P-15 |
| C-06 / Critical | Immutable indefinite audits vs deletion | OPEN: FRD-10/P-24 drafts controlled processing; retention/anonymization policy required |
| C-07 / High | Whole library vs milestone subsets | RESOLVED R-06: all active buckets; threshold edits confirmed R-18; quantity remains P-08 |
| C-08 / Critical | Wrong bill/refund/cancelled purchase | OPEN: Owner compensating corrections drafted P-09, not deleting original records |
| C-09 / Critical | White-label Firebase/identity isolation | OPEN: isolated-project default P-01, project/store ownership not approved |
| C-10 / Critical | UID QR can be copied | PARTIAL: UID retained R-02/current authorization R-14; recipient/rate controls P-13/P-26; no physical-presence guarantee |
| C-11 / Critical | Revocation with existing session | RESOLVED R-14: current backend state checked at commit |
| C-12 / High | Concurrent last-stock allocation | RESOLVED R-22: unlimited gift definitions; duplicate fulfillment prevented |

### 4.1 Additional Contradictions Found

| Finding | Resolution |
|---|---|
| Earlier register swapped FRD-02/03 | Actual 02 = Streak & Check-in; 03 = Gift & Rewards |
| Customer Profile FRD claimed but absent | Added 04; existing Authentication assigned 05 |
| 01/03/05 denied Staff Bucket Scanner | R-09/R-15: assigned shop, enabled bucket; no library CRUD |
| 03 required Owner approval for every independent gift | R-15 removes per-allocation approval after bucket enablement |
| 02 proposed replacing UID with signed QR | R-02: UID remains; signed QR only future proposal |
| 02 left daily cap/dedupe/one-time configured milestones unresolved | R-03/R-04/R-05 already settle these |
| 01/03 flattened library/bucket/item and omitted shop context | R-06/R-08 hierarchy and mandatory shop/bucket restored |
| Audit example null shop; optional-shop recommendation | R-08: mandatory authorized shop, no check-in bill form |
| KB O-03 treated Staff finalization as unknown | Explicit R-15 now closes O-03 and adds bucket switch |

## 5. Completed Defaults for Review

P-04, P-05, P-06, P-07, the R-16 replacement of P-18 and the independent allocation limit in P-26 are CONFIRMED. R-24 resolves the pending-library settlement portion of P-03. R-17/R-18 partly resolve P-02/P-08; their remaining details and other rows remain PROPOSED. Future approval must update affected FRDs and KB together. Unavailable policy evidence is identified separately below.

| ID | Drafted default / review choice | Status | Owning FRDs |
|---|---|---|---|
| P-01 | Separate Firebase project/business, separate non-production mapping; client-owned project/store accounts where feasible; validate brand/app/environment mapping | PROPOSED | 09/05 |
| P-02 | Shop name required; timezone/currency fixed for India without setup inputs (R-17). Optional display fields and Active/Inactive/Archived/archive rules still proposed | PARTLY CONFIRMED R-17; lifecycle PROPOSED | 01 |
| P-03 | Explicit whole-library link, initially disconnected; one active link/shop, multiple library definitions permitted; names/parent references required; preserve earned terms and allocated snapshots on edits; select pending milestone gift from currently connected active library; no milestone subset filter | PARTLY CONFIRMED R-24/R-06 | 01/03 |
| P-04 | Unlimited gift definitions; no physical stock tracking, reservation or consumption | CONFIRMED R-22 (replaces proposed stock model) | 03 |
| P-05 | Owner enables independent allocation per bucket at creation/edit; enabled bucket allows Owner and assigned Staff direct allocation, no later Owner approval; Owner handover still required | CONFIRMED R-15 | 03/08; 01/05/07 |
| P-06 | Nonblank bill string, trim edge whitespace, preserve case/leading zeros; positive INR amount with up to two decimal places, stored in minor units; no additional minimum | CONFIRMED R-20 | 02/07 |
| P-07 | Reject second credited visit on same customer/shop/day; keep failure audit only, no completed bill reservation for second distinct bill | CONFIRMED R-21 | 02/07 |
| P-08 | Stable/versioned milestones editable any time, retaining cumulative visits and earned terms. Already-passed lowered thresholds become due on next eligible visit (R-18); one unit/quantity and deletion remain proposed | PARTLY CONFIRMED R-18; quantity/deletion PROPOSED | 01/02/03 |
| P-09 | Owner reasoned correction/reversal; preserve original check-in/audit and bill key. Metadata correction does not change credit; reversal reduces credited total once with reviewed reward handling | PROPOSED | 02/03/07 |
| P-10 | No cumulative progress expiry for MVP; missed-day reset already prohibited | PROPOSED expiry | 02 |
| P-11 | Optional gift expiry disabled by default; snapshot at allocation; release reservation once on expiry; no default milestone-entitlement expiry | PROPOSED | 03 |
| P-12 | Owner cancellation/reversal with reason; unredeemed release once; redeemed return restocks only after confirmed physical return; no automatic clawback | PROPOSED | 03/07/10 |
| P-13 | Active Customer recipients only; reject Staff/Owner/suspended/deleting recipients and self-benefit; preserve history | PROPOSED | 02/03/04/08/10 |
| P-14 | Editable name; optional phone verified before marked verified; phone never needed for Google/Apple or used to grant roles | PROPOSED details | 04/05 |
| P-15 | Own pending entitlements, allocated/unredeemed items and redeemed history separated; both origins labeled | PROPOSED | 03/04 |
| P-16 | Pause Customer marketing while Staff/Owner; preserve follows and restore eligible subscriptions across installations | CONFIRMED R-26 | 06/08 |
| P-17 | An eligible check-in reactivates a previously unfollowed shop | CONFIRMED R-25 (replaces explicit re-follow proposal) | 06/04 |
| P-18 | SUPERSEDED invitation proposal. Confirmed replacement: person signs in as Customer, shows Firebase UID QR; Owner scans using Add as Staff Scanner under selected shop, activating Staff for that shop. No invitation/expiry/acceptance step | CONFIRMED R-16, user 2026-12-03 | 08/05/04/01 |
| P-19 | Verified provider linking only; no merging by name/email; retain UID | PROPOSED details | 05/04 |
| P-20 | Online-only check-in/allocation/handover commits; no offline business queue; reconcile uncertain request IDs | PROPOSED | 02/03/08 |
| P-21 | Immediate text: title 1–100/body 1–1000 characters; OS permission + marketing preference; quota 10 broadcasts/shop/day; no app quiet-hours scheduler, media, scheduling or Customer inbox for MVP | CONFIRMED R-27 for Phase 6 | 06 |
| P-22 | UTC storage/local display, date/shop/actor/type filters; safe server CSV and export auditing; reference/status instead of unnecessary message/PII copies; retention under P-24 | CONFIRMED R-28 for Phase 6; retention policy still P-24 | 07/06 |
| P-23 | Verified trusted Owner recovery/atomic transfer; revoke old privilege and audit; outgoing account suspended pending review; no public transfer UI | PROPOSED | 09/05 |
| P-24 | Controlled status/deletion job; Staff removal/Owner transfer or closure before identity deletion; cancel unfulfilled gifts with notice/release; approved per-class retention/anonymization/export/backup policy | PROPOSED workflow; OPEN policy inputs | 10/07/09 |
| P-25 | Existing surfaces: Staff shops/both scanners; Customer Profile/Gifts own history/follows; Owner reward approvals/handover in shop/reward context; no new tabs/discovery/Staff history/Owner branding editor | PROPOSED placement/exclusions | 01/03/04/06/08/09 |
| P-26 | One unit per independent request and one allocation/customer/item/shop/India day; current enabled flag/assignment always required | CONFIRMED R-23/R-15; additional rate controls and signed QR remain deferred | 02/03/04/08 |

### 5.1 Correction Details (P-09/P-12) — Proposed

Metadata correction appends reason/before/after. A corrected bill number must not collide with another used number: retain original key and reserve corrected key as alias transactionally, without new visit/milestone. Retry has one effect.

Void/refund reversal preserves original check-in/audit, adds compensating reversal, reduces effective credited count once, never below zero. Keep the reversed local date consumed for daily credit; replacement credit on that date requires a separately approved correction policy, not an ordinary second scan.

Review affected rewards: cancel unallocated entitlement; cancel/release unredeemed allocation under P-12; retain redeemed delivery history and record reviewed outcome without automatic physical stock return. Mark the milestone handled so reversal/re-crossing cannot silently issue it again. Do not implement a count decrement that leaves contradictory reward/stock states.

### 5.2 Policy Inputs That Cannot Be Invented

P-24 requires jurisdiction, named policy owner, retention basis/duration per data class, privacy notice, deletion timing, identity proof/support path, data-access request scope, backup/restore and export expiry procedures. FRD-10 contains the matrix; no numeric legal retention term is approved.

P-23 needs a trusted operator and accepted business-ownership evidence. P-01 needs actual client/project/store ownership and brand/package/environment/release values. Product limits are proposed and require review before launch.

## 6. Legacy Decision and KB Question Crosswalk

### 6.1 Original D Checklist

| ID | Current disposition |
|---|---|
| D-01 Firebase isolation | Proposed P-01 |
| D-02 Inventory | CLOSED R-22: unlimited definitions |
| D-03 Staff milestone | CLOSED: pending Owner allocation R-07 |
| D-04 Repeat milestones | CLOSED: once/customer/shop/milestone R-05 |
| D-05 Daily visits | CLOSED: at most one credited/customer/shop/local day R-03; second bill handling confirmed R-21/P-07 |
| D-06 Streak expiry | No missed-day reset R-03; broader expiry P-10 |
| D-07 Visit after unfollow | CLOSED R-25 |
| D-08 Staff notifications | CLOSED R-26 |
| D-09 Wrong check-in | Proposed P-09 |
| D-10 Gift expiry | Proposed P-11 |
| D-11 Offline | Proposed P-20 |
| D-12 Deletion/archive | Proposed P-02/P-03/P-12 |
| D-13 Bucket enablement | NEW CONFIRMED R-15/P-05: Owner enables; Staff directly allocates without later approval |

### 6.2 KB Questions

| KB ID | Disposition / review row |
|---|---|
| O-01 Inventory ownership/shared libraries | CLOSED R-22: no stock tracking |
| O-02 Deduction timing | CLOSED R-22: no stock deduction |
| O-03 Staff independent approval | CLOSED R-15/P-05/D-13; Owner bucket enablement, no per-allocation approval |
| O-04 Independent limits | CLOSED R-23 |
| O-05 Bill validation | CLOSED R-20/P-06 |
| O-06 Second bill storage | CLOSED R-21/P-07 |
| O-07 Milestone/library changes | Milestone edit adjustment/earned preservation confirmed R-18; library settlement R-24; milestone quantity policy P-08 |
| O-08 Allocated gift visibility | Phase 5 implements own pending, allocated and redeemed reward views; P-15/P-25 |
| O-09 Re-follow | CLOSED R-25 |
| O-10 Staff marketing | CLOSED R-26 |
| O-11 Staff onboarding | CLOSED R-16; P-18 invitation defaults superseded. P-19 provider recovery remains separate |
| O-12 Owner recovery | P-23 |
| O-13 Offline | P-20 |
| O-14 Privacy/backup retention | P-24 |
| O-15 Reversal/returns | P-09/P-12; R-22 excludes stock adjustments |
| O-16 Messaging/consent/inbox | P-21/P-22/P-24 |
| O-17 Milestone subsets/quantity | R-06 all active buckets; edits R-18; quantity remains P-08 |
| O-18 Project/store ownership | P-01 |

Audit AUD-OQ-010/011 are closed by R-08. Remaining AUD-OQ-005 → P-09; 008/012/013/014/017/018 → P-22/P-24; 015 → P-25; 016 → P-24. Event granularity/search/index/export-size details remain technical design decisions.

## 7. Shared Permissions and Transaction Contracts

| Action | Owner | Staff | Customer |
|---|---|---|---|
| Shop/library/bucket/item CRUD and bucket enablement | Yes | No | No |
| Check-in | Owned shop | Assigned shop | No |
| Independent Bucket Scanner/allocation | Authorized shop + enabled bucket | Assigned shop + enabled bucket | No |
| Prepare milestone selection | Yes | Assigned shop | No |
| Final milestone allocation | Yes | No | No |
| Confirm any handover | Yes | No | No |
| Staff/follower/message management | Yes | No | No |
| Own Customer records/QR/unfollow | No | Hidden | Yes |
| Audit view/CSV | Yes | No | No |
| Audit edit/delete through app | No | No | No |

At commit validate current role/status, deployment, shop assignment, bucket/library relationship, independent enabled switch, record state and idempotency. Origins share fulfillment, not eligibility. FCM side effects are retryable derived work; never claim Firestore and FCM delivery commit atomically.

Suggested logical event mapping for TDD; aliases are not additional required events:

| Meaning | Existing audit code | Other aliases |
|---|---|---|
| Check-in | SHOP_CHECKIN_RECORDED | CHECK_IN_COMPLETED, CHECKIN_COMPLETED |
| Milestone | STREAK_MILESTONE_REACHED | MILESTONE_EARNED |
| Milestone allocation | MILESTONE_GIFT_ALLOCATED | GIFT_ALLOCATED_FROM_MILESTONE |
| Independent allocation | BUCKET_GIFT_ALLOCATED | GIFT_ALLOCATED_MANUALLY |
| Handover | GIFT_REDEEMED | GIFT_HANDOVER_CONFIRMED |
| Independent source | GIFT_BUCKET_SCAN | MANUAL_BUCKET_SCAN, independent_bucket_scan |
| Milestone source | STREAK_MILESTONE | milestone |

Every independent allocation records shop/library/bucket/item, customer, initiator/role, timestamp and request reference. Bucket permission is not a per-gift Owner approval field. Milestone allocations record approving Owner; all handovers record confirming Owner.

## 8. Completion and Review Checklist

- [x] Inspect six actual FRDs and KB; correct numbering/coverage.
- [x] Reconcile daily cap, UID QR, Staff scanners, milestones and required audit shop context.
- [x] Add FRD-04/08/09/10 with flows, permissions, data contracts and acceptance criteria.
- [x] Draft remaining defaults for review with explicit proposal status.
- [x] Incorporate confirmed bucket enablement/direct Staff allocation across FRDs and KB.
- [x] Preserve C/D/O identifiers, source and status.
- [ ] Review/approve or revise proposals other than confirmed P-05/P-06/P-07, R-16/P-18 and the R-17/R-18 portions of P-02/P-08; supply policy inputs.
- [ ] Freeze requirements after decisions and policy blockers are settled or explicitly scoped out.
- [ ] Derive SRS/TDD: one schema/event catalog, security rules, Functions, FCM reconciliation, release runbooks and screen details.
- [ ] Implement and execute acceptance criteria; these drafts do not claim passing application tests.

Future changes record date/source, affected requirements, status and rationale, then update every affected FRD and KB. A checked drafting task is not product approval.
