# INKBAY — Whitepaper

**Version 2.0 — December 2026**

**Canonical document:** English (`en`). The other eleven pinned languages are complete translations of this text. Where a translation and this document differ, this document governs.

**Scope:** the product, the currency, the escrow and review system, the language system and the operating rules of INKBAY.

**What changed since v1.0:** this edition matches the shipped client. The headline changes are the per-language moderator census gate and the pending report queue, the blind review council with 24-hour shifts, the fourth report reason `Other (self-written)`, the translation-report flow, the hiring evaluation session (200 INK base, 2 INK per review, 10 days), the 72-hour appeal window, and single-language moderator certificates.

---

## 0. Executive Summary

INKBAY is a reading and creation platform for long-form fiction, built around exactly two content formats: `NOVEL` (text fiction) and `COMIC` (illustrated fiction). There is no audio layer of any kind. No narration, no text-to-speech, no audio upload path, no audio player, and no listen button. The content contract is text and sequential art only.

INKBAY is paid for in Pi and keeps its books in INK at a fixed rate of **100 INK = 1 Pi**. INK is not a platform token and is never given away. It is created only when Pi is deposited (1 Pi becomes 100 INK) and destroyed only when INK is withdrawn (100 INK becomes 1 Pi, less a 0.01 Pi network fee). There are no airdrops, no welcome bonuses, no mining, no staking yield and no reward printing. Every refund, prize, escrow release and moderation split is paid from INK that already exists on the ledger.

The revenue rule is public and fixed: **90% of every paid chapter unlock goes to the creator side, 9% to platform operations and 1% to the invite program.** The platform's gross fee is 10%, and the 1% invite commission is carved out of that fee rather than added on top. When the chapter belongs to a translation, the author and the translator divide the creator's 90% under the split the author published in the hiring post — translator share from 10% to 80% in 1-point steps, author receiving the remainder. The platform's 10% never changes.

Trust is backed by money rather than promises. Publishing a story locks a **1,000 INK escrow for 90 days**. Applying to translate a work locks a **200 INK** deposit that also seeds its evaluation pool. Filing a reader report against an original work locks **20 INK**. Casting a moderator vote locks **5 INK**. Casting a reviewer vote in a hiring evaluation locks **2 INK**. Filing an appeal locks **100 INK**. A confirmed violation forfeits the story escrow and splits the resulting pool **20% to correct reporters and 80% to correct reviewers**; every reader who paid for the affected work is refunded in full. Unlock revenue stays locked for **90 days**, which is exactly the window in which a violation can be found and the money clawed back.

Moderation capacity is a gate, not an assumption. A language's Report Center opens only when **at least 20 ACTIVE single-language moderator certificates** exist for that language. Until then, valid reports wait in a **pending queue** — no deposit is collected, the work stays fully visible, and there is no maximum wait; the queue activates the moment the census is met. Opened cases are decided by a **blind council** whose seats are drawn by rank tier, each seat voting inside a **24-hour shift**.

Three language layers are kept strictly separate. **Layer 1** is the interface language, switchable instantly in Profile across twelve pinned languages. **Layer 2** is certification: native-language certificates, translator certificates per ordered language pair, reviewer certificates and single-language moderator certificates. **Layer 3** is work language: the original language declared by the author and the target language of each translation. Changing one layer never changes the others.

Quality is produced by people who have proven their language skill and who have money at risk. Translators pass a directional certificate and then sit a paid, anonymous ten-day evaluation session. Reviewers pass a native-language certificate before they may sit the reviewer exam. Moderators pass a twelve-question exam, hold a certificate in exactly one language, and are ranked by the accuracy and punctuality of their past shifts. Authors cannot moderate, assess or stake their own work, and contracted translators of a work cannot moderate or stake that work either.

INKBAY ships first as a complete Godot client that demonstrates the full rule set on simulated balances, then as a hosted service with a real Pi settlement gateway, a double-entry ledger and audited moderation. The whitepaper describes both: the rules are identical, only the custody of Pi changes.

---

## 1. Design Principles

Eight rules constrain every product decision. They are listed here because each later section is a consequence of them.

1. **Two formats, no audio.** Only `NOVEL` and `COMIC` exist. Any payload carrying audio keys is rejected by the content validator. Audio is not a disabled feature; it is outside the product.
2. **One peg, one direction of issuance.** 100 INK is always 1 Pi. INK is minted only against a confirmed Pi deposit and burned only on withdrawal. There is no second issuance path.
3. **No invented rewards.** Promotions, certificates, exams, referrals, staking and moderation never create INK. They redistribute INK that already exists, or they pay nothing.
4. **Money is a ledger, not a column.** Every balance change is a balanced double-entry transaction with an idempotency key. No code path performs `balance = balance + x`.
5. **Trust costs a deposit.** Anything that can damage another participant — publishing, translating, reporting, voting, appealing — requires a refundable or forfeitable deposit. Reviews that cost nothing get nothing checked.
6. **Humans decide, money filters, capacity gates.** Automation prepares cases, anonymises identities and enforces deadlines; a case is never opened without enough certified moderators to decide it; people with certified language skill and skin in the game decide outcomes.
7. **Languages are separate state.** Interface language, certification language and work language are three different things and are never collapsed into one setting.
8. **Published constants.** Every rate, deposit, deadline and threshold in this document is a product constant, visible in the interface where it applies. Changing one is a versioned governance event, not a silent tweak.

---

## 2. Product Overview

INKBAY has five kinds of participants, and one account can hold several roles.

- **Readers** discover works, read free chapters, unlock paid chapters with INK, tip authors, follow stories, report original works (20 INK deposit) and flag translations for quality (no deposit), and stake INK on works they believe in.
- **Authors** publish `NOVEL` or `COMIC` works, set a per-chapter unlock price, hold a 1,000 INK escrow per work, hire translators, manage translations of their own work, and may appeal a confirmed violation once per case.
- **Translators** hold a directional translator certificate, apply to hiring posts with a 200 INK deposit, sit behind anonymous evaluation sessions, sign a split contract and deliver translated chapters. A translator can also be reported on translation quality and gets a 72-hour window to accept or appeal.
- **Reviewers** hold a native-language certificate plus a reviewer certificate, and score candidate translations inside anonymous 10-day sessions with a 2 INK deposit per review.
- **Moderators** hold a single-language moderator certificate, vote inside blind councils with a 5 INK stake per case, work 24-hour shifts, and are promoted or demoted by the accuracy and punctuality of their decision history.

The core loop is: an author publishes a work and stakes 1,000 INK; readers read free chapters and unlock paid ones; unlock revenue is locked for 90 days and then released to the creator side; a translator can be hired for another language, and readers of that language unlock the translated edition under the same rules; reports, appeals and quality reviews can interrupt the loop at any point, and money moves only along the paths described in this document.

Nothing in INKBAY is priced in a second currency. There is no premium currency, no points, no gems, no separate creator credit. One unit of account, one peg.

---

## 3. Product Architecture

### 3.1 Content Model

A **work** is the top-level object. It carries a title, a cover in 2:3 ratio, a genre, a content format (`NOVEL` or `COMIC`), an original language, a synopsis and a publication state.

Below the work sit **chapters**. A `NOVEL` chapter is an ordered set of text blocks; a `COMIC` chapter is an ordered set of page images with optional text overlays. Both share the same commercial rules: a chapter has an unlock price in INK, where zero means free, and a chapter can be locked, unlocked or withdrawn.

A **translation** is a derivative work. It references the source work, declares one target language, and owns its own chapter list, its own unlock prices and its own entitlements. A reader who unlocked the Vietnamese edition does not own the Japanese edition; each edition is a separate purchase.

Entitlements are the single source of truth for reading rights. There is no "is this chapter free" flag consulted at read time beyond the entitlement check and the chapter price. Content itself is delivered page by page through short-lived signed links bound to the reader's account and session, and every delivery is logged for forensic watermarking.

### 3.2 Reader Experience

The reader surface is organised into five destinations.

**Explore** shows the available balance, a notification bell with an unread badge, search, format chips (`All`, `NOVEL`, `COMIC`), genre chips, language chips, a `Top Stake` block and a `Most Read` block. Story cards show title, author, language, format, price range and reading signal. The bell lists actionable notifications, marks them read and routes each one to the screen it belongs to; individual entries can be dismissed.

**Library** holds saved works and in-progress reading, and is the place where unlock confirmations and stake confirmations are surfaced.

**Story Page** presents cover, synopsis, chapter list, unlock price per chapter, save/follow, `Apply as translator`, `Unlock`, `Stake`, `Report` and, for translated editions, `Report a translation problem`.

**Reader** presents the chapter, chapter navigation, font size controls `A−` and `A+`, and a single row of actions under the chapter navigation: `Unlock now · x INK`, `Top up INK`, `Tip`, `Stake`, `Report`, and `Highlight & report a translation error`. Copy suppression and a per-session watermark are always active.

**Wallet** is described in section 3.7.

Free chapters are readable without any balance. A locked chapter shows its price and either unlocks immediately when the balance is sufficient or offers a top-up when it is not. Reading progress, font size, line spacing, background and page mode are stored per account and synced across devices.

### 3.3 Author Studio

Author Studio has four tabs: **Overview**, **Works**, **Translation** and **NFT**. There is no numeric badge on the tabs; counts live inside each tab.

Creating a work collects format, genre, a 2:3 cover, the original language, the synopsis and the content, then publishes with a single action: `Publish & lock 1,000 INK (90 days)`. The deposit is taken from the author's available balance; it is not a fee and it is returned in full after 90 clean days.

Editing a work covers metadata, chapter selection, unlock price and the original language. The original language is locked after publication because certificates, translations and revenue splits are all keyed to it.

Chapter writing supports drafts that survive navigation, word counts, scheduled publication and submission. Every chapter passes the content validator, which rejects audio keys, empty bodies, malformed comic pages and forbidden payloads.

The Translation tab lists hiring posts created by this account, with a filter per work, and exposes the candidate list, the evaluation report and the two contract actions described in section 3.4.

### 3.4 Translation Marketplace

An author opens a hiring post for one of their own works. The post declares the work, the source language read from the work, the target language, the expected unlock price, the chapter used as a test, and the revenue split offered to the translator in 1-point steps from 10% to 80%. The platform's 10% is fixed and is not part of the negotiation.

The split can be edited while no translator has been formally engaged. Once a translator is selected the split is locked for that language edition.

A translator applies by submitting the test chapter together with a **200 INK deposit**. Eligibility requires an `ACTIVE` translator certificate for the exact ordered pair, and the author of the work cannot apply to translate it. Applications wait in a queue for **30 days**; leaving the queue or letting it expire refunds the full 200 INK. Withdrawal before a session opens is always available.

When the author opens an evaluation session, the selected candidate's 200 INK becomes the base of the session pool described in section 6.3. The author sees, per candidate: the aggregate median score, the consensus decision (`Pass`, `Needs revision`, `Fail`), the count of valid reviews and the outcome of the candidate's sample — **not** the reviewers' native-language comment text, because the author by definition does not read that language. The author then selects a translator, who is committed against the 200 INK already held; no additional amount is taken at selection.

Selecting a translator commits exactly the 200 INK already held; the author pays nothing extra at selection. A candidate who has waited more than 30 days leaves a marker on the work so the author can open a fresh hiring post.

After signing, the author may **warn** a translator, which delivers a notice into the translator's responsibility tab, or **terminate the contract**. If a second quality report against the same translation is confirmed, only termination remains available.

Opening a translation for sale requires an active contract with a published split. A translated chapter whose edition has no contract and no split is blocked from unlocking with the `split_unset` state. INKBAY never invents a default 60/30 split.

### 3.5 Review Center (Hiring Evaluation)

The Review Center scores candidate translations for hiring posts. Access requires a reviewer certificate for the language being evaluated, which in turn requires an active native-language certificate for the same language.

A session runs for **10 days**. The candidate's identity is fully hidden from reviewers. Each reviewer deposits **2 INK** to join, and every submitted review must score all four criteria — **fidelity, naturalness, address & tone, no machine translation** — on a 1–5 scale, draw a decision consistent with the session's median score, and carry a comment of at least 20 characters. Reviews further than 1.25 points from the consensus median are void. Skipped, careless (unauthenticated or trust score below 70) or uncooperative reviews forfeit their 2 INK to the pool.

The pool is **200 INK (the candidate's application stake) plus 2 INK per seated reviewer**, and it is distributed to valid, consensus-matching reviewers weighted by reviewer tier: Tier 1 at 1,000‰ and Tier 2 at 1,500‰. Tier 2 requires a trust score of at least 90. Shares are floored to the cent; the remainder is recorded as reconciliation surplus (`RCN-RV-*`). Money is never minted: a session with no valid reviews returns every deposit and refunds the candidate.

The author's decision — hire, revise or reject — is made from the aggregate report; the individual comments stay inside the Center.

### 3.6 Report Center

The Report Center hosts two distinct flows: **reports against original works** and **reports against translations**.

**Original-work reports.** The report form offers four reason groups drawn from the work's origin. Every work can be reported for **content-policy violation** and, when the case is confirmed, the author's escrow funds the reward pool. Works presented as original creation add **copyright / unauthorized copying**; works whose claimed web2 source is falsified add **falsified source / impersonation**. The fourth option, **Other (self-written)**, requires the reporter to type at least 8 characters describing the violation. All valid reasons for one original work share a single case and 30-day collection window; each account counts at most once for that work, while each reporter's reason, evidence and self-written text are retained separately. Submitting costs a **20 INK deposit**, collected when the case's council is seated.

**Translation reports.** A reader can flag a specific translated chapter for **translation quality** or for **Other (self-written)** without any deposit. Reports against the same work and target language merge into one translation case regardless of reason; each account counts at most once for that translation. A confirmed violation there routes first to the translator — who has **72 hours** to accept the finding or appeal it with a panel review — and only then to the author, whose options are a warning that stays on file, or contract termination.

**Capacity gate.** A language's Report Center opens only while at least **20 moderators hold ACTIVE single-language certificates in that language**. Reports filed before that wait in a **pending queue**: no deposit is taken, the work stays visible, and there is no expiry. Activation happens automatically — on a new submission, a roster change, a certification change or scheduled processing — and every queued report's 30-day collection window starts simultaneously. Reporters whose balance is short at activation get a **14-day top-up grace**; a slot that still cannot pay is voided and excluded from the five-reader threshold, with no money lost because none was held.

**Case handling.** Five distinct readers reporting the same work inside 30 days open a case, regardless of the reasons selected; it is then decided by a blind council (section 6.5). Moderators see cases only in their certified language, never a case they reported, never a case involving their own work or contract, and always under an anonymous code. Certified moderators can open the case's full report roster: every submission, evidence, scope and timestamp, each one labelled `Anonymous #N` — reporter identities are never rendered, even to moderators.

Statuses are explicit: `Collecting reports`, `Pending · center not open`, `Blind council · 24h per seat`, `Extended 48h · missing votes`, `Suspended · council could not conclude`, `Under appeal`, `Closed · violation`, `Closed · no violation`, `Inconclusive · closed neutrally`, `Removed · quorum not met`, `Violation confirmed · translator response`, `Appeal won · cleared`, and the post-decision author states (`Reminded · contract kept`, `Contract terminated`).

### 3.7 Wallet

The wallet has three parts, always visible together:

1. **Total assets** — available plus locked, with a show/hide control.
2. **Available balance** — INK that can be spent now, with a Pi equivalent and the actions `＋ Top up INK` and `↗ Withdraw Pi to my wallet`.
3. **Locked balance** — total locked INK, the number of locked items and a `View details` action.

Locked INK lives in named buckets: `tip`, `translation_90d`, `story_deposit_90d`, `report_deposit_30d`, `appeal_100`, `stake_ink`, the translator application stake (`translator_pool`), evaluation seats (`review_stake`) and the session fund (`review_pool`). Each row shows its label, amount, unlock date and state.

Top-up takes an INK amount, shows the Pi conversion before confirmation and credits INK only after the Pi payment is verified. Withdrawal converts available INK to Pi at the fixed rate, charges a **0.01 Pi** network fee and sends to the linked wallet.

The ledger history has two filters: five source groups (all; unlock and 1% invite; tip and top-up/withdraw; deposit, evaluation and report; stake and 90-day holds) and eight states (all; available; locked 90 days; awaiting reconciliation top-up; returned after a violation; clawed back; completed; staked). Every row shows the transaction type, the INK amount with sign, the Pi conversion, the balance region affected, the timestamp and the transaction code. Tapping a row explains the calculation, the source of the real INK, the 90-day or 48-hour milestone and the current state. Amounts are floored to 0.01 INK. Author and translator earnings post directly into the 90-day locked balance and never reduce the available balance.

### 3.8 Profile and Settings

Profile shows identity, badges, certificates, reader settings, notification settings and account switching. Display names are unique across the platform: saving a taken name is rejected, case-insensitively.

The language card sits in Settings. It shows the current interface language, its native name, its English name and whether it is a full translation or an AI translation, and it offers `Choose language`.

**Language settings and the whitepaper are two separate blocks.** Directly below `My certificates` sits an `About the platform` block, above Settings, that holds the `Whitepaper` button; it is not part of the language card. It opens this document in the current interface language, with a notice that the English text is canonical. The button is present in all twelve pinned languages and never changes the interface language by itself.

Reader settings cover default background (light, sepia, dark), font size, line spacing, reading mode (vertical scroll or page by page) and the anti-copy watermark note. Notifications are controlled by a single **master switch** (`Turn on notifications`, on by default); when on, the Explore bell collects new-chapter releases, author-milestone notices, report and appeal outcomes, and INK balance movements, with an unread badge (capped at `9+`) and per-item read and delete. Linking an invite code is a one-time action: once linked, the input and the commission shortcuts are removed from Profile.

### 3.9 System Architecture

INKBAY is built from six services with narrow responsibilities.

- **Client.** A Godot 4.5 application (shipped in Summer Engine) provides every screen described above, plus offline reading of chapters already unlocked. The client never decides a balance; it renders server state.
- **Catalog and content API.** Serves works, chapter metadata, entitlements and chapter pages. Chapter bodies live in object storage behind a CDN; the API issues short-lived signed URLs bound to account and session.
- **Ledger service.** An append-only, double-entry ledger. Every operation is one transaction with an idempotency key, and the sum of entries is always zero. There is no endpoint that writes a balance directly.
- **Pi gateway.** Creates a per-account deposit reference, verifies incoming Pi against it, credits INK at 100 INK per Pi, queues withdrawals, deducts the 0.01 Pi fee and records the on-chain transaction id.
- **Review services.** The Translation Marketplace, the Review Center and the Report Center, each with its own deposits, deadlines, anonymity rules and audit trail.
- **Workers.** Timed jobs release 90-day revenue, release story escrow, open and settle 10-day evaluation sessions, run the 24-hour council shifts and the 48-hour vote funnel, expire the 72-hour appeal windows, activate pending queues when a language reaches its census, settle reconciliation debt and send notifications.

In the shipped demo build the client runs against a simulated store with the same rules; demo balances and on-chain events never involve real money. The hosted build replaces the simulated store with the services above without changing any rule in this document.

---

## 4. The Three Language Layers

Language is the most common source of confusion in a translated marketplace, so INKBAY separates it into three layers that never write to each other.

### 4.1 Layer 1 — Interface Language

The interface language is a property of the reader, not of the content. It is stored as `app_language`, defaults to `en`, and changes the moment the reader picks another language in Profile.

Twelve languages are pinned and translated in full: English, Vietnamese, Chinese, Japanese, Korean, Spanish, French, German, Portuguese, Russian, Indonesian and Thai. Any other language in the world catalog is offered through AI translation, behind an explicit warning that terminology may differ from the English text, with a one-tap route back to English and a per-key fallback to English when a string is missing.

The interface language changes navigation, buttons, explanations, help topics and this whitepaper. It changes nothing about the reader's native language, their certificates, the languages they may translate, or the language of any work.

### 4.2 Layer 2 — Certification Languages

Certification is a set of separate, directional credentials. Every exam is free, pays nothing, and waits out a cooldown rather than a fee after a failure.

**Native language certificate.** Proves that an account can read and write a language as a native. Twelve questions in three weighted groups, pass at 80, a minimum of 90 seconds, and a 72-hour retry cooldown. Passing unlocks the reviewer exam and the native reviewer badge for that language.

**Translator certificate.** Issued per ordered language pair — Chinese to Vietnamese is a different certificate from Vietnamese to Chinese. Thirteen questions in three groups (`NOVEL` craft ×5, `COMIC` craft ×5, policy ×3) weighted 35/35/30, pass at 80, and critical categories (wrong direction, identity, conflict of interest, minting) that fail the attempt regardless of total. States are `NOT_STARTED`, `PENDING_REVIEW` and `ACTIVE`; a pending review blocks a retake.

**Reviewer certificate.** Requires an active native language certificate for the same language first. Twelve questions in three groups weighted 30/40/30 — rubric rules, scoring practice, case verdicts — pass at 80, minimum 90 seconds, 72-hour cooldown. It unlocks the Review Center for that language only.

**Moderator certificate.** Twelve questions in three blocks — reporting rules and windows (×5, 35%), deposits and the 20/80 fund (×5, 35%), structured rubric grading of case files (×2, 30%) — inside a 45-minute limit, pass at 80 with critical questions honoured, minimum 90 seconds, and a 72-hour cooldown. **A moderator certificate covers exactly one language**, and that language is the only one in which the holder may ever see or vote a case. States are `NONE`, `ACTIVE` and `PENDING_REVIEW`, with suspension possible through rank rules.

No certificate is ever paid for in INK, and passing one never pays INK. Certificates gate responsibility; they are not rewards. The count of ACTIVE moderator certificates per language is also the census that decides whether that language's Report Center may open (section 3.6).

### 4.3 Layer 3 — Work Languages

Every work declares an **original language** at creation. That value is immutable after publication because chapter pricing, translation contracts, certificates and revenue splits all depend on it.

Every translation declares exactly one **target language** and becomes its own edition with its own chapters and its own entitlements. A work therefore has one original edition and zero or more translated editions, and readers choose which edition to read.

The reader interface shows the edition language on the story page and in the reader, and filters in Explore operate on edition language, not on the interface language.

### 4.4 Rules That Keep the Layers Apart

- Changing the interface language never changes the native language, a certificate, a translation pair or a work's language.
- A native certificate for language X does not authorize translating from X or into X; only the exact ordered pair does.
- A translator certificate does not authorize review; a native certificate plus a reviewer certificate does.
- A reviewer certificate does not authorize moderation; a moderator certificate does.
- A moderator certificate never grants access to cases in any language but its own, and language-pair certificates never count toward a census.
- A work's original language cannot be edited after publication, and a translation's target language cannot be edited after its first paid unlock.
- A translation cannot be sold without an active contract carrying a published split.

### 4.5 The Twelve Pinned Languages

| Code | Language | Layer 1 | Layer 2 | Layer 3 |
|---|---|---|---|---|
| `en` | English | Full interface translation | Native, translator, reviewer and moderator exams | Valid original and target language |
| `vi` | Vietnamese | Full interface translation | Native, translator, reviewer and moderator exams | Valid original and target language |
| `zh` | Chinese | Full interface translation | Native, translator, reviewer and moderator exams | Valid original and target language |
| `ja` | Japanese | Full interface translation | Native, translator, reviewer and moderator exams | Valid original and target language |
| `ko` | Korean | Full interface translation | Native, translator, reviewer and moderator exams | Valid original and target language |
| `es` | Spanish | Full interface translation | Native, translator, reviewer and moderator exams | Valid original and target language |
| `fr` | French | Full interface translation | Native, translator, reviewer and moderator exams | Valid original and target language |
| `de` | German | Full interface translation | Native, translator, reviewer and moderator exams | Valid original and target language |
| `pt` | Portuguese | Full interface translation | Native, translator, reviewer and moderator exams | Valid original and target language |
| `ru` | Russian | Full interface translation | Native, translator, reviewer and moderator exams | Valid original and target language |
| `id` | Indonesian | Full interface translation | Native, translator, reviewer and moderator exams | Valid original and target language |
| `th` | Thai | Full interface translation | Native, translator, reviewer and moderator exams | Valid original and target language |

---

## 5. The Economy: 100 INK = 1 Pi

### 5.1 One Unit, One Peg

INK is the unit of account inside INKBAY. Its only price is fixed: **100 INK = 1 Pi**, in both directions, with no spread and no floating rate. Every screen that shows INK also shows the Pi equivalent at that rate, so a reader always knows what a chapter costs in Pi.

There is no second currency. No premium credits, no platform token, no governance token, no points that convert into INK later. A single unit keeps pricing legible and makes the ledger auditable.

### 5.2 Creation and Destruction

INK has exactly two monetary operations.

**Minting on deposit.** A reader sends Pi to the settlement address with the account reference. When the Pi transfer is confirmed, the gateway records the Pi receipt in the reserve ledger, credits 100 INK per Pi to the reader's available balance and holds the received Pi in the settlement treasury.

**Burning on withdrawal.** A reader requests a withdrawal of available INK. The ledger debits the reader's balance and credits the withdrawal clearing account, the gateway sends Pi at 100 INK per Pi minus a **0.01 Pi** network fee, and the INK is destroyed when the transfer is confirmed. The fee is recorded in Pi, never in newly created INK.

Example: a reader deposits 5 Pi and receives 500 INK. Later the reader withdraws 500 INK and receives 4.99 Pi after the 0.01 Pi fee. The 500 INK no longer exists.

No other process creates INK. Not certificates, not referrals, not staking, not moderation rewards, not promotions, not refunds, not compensation. Everything that pays a participant moves INK that is already on the ledger.

### 5.3 Ledger and Rounding

The ledger is double-entry and append-only. Each transaction has an idempotency key, a type, a timestamp and a set of entries whose sum is zero. Retrying a request with the same key never produces a second transaction. There is no code path that updates a stored balance directly.

All monetary arithmetic uses fixed-point amounts with two decimals. Division is floored to **0.01 INK** at the pool level and at each individual share. The remainder is never discarded and never paid to the platform: it is posted to the **Reconciliation Surplus** account with a case code of the form `RCN-<case>` (evaluation sessions use `RCN-RV-*`). Every split therefore satisfies `sum(shares) + surplus = pool`, and every split reports `balanced = true`.

Three consequences follow. First, no participant can receive more than the pool contains. Second, the sum of all balances plus all pools plus all surplus accounts is constant between deposits and withdrawals. Third, any rounding difference is visible, named and auditable instead of disappearing.

### 5.4 Revenue Allocation: 90% / 1% / 9%

Every paid chapter unlock is divided by the same rule.

| Recipient | Share of unlock price | Notes |
|---|---|---|
| Creator side (author, and translator when the edition is translated) | **90%** | Original work: author receives all 90%. Translation: author and translator divide the 90% under the published contract. |
| Invite program | **1%** | Paid only when the buyer was invited and the unlock is a paid chapter unlock. Carved out of the platform fee. |
| Platform operations | **9%** | Infrastructure, payment settlement, review operations, support and reserves. |

The platform's gross fee is **10%**. The 1% invite commission is taken from that 10%, so the split is always 90 / 1 / 9 and never 90 / 1 / 10. When there is no inviter, the platform receives the full 10%; the creator still receives 90%.

The allocation is applied per unlock, not per month, not per author tier and not per campaign. A change to these percentages is a versioned change to this document and to the ledger's transaction types.

### 5.5 Translation Splits

A translated edition has the same 10% platform fee and the same 90% creator side. The creator 90% is divided by the contract the author published in the hiring post.

| Translator share | Author share | Platform operations | Invite program | Creator side total |
|---|---|---|---|---|
| 10% | 80% | 9% | 1% | 90% |
| 30% | 60% | 9% | 1% | 90% |
| 50% | 40% | 9% | 1% | 90% |
| 80% | 10% | 9% | 1% | 90% |

The platform's gross fee is always 10%: 9% to operations plus 1% to the invite program. When the buyer was not invited, the platform keeps the full 10% and the creator side still receives 90%.

The translator share is chosen in 1-point steps between 10% and 80%. It is editable until a translator is formally engaged and locked afterwards. If an edition has no contract or no published split, unlocking is blocked with `split_unset`; there is no implicit default.

Per-share flooring applies to the translator, the platform operations share and the invite commission, and the author receives the remainder so that all shares add up to the chapter price exactly. This is why the author's amount can be one cent higher than a naive percentage calculation.

### 5.6 Tips

A tip is paid from available INK and credited **100% to the recipient's available balance**. No platform fee, no invite commission, no 90-day lock and no refund obligation if the work is later found in violation. Tips are a direct transfer of existing INK between the reader and the creator side, recorded as a ledger transaction.

### 5.7 The 90-Day Revenue Hold

Unlock revenue is credited to the **90-day locked balance**, not to the available balance. The hold exists for one reason: a violation found inside the hold window can be reversed without chasing money the author has already withdrawn.

After 90 days without a confirmed violation, the revenue is released in full to the available balance. Locked revenue is still the author's money; it appears in total assets, is visible in the ledger and cannot be spent, staked or withdrawn until release.

The hold is per revenue item, not per account. Each chapter unlock produces its own dated entry, so releases happen continuously rather than in one annual event.

### 5.8 The Invite Program

An account may share an invite code. When an invitee unlocks a paid chapter with available INK, the inviter earns **1% of that unlock price**, taken from the platform fee. The commission is reviewed for **90 days** and is clawed back if the work is later confirmed in violation.

Every account holds exactly one personal invite code: **six characters**, always containing at least one uppercase letter, one lowercase letter and one digit, unique across the platform and case-sensitive. A collision regenerates the code before it is stored. The link is made once, in Profile, and the input is then hidden together with the commission shortcuts; a code can never be its own inviter, and no code ever creates INK.

The commission is limited to paid chapter unlocks. Tips, deposits, stakes, certificate fees (which are zero) and top-ups do not generate commission. The invite code is locked once set, and the invitee's unlock history and the accumulated commission are visible in Wallet → Earn INK.

### 5.9 Worked Examples

**Original work, 50 INK, invited reader.** Author 45.00 INK, platform 4.50 INK, inviter 0.50 INK. Author amount is locked for 90 days; inviter amount is reviewed for 90 days.

**Translated work, 50 INK, translator share 30%, invited reader.** Translator 15.00 INK, author 30.00 INK, platform 4.50 INK, inviter 0.50 INK. The platform total is 5.00 INK, which is the 10% gross fee.

**Rounding, 10.01 INK, translator share 33%.** Translator floor(10.01 × 0.33) = 3.30 INK; platform floor(10.01 × 0.10) = 1.00 INK; author 10.01 − 3.30 − 1.00 = 5.71 INK. The split is balanced and no surplus is created because the author absorbs the remainder.

**Deposit and withdrawal.** 5 Pi deposits to 500 INK. Withdrawing the full 500 INK returns 4.99 Pi after the 0.01 Pi fee. The reader's total assets fall to zero and the 500 INK is burned.

### 5.10 What INK Is Not

INK is a prepaid unit of account for content on INKBAY. It is not a security, not a share, not a claim on platform revenue, not a governance token and not an investment product. It pays no interest and no staking yield. Its Pi value is fixed by the product, while the market value of Pi itself is outside INKBAY's control. Holding INK exposes the holder to the same risks as holding Pi, plus the risk that the service is unavailable, restricted or discontinued in a jurisdiction.

INK moves between accounts only through documented flows: unlock, tip, deposit, withdrawal, escrow, refund, split, appeal, evaluation pool and stake. There is no free-form peer-to-peer transfer.

---

## 6. Deposits, Moderation, Reviews and the 90-Day Clawback

### 6.1 Story Escrow: 1,000 INK for 90 Days

Publishing a story locks **1,000 INK** from the author's available balance for **90 days**. The escrow is not a fee. If no violation is confirmed, it returns in full to the available balance at the end of the period.

The escrow is per work, not per account. Publishing a second work locks a second 1,000 INK. The lock is visible in the wallet as a `story_deposit_90d` item with its creation date, unlock date and state.

If the work is confirmed in violation, the escrow is forfeited immediately — the 90-day term does not have to finish — and becomes the pool described in section 6.6. If the author appeals and loses, the 100 INK appeal deposit joins the same pool.

### 6.2 Translation Application Deposit: 200 INK and a 30-Day Queue

Applying to translate a work requires an `ACTIVE` translator certificate for the exact ordered pair and a **200 INK** deposit. The deposit is held in escrow while the application waits.

The queue lasts **30 days**. Leaving the queue or letting it expire refunds the full 200 INK (the interface marks the slot `Expired · 200 INK refunded`). Once the author opens an evaluation session, the 200 INK becomes the base of the session pool and is not returned to the applicant; it is the cost of having the work evaluated by certified reviewers.

Selecting a translator commits exactly the 200 INK already held; the author pays nothing extra at selection. A candidate who has waited more than 30 days leaves a marker on the work so the author can open a fresh hiring post.

### 6.3 Evaluation Sessions: the (200 + 2N) Pool

A session seats up to twelve native reviewers for the sample language; each seated reviewer locks **2 INK**. The session runs **10 days** from seating. A review is valid only if all four criteria (fidelity, naturalness, address & tone, no machine translation) are scored 1–5, the reviewer's decision matches the decision implied by the consensus median, the composite score is within 1.25 of that median, the comment is at least 20 characters, and the reviewer is authenticated with a trust score of at least 70 and cooperated fully.

At settlement the pool is **200 + 2N INK** (N seated reviewers) and is distributed among valid reviewers weighted by reviewer tier — **Tier 1 at 1,000‰, Tier 2 at 1,500‰** (Tier 2 requires trust score ≥ 90). Five Tier-1 reviewers on a 200 INK base therefore earn about 40 INK each. Reviewers whose submissions are skipped or invalid lose their 2 INK into the pool; seated reviewers who never submit also forfeit. Shares are floored to the cent and the remainder goes to reconciliation surplus `RCN-RV-*`, keeping `paid + remainder = pool`.

The author receives only aggregate numbers — per-criterion medians, consensus decision, valid-review count — never the comment text.

### 6.4 Reader Reports: 20 INK, Five Readers, and the Census Gate

A reader report against an original work costs a **20 INK** deposit and names one of four reason groups: content-policy violation, copyright / unauthorized copying (original creations), falsified source / impersonation (claimed web2 sources), or `Other`, where the reporter writes the reason themselves in at least 8 characters. All `Other` reports on one work merge into a single case; the free text is preserved per reporter inside it.

A single report does not open a case. Two gates must both be satisfied:

1. **Threshold.** **Five distinct readers** must report the same work within **30 days** of the case's window opening. Below five when the window closes, every deposit is refunded in full and the case expires.
2. **Census.** The case language must have **at least 20 ACTIVE single-language moderator certificates**. If it does not, the case sits in the **pending queue**: no deposits are collected, nothing is applied to the work, and there is no maximum wait. When the census is met the center activates — on the next submission, roster change, certification change or scheduled sweep — every queued reporter's window starts at once, and 20 INK deposits are locked then. A reporter whose balance is short has **14 days** to top up; a slot that still cannot fund is voided and removed from the five-reader count.

Once both gates pass, the case enters the blind council.

### 6.5 The Blind Council

A case is decided by a council assembled blindly from the certified pool for its language — seat composition and identities are hidden from voters — and sized by the pool's rank tiers:

| Rule | Value |
|---|---|
| Seats | floor(40% of Tier 1) + floor(30% of Tier 2) + floor(10% of Tier 3) |
| Fallback | floor(60% of Tier 1) when no Tier 2 or Tier 3 moderators exist |
| Flooring | always strict — a thin pool may seat fewer than expected, never padded |
| Seat source | the rank-tier promotion ladder in section 8.5, not the certificate exam score |
| Shift | each seat must vote within **24 hours** ("My shift") |
| Late seat | the case is reassigned, up to **3 reassignments per case** |
| No-show penalty | the missed seat is suspended **7 days** per offence, cumulative cap **30 days** |

A case may conclude early when **100% of seated votes are in**; a fallback conclusion needs at least **2/3 of seats participating** and at least **60% of cast votes valid**. Otherwise the funnel rule applies: **at least 10 valid votes within 48 hours**, one automatic **48-hour extension** when votes are missing, keeping votes already cast.

| Outcome | Rule |
|---|---|
| Verdict | Using valid votes' weights, violation requires ≥90% for violation; no violation requires ≥90% for clean. Either side can close early when it reaches the threshold. |
| Below 10 votes after extension | the case is removed; all reporter deposits and all moderator stakes refund in full; nothing is applied to the work. |
| Council cannot conclude after 3 reassignments | the case is suspended with deposits refunded; it may be re-reported after 30 days. |
| Neither side reaches 90% | Once L1 quorum is met, open exactly one independent review without an appeal deposit. |
| Independent review remains unclear or misses quorum | close neutrally: refund reporter and moderator deposits, make no penalty split or accuracy scoring, and keep the work active. Re-report only after 30 days with new evidence; automatic checks detect only text duplicates after case/whitespace normalization. |
| Weighted tie | tier rank never breaks the tie; use the independent review and close neutrally if it still misses the threshold. |

Moderators vote only in their certified language, never on a case they reported, and always under an anonymous code. A vote locks exactly **5 INK**; the stake is returned if the vote matches the final verdict and forfeited otherwise.

When a case concludes `NO_VIOLATION`, reporter deposits and losing moderator stakes are forfeited; the entire amount is shared among moderators whose votes matched the verdict, weighted by tier. After settlement completes, the case is removed from the Report Center and the reporter's list, while its anonymous audit record is retained internally. The reporter may open a fresh case for the same work. Every moderation vote locks exactly **5 INK**.

### 6.6 The Violation Split: 20% / 80%

When a violation is confirmed, the pool is the sum of what the losing side actually forfeited:

- the forfeited **1,000 INK** story escrow (taken even if the 90-day term has not finished);
- the **100 INK** appeal deposit, if an appeal was filed and lost;
- **20 INK** from every reporter whose submission was on the wrong side of the verdict;
- **5 INK** from every moderator whose vote was on the wrong side.

From that pool:

- **20%** goes to the readers whose reports were correct, shared equally; each also receives their own **20 INK** deposit back.
- **80%** goes to the moderators whose votes matched the verdict, weighted by their rank tier — **Tier 1 = 1,000‰, Tier 2 = 1,250‰, Tier 3 = 1,500‰**; each also receives their **5 INK** stake back.

Shares are computed in whole cents with floor division; the remainder is posted to the reconciliation surplus with a case code such as `RCN-<case>`, so `paid + surplus = pool` and no reward is ever minted. If the appeal succeeds instead (`CLEAN`), nothing of the author's money is taken: **100%** of reporter deposits and losing-stake totals flow to the correct votes with the same tier weights. Readers who paid for the work are refunded separately under section 6.8 — in full inside the 90-day hold, proportionally afterwards; their refund is not taken from the 20% reporter share.

**Worked example.** Pool = 1,000 + 100 = 1,100 INK. Five correct reporters share 220 INK, or 44.00 INK each, plus their 20 INK deposits. Six correct moderators — three Tier 1, two Tier 2, one Tier 3 — share 880 INK with weights 3,000 + 2,500 + 1,500 = 7,000‰-units. One weight unit is 125.714…, so Tier 1 receives 125.71 INK, Tier 2 157.14 INK and Tier 3 188.57 INK. The distributed total is 879.98 INK and 0.02 INK is recorded as reconciliation surplus.

### 6.7 Appeals: 100 INK and 72 Hours

When Level 1 accepts a violation, the author receives the full case file and may appeal within **72 hours** by depositing **100 INK**. Filing no appeal inside the window confirms the violation and settles the fund.

An appeal is routed to a panel that did not vote on the original case — higher-tier reviewers where the language has them, otherwise a randomly drawn panel of certified moderators who abstained. Winning the appeal refunds the 100 INK and reverses the violation; the case settles as `CLEAN` under section 6.6. Losing it forfeits the 100 INK into the split pool and confirms the original outcome.

The author's appeal panel may decide only with at least `ceil(2/3 × original seats)` valid votes, and valid votes must make up at least 60% of all submitted votes. If the deadline expires without quorum, that existing appeal flow stays open and can try up to three reviewer replacements.

The independent review after an inconclusive Level-1 result is separate: it uses the same quorum requirement, but gets only its one assigned round and does not repeatedly extend or reassign seats. Either verdict still requires ≥90% of weighted valid votes. Missing quorum by the deadline, or neither side reaching 90%, closes the case neutrally as described above, with all case-related deposits refunded.

The author can see the acceptance or rejection path and the final conclusion in the work's appeal record. Reporting readers can see that an appeal was filed, its routing stage and the final result.

Evidence and appeal text are visible only to the author, the translator directly involved in a translation case, and moderators authorized for that case; individual reports are restricted to the author and authorized moderators. Other viewers see status and high-level progress only.

### 6.8 The 90-Day Clawback

The 90-day hold on unlock revenue exists so that a violation can be reversed without chasing withdrawn money.

**Violation found within 90 days.** The release is cancelled, the relevant revenue is clawed back, and every reader who paid for the affected edition is refunded the exact INK they paid into their available balance, recorded as `TRANSLATION_CLAWED_BACK`. The author's remaining locked revenue is used first; if it is insufficient, the recovery order in section 6.9 applies.

**Violation found after 90 days.** The content is removed immediately. Refunds are paid from the funds actually recovered for that edition, `S`, proportionally to what each reader paid, `Rᵢ`, against the total paid by all readers of that edition, `T`: `floor(S × Rᵢ / T)`, floored to 0.01 INK. Any shortfall is recorded as a debt against the violating account with the state `awaiting reconciliation top-up`, and is paid automatically as further INK is recovered from that account. The debt is visible to affected readers in the wallet's reconciliation block.

No reader is ever paid in newly created INK. If the recovered pool cannot cover every refund today, the remainder is a named, tracked obligation rather than a promise.

### 6.9 Recovery Order and Reconciliation Debt

When an author's 1,000 INK escrow, refunds or penalties must be collected, INKBAY takes value in a fixed order:

1. The account's available balance.
2. Revenue still locked in the 90-day hold.
3. A reconciliation debt recorded against the account.
4. The operations reserve, only for the portion that the first three cannot cover.

Reconciliation debt is not forgiveness and not new money: it is an obligation settled from future earnings. Every entry carries the case code, the amount, the reason and the state. The wallet shows the outstanding total in the `Awaiting reconciliation top-up` block.

### 6.10 Conflicts of Interest and Anti-Collusion

- An account holding an Author or Translator badge cannot moderate or review cases; existing ranks pause automatically while a conflicting role is active.
- An author cannot report, moderate, review or stake their own work.
- A translator under contract for a work cannot moderate or stake that work.
- A reporter cannot vote on the case they reported.
- Moderators and reviewers appear only as anonymous codes; the full report roster is visible to certified moderators as `Anonymous #N` entries only — reporter account identities are never rendered in it.
- Deposits make collusion expensive: a wrong vote loses real INK, and a confirmed violation redistributes the loser's stake to the correct participants.
- Roles always follow the signed-in account, never a simulated view inside a chat or preview screen.

---

## 7. Staking INK, Boost Score and NFTs

### 7.1 Purpose

Staking is a discovery signal. A reader who believes a work deserves attention can lock INK behind it for a chosen term, and the work's Boost Score rises. Staking is not an investment contract: it pays no interest, no dividend and no share of revenue, and it never creates INK.

### 7.2 Mechanics

Staked INK moves from the available balance into the `stake_ink` bucket with a maturity date. Terms run from 1 to 180 days. At maturity the principal returns **100%** to the available balance. Early withdrawal is not offered; the term is the commitment.

Stake eligibility follows the signed-in account. Authors cannot stake on their own works, and contracted translators cannot stake on works they translate. When an author opens their own story page, the stake action is disabled with the explanation that self-staking is excluded to keep the Stake leaderboard honest; a translator sees the equivalent notice.

### 7.3 Term Multipliers

| Term | Multiplier |
|---|---|
| Less than 60 days | 1.0× |
| 60 to 89 days | 1.5× |
| 90 to 179 days | 2.0× |
| 180 days or more | 3.0× |

### 7.4 Boost Score

`Boost Score = staked INK × term multiplier`. The score is a ranking input only. It is not a balance, not a token, not transferable and not redeemable. Explore surfaces a `Top Stake` block and a full stake leaderboard, where each row shows rank, staked INK, multiplier, Boost Score and reading activity, so a large stake cannot quietly outrank a genuinely read work without the numbers being visible.

Example: 5,000 INK staked for 120 days produces 5,000 × 2.0 = 10,000 Boost Score and returns 5,000 INK at maturity.

### 7.5 Rules That Keep Staking Honest

- Only available INK can be staked; locked revenue, escrow and deposits cannot.
- The same INK cannot back two works at once.
- Staking does not grant reading rights, moderation power or translation rights.
- A violation verdict does not confiscate stake, because stake is not a guarantee of quality; it only stops counting toward the leaderboard if the work is removed.
- Boost Score decays to zero at maturity, when the principal is returned.

### 7.6 NFT Status

NFTs are shown in the product as a status card marked **In development**. There is no mint action, no buy action, no sell action and no INK issuance attached to NFTs today.

The intended design, which is not yet live, is that a work's Boost Score progress unlocks the right to purchase an NFT of that work. The purchase would be settled in INK, would not mint INK, would not promise revenue, resale value or profit, and would be optional. Any future implementation will be published as a new version of this document before it is enabled, with its contract, custody and jurisdictional analysis.

---

## 8. Roles, Badges and Certificates

### 8.1 Reader

A reader needs no certificate. The reader badge records chapters read and the current reading streak, and it unlocks from the account's own reading history. Reading is free where the author set the price to zero, and paid chapters require an entitlement bought with available INK.

### 8.2 Author

The author badge records how many works are published and how much escrow is currently held, at 1,000 INK per work. Publishing requires a valid Pi-linked account, a completed work record and the escrow. Authors manage their own works and the translations of their own works, and they may appeal a confirmed violation once per case.

### 8.3 Translator

The translator badge records the number of language pairs with an `ACTIVE` certificate. A translator may apply only to pairs they are certified for, may not apply to their own work, and may not translate a work they are already contracted for into a second language without a separate contract.

### 8.4 Reviewer

Reviewing candidate translations requires three things at once: an active **native language certificate** for the language being evaluated, an active **reviewer certificate** for that language, and reviewer standing (trust score ≥ 70; Tier 2 pay weighting needs ≥ 90). Reviewers never see the candidate's identity, and authors never see the reviewers' comments.

### 8.5 Moderator

A moderator holds a certificate in **exactly one language** and can only ever see cases in it. Moderation is shift work: cases arrive through the blind council, each seat carries a 24-hour deadline, and a moderator's **rank tier** — Tier 1 Apprentice, Tier 2 Trusted, Tier 3 Elite — is earned from the decision record, not from the exam score.

| Rule | Value |
|---|---|
| Rolling window | the last 15 decided cases |
| Tier 1 → Tier 2 | ≥ 15 cases, ≥ 80% agreement with final verdicts, ≥ 80% rolling accuracy, ≥ 90% on-time votes |
| Tier 2 → Tier 3 | ≥ 35 total cases with ≥ 15 decided at Tier 2, ≥ 88% agreement, ≥ 86% rolling accuracy, ≥ 95% on-time votes |
| Demotion from Tier 3 | rolling accuracy below 82% or overall agreement below 84% (minimum 10 cases at tier) |
| Demotion from Tier 2 | rolling accuracy below 75% or overall agreement below 76% (minimum 10 cases at tier) |
| Re-challenge after demotion | 7 days |
| Quiet periods | 14 days after a rule violation, 30 days after a demotion, before re-promotion |
| Auto-pause | 24 hours when shift deadlines are repeatedly missed |

Tier weights (1,000 / 1,250 / 1,500‰) size the reward split in section 6.6 and the council composition in section 6.5. Conflicts of interest pause ranks automatically: holding an Author or Translator badge locks moderation duties until the role is cleared.

### 8.6 Exam Parameters

| Credential | Structure | Pass | Special rules |
|---|---|---|---|
| Native language | 12 questions / 3 weighted groups | 80 | minimum 90 s; 72 h retry cooldown; unlocks the reviewer exam |
| Translator (per ordered pair) | 13 questions: NOVEL ×5, COMIC ×5, policy ×3; weights 35/35/30; 7/7/10 points | 80 | critical categories (direction, identity, conflict of interest, minting) fail regardless of total; states `NOT_STARTED`, `PENDING_REVIEW`, `ACTIVE` |
| Reviewer | 12 questions: 3/5/4; weights 30/40/30 | 80 | requires the native certificate for the same language; minimum 90 s; 72 h cooldown |
| Moderator | 12 questions: rules ×5, economy ×5, rubric ×2; weights 35/35/30; 7/7/15 points; 45-minute limit | 80 | critical questions honoured; minimum 90 s; 72 h cooldown; **one language per certificate**; census for the language gate |

Every exam is free. No exam pays INK, and no exam can be bought. A failed attempt waits for its cooldown rather than for a payment.

### 8.7 Badge and Role Separation

Badges describe activity; certificates describe verified skill; tiers describe review reliability. They are three different systems and none of them can be purchased. Holding an Author badge does not make an account a moderator, holding Tier 3 moderation rank does not make it a reviewer, and holding a translator certificate does not authorize review.

---

## 9. Roadmap

The roadmap is written as verifiable stages rather than feature lists. Each stage names what must be true before the next one starts.

### Stage 0 — Foundation (complete in the demo client)

Content model for `NOVEL` and `COMIC`; chapter pricing; wallet with available and locked regions; double-entry ledger with idempotency keys; fixed 100 INK = 1 Pi conversion; twelve-language interface; profile, settings and this whitepaper.

**Done when:** every balance change is a balanced ledger transaction, retries never duplicate a transaction, and no screen can be made to display a balance the ledger does not contain.

### Stage 1 — Reading (complete in the demo client)

Explore, search, filters, story pages, chapter reader, library, reading progress, font and layout settings, watermarking and copy suppression, translation editions with their own entitlements.

**Done when:** a reader can move from Explore to a paid chapter, unlock it, read it offline after unlocking, and see the same progress on a second device.

### Stage 2 — Economy (complete in the demo client, pending hosted settlement)

Story escrow, translation application deposits, 90-day revenue hold, 90 / 1 / 9 allocation, translation splits, tips, invite commission, appeal deposit, evaluation pools and violation split.

**Done when:** a simulated year of unlocks, refunds, clawbacks, splits and rounding produces a ledger that balances to the cent against an independent reconciliation file.

### Stage 3 — Review and Trust (largely complete in the demo client)

Report Center with the 20-moderator census gate, pending queue, blind council with 24-hour shifts and the 48-hour vote funnel, tier-weighted settlement, appeals, the translation-report flow with the 72-hour translator response step, the Review Center with 10-day anonymous sessions, the moderator rank ladder, author warning and contract termination, and an audit log for every privileged action.

**Done when:** a complete violation case — report, census activation, quorum, votes, verdict, appeal, refund, split and reconciliation — can be run end to end in the interface and reconstructed from the audit log alone.

### Stage 4 — Public V1 (hosted)

Real Pi settlement with verified deposits and queued withdrawals, KYC for withdrawal, hosted API and content storage, CDN delivery with signed links, push notifications, operational dashboards, backup and point-in-time recovery, published terms and privacy policy, jurisdictional review of the INK model.

**Done when:** a reader can deposit Pi, unlock a chapter, read it, and an author can withdraw released revenue, with every step reconciling against the Pi treasury and the bank or exchange statement.

### Stage 5 — Scale

Search service separation, read replicas, edge caching for popular chapters, partition of access logs, batch payouts, expanded language QA, moderation staffing per language (the census gate makes under-staffed languages visible by design), and the NFT programme only if the legal and product review in section 7.6 is complete.

**Done when:** the platform holds its latency and reconciliation targets under sustained load, in every pinned language, without adding a single new issuance path for INK.

---

## 10. Security, Compliance and Risk

### 10.1 Ledger Integrity

Balances are derived from an append-only ledger, never stored as a mutable number. Every operation carries an idempotency key, and the database rejects any transaction whose entries do not sum to zero. Withdrawals are queued, signed and reconciled against the Pi treasury. Daily reconciliation compares ledger totals, treasury totals and gateway statements; a break pages an operator and freezes withdrawals until resolved.

### 10.2 Pi Custody and Settlement

Deposits require a confirmed on-chain transfer matching the account reference. Withdrawals require a verified destination, a signed request and, above a threshold, a second approval. The 0.01 Pi fee covers network cost and is recorded in Pi. INKBAY does not lend, rehypothecate or invest customer Pi; the treasury holds it to back outstanding INK one-to-one at the fixed rate.

### 10.3 Content Protection

Chapters are delivered page by page through short-lived signed links bound to the reader's account and session. Copy suppression, per-session watermarks and access logs support forensic tracing of leaked copies. Entitlements are checked server-side for every page, so hiding a client control never grants access.

### 10.4 Moderation Integrity

Moderator and reviewer identities are masked; even the moderator-facing report roster exposes `Anonymous #N` labels only. Councils are blind: composition is hidden while votes are open, and seats are reassigned automatically when shifts are missed. Deposits make false voting costly. Authors, translators and reporters are excluded from cases where they have an interest. Every verdict, vote, extension, reassessment, removal and appeal is written to an audit log that cannot be edited by the people it describes.

### 10.5 Economic Risks

- **Peg risk.** The 100 INK = 1 Pi peg is a product rule, not a market price. If Pi itself loses value, INK loses the same value.
- **Liquidity risk.** Withdrawals depend on the treasury and on Pi network conditions. Queues can lengthen during congestion.
- **Refund shortfall.** A late violation can exceed the funds still recoverable. The shortfall becomes tracked debt, not instant money.
- **Concentration.** A small number of large stakers can dominate the Boost leaderboard; the leaderboard therefore publishes raw stake and reading activity beside the score.
- **Demand risk.** If readers do not unlock chapters, creators earn nothing. There is no subsidy that hides this.
- **Census risk.** A language with fewer than 20 certified moderators accumulates pending cases instead of deciding them. Backlog is visible by design; recruitment is the only lever.

### 10.6 Language and AI Risks

AI translation of the interface can mistranslate terminology, which is why the twelve pinned languages are fully translated, AI languages carry a warning, missing keys fall back to English, and this whitepaper states that the English text governs. Machine translation of content is explicitly penalised in translator and reviewer scoring; it is not a substitute for a certified translator.

### 10.7 Regulatory and Platform Risk

The INK model may be treated differently across jurisdictions, and Pi itself is subject to its own regulatory position. INKBAY therefore: keeps INK non-transferable outside documented flows, pays no yield, sells no token, publishes no profit expectation, requires KYC for withdrawal, keeps records for audit, and reviews each market before launch. Mobile distribution may require in-app purchase rules that differ from direct Pi settlement; channel pricing will be published separately where required.

### 10.8 Operational Risk

Content delivery, payment webhooks and timed jobs are single points of failure if unmonitored. INKBAY monitors p95 latency, webhook failure rate, job lag and reconciliation breaks; runs backups with point-in-time recovery; and rehearses restoring service from backup. A delayed release job never changes an amount, only its timing.

### 10.9 What INKBAY Does Not Promise

INKBAY does not promise that INK will appreciate, that Pi will hold its value, that a work will earn, that a translation will be selected, that an appeal will succeed or that an NFT will have resale value. It promises only the published rules: a fixed rate, a balanced ledger, refundable deposits where stated, forfeitable deposits where stated, and deadlines that are enforced.

---

## 11. Parameter Appendix

| Parameter | Value |
|---|---|
| Peg | 100 INK = 1 Pi |
| Withdrawal fee | 0.01 Pi |
| Rounding | Floor to 0.01 INK; remainder to Reconciliation Surplus (`RCN-*`) |
| Creator share of unlock | 90% |
| Invite commission | 1% of unlock price, from the platform fee, 90-day review |
| Platform share | 9% net, 10% gross |
| Translator share range | 10%–80% in 1-point steps, locked after engagement |
| Tip | 100% to recipient, available immediately |
| Revenue hold | 90 days |
| Story escrow | 1,000 INK per work, 90 days, forfeited on violation even mid-term |
| Translation application deposit | 200 INK, queue 30 days, refundable until a session opens |
| Evaluation review deposit | 2 INK per seated reviewer |
| Evaluation pool | 200 + 2N INK for N seated reviewers |
| Evaluation session | 10 days, anonymous, up to 12 reviewers |
| Evaluation criteria | Fidelity, naturalness, address & tone, no machine translation (1–5 each, equal weight) |
| Evaluation comment | At least 20 characters |
| Consensus deviation | 1.25 points from the median voids a review |
| Reviewer trust floor | 70 to vote; 90 for Tier-2 weighting |
| Evaluation tier weights | 1,000‰ / 1,500‰ |
| Report center census | ≥ 20 ACTIVE single-language moderator certificates per language |
| Pending queue | no deposit held, no expiry, 14-day top-up grace at activation |
| Reader report deposit | 20 INK |
| Report reasons | Content policy; copyright (original works); falsified source (web2-sourced works); Other with ≥ 8 self-written characters |
| Reports to open a case | 5 distinct readers in 30 days (after activation) |
| Moderator vote stake | 5 INK |
| Council seats | floor(40% / 30% / 10% by rank tier); fallback floor(60% of Tier 1) |
| Council shift | 24 h per seat, up to 3 reassignments, 7-day suspension per no-show (cap 30 days) |
| Early conclusion | 100% of seated votes; fallback ≥ 2/3 seats and ≥ 60% valid |
| Vote funnel | ≥ 10 valid votes in 48 h, one 48 h extension, below that the case is removed with full refunds |
| Council deadlock | suspended, deposits refunded, re-reportable after 30 days |
| Tie | resolves as `NO_VIOLATION` |
| Moderator tier weights | 1,000 / 1,250 / 1,500‰ (rank-based) |
| Violation split | 20% correct reporters, 80% correct moderators, from escrow + appeal + losing deposits + losing stakes |
| Appeal won | 100% of reporter deposits and losing stakes to correct votes |
| Appeal deposit and window | 100 INK, 72 hours |
| Translation report | no reader deposit; translator response 72 h; author action: warn or terminate |
| Stake multipliers | 1.0× / 1.5× / 2.0× / 3.0× at 60 / 90 / 180 days; terms 1–180 days |
| Boost Score | Staked INK × multiplier |
| Moderator certificate | one language per certificate; 12 questions; 72 h cooldown |
| Interface languages | 12 pinned, others AI-translated with English fallback |
| Content formats | `NOVEL`, `COMIC`; no audio |

---

## 12. Glossary

**INK** — the unit of account inside INKBAY, fixed at 100 INK per Pi, created only by deposit and destroyed only by withdrawal.

**Pi** — the external currency used to fund INK deposits and to receive withdrawals.

**Novel** — a text-format work made of ordered text blocks.

**Comic** — an illustrated work made of ordered page images with optional text overlays.

**Edition** — one language version of a work. The original edition and each translated edition have separate chapters, prices and entitlements.

**Entitlement** — the recorded right of an account to read a specific chapter of a specific edition.

**Escrow** — INK held by the system on behalf of a participant for a defined period and condition, such as the 1,000 INK story escrow or the 200 INK translation deposit.

**Bucket** — a named region of the locked balance, such as `translation_90d`, `story_deposit_90d`, `review_stake` or `stake_ink`.

**Census** — the count of ACTIVE single-language moderator certificates for a language; 20 is the gate at which that language's Report Center may open cases.

**Pending queue** — the holding stage for valid reports in a language below census: no deposits collected, no expiry, activated by the next qualifying event.

**Blind council** — the moderator panel for one case, seated by rank tier without revealing composition, each seat bound to a 24-hour shift.

**Shift ("My shift")** — a council seat's 24-hour voting window; missing one reassigns the seat and suspends it for future scheduling.

**Split** — the published division of a translated edition's creator share between author and translator.

**`split_unset`** — the state that blocks unlocking when a translated edition has no contract with a published split.

**Clawback** — the reversal of a released or locked payment after a confirmed violation, including proportional refunds when the hold has already expired.

**Reconciliation Surplus** — the account that receives floored remainders, tagged with an `RCN-` case code (`RCN-RV-` for evaluation sessions).

**Rank tier** — a moderator's reliability level (Apprentice, Trusted, Elite) earned from shift accuracy and punctuality; it sizes council seats and reward weights.

**Reviewer tier** — the equivalent level in hiring evaluation sessions, derived from trust score; it weights the (200 + 2N) payout.

**Boost Score** — staked INK multiplied by the term multiplier; a ranking signal only.

**Native reviewer** — an account holding a native-language certificate plus a reviewer certificate for the same language.

**Pinned language** — one of the twelve fully translated interface languages: `en`, `vi`, `zh`, `ja`, `ko`, `es`, `fr`, `de`, `pt`, `ru`, `id`, `th`.

---

*This document is version 2.0. Every change to a rate, deposit, deadline, threshold or allocation is published as a new version, with the effective date and the ledger transaction types it affects.*
