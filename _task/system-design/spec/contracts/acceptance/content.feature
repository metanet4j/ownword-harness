# 2026-12-18 superseded：Review 快照、Journal/恢复、OUTCOME_UNKNOWN、同 TxID 重试等场景由 ADR-Review无快照-20261218-170000 取代，待按新规则重写；本文件其余领域断言继续有效。
# Sources: 核心认知-Content.md §6.1/§7.4/§7.5/§8/§9.3/§10.3/§11（第 7–12 项，ACC-07～ACC-12）/§12; 核心认知-共有.md §4（不变量 23）/§5.4/§5.5/§6.3/§10.8; Identity 核心认知 §6.6; Content 领域设计 §3/§6/§7; Content 读取与投影实现设计 §5.1.3/§5.1.4/§5.3.5/§5.3.6/§5.3.9/§6.2
# Review: needs-review. 15 design-level scenarios; all are assertions, not executable BDD tests. Implementation landed in backend component b9aa262 and frontend 0506ad2 (after 532b43a/7fb08e5); backend unit/contract tests, a 61/61 frontend real-API run and an 11-batch E2E run (81/81, iteration-tests-java cd756e9 and iteration-tests-python 34583e4) cover parts of these assertions. The parallel-conflict, sync-failure and cancel browser scenarios remain unconstructed; real mainnet confirmation, OpenAPI persistence and third-party protocol interop are not verified. No scenario file is marked as passed. The 2026-12-03 ruling fixes one version line per article; TxID remains globally idempotent. The 2026-12-18 ADR requires wallet broadcast plus sync 200 for published acceptance; Review snapshots, Journal recovery and same-TxID retry are superseded. The 2026-12-18 ADR supersedes Review snapshots, Journal recovery and same-TxID retry; rewrite those scenarios before execution. Content is outside the v0.1.0 Identity-only target.
# Implementation evidence (not scenario results): backend metanet4j-component b9aa262 (ownword 202/0/0/1, Checkstyle 0, read-ok golden re-recorded for local proof; E2E run 20261204-2005-content-revision-final 81/81 with jar sha256 6f0a956d...); frontend ownword-web 0506ad2 (test-gate 61/61, final browser screenshots from an isolated test wallet, no mainnet claim). E2E covers CT-09/10/11/12/13/15 and RD-11; different-author concurrent 201+409 is not stably constructed.
# Tag classes and release conditions:
# - @requires-revision-protocol: only ACC-09. It can be verified only against the third-party public Revision protocol (target protocol, field mapping, parser and test vectors tracked by 核心认知-Content §12); verification runs after the migration closes and is not a current release blocker.
# - @requires-legacy-revision-exception: ACC-10, ACC-11, the legacy-field scenario, the incomplete-history scenario and both historical-parallel scenarios. They may be executed while the registered temporary exception in 核心认知-Content §7.5 and 共有核心认知 §5.5 is in force, using only the three existing ownword.* fields; the exception adds no field and expires when the public revision protocol migration closes.
# - @requires-wallet-broadcast: ACC-07 and ACC-08 scenarios need a controlled wallet broadcast outcome; no indexer, pending confirmation or third-party chain evidence is required.
# - @requires-chain-link: the external chain-link scenario asserts only the fixed Bitails URL and new-tab behavior; it makes no third-party API request.
@content @v0_2_0 @draft
Feature: Content publication, revision and public reading remain verifiable

  @ACC-07 @requires-wallet-broadcast
  Scenario: Wallet rejection keeps the draft unchanged and cancels this publication attempt
    Given a connected identity "BAP_A" has a saved markdown draft titled "Hello"
    And the review snapshot freezes author "BAP_A" and the draft body
    When the user confirms publication and the wallet rejects the request before any transaction is submitted
    Then the content status is CANCELLED and the interface shows "签名已取消"
    And the draft body, media type and author remain unchanged
    And no transaction id is recorded for the cancelled attempt
    And opening the same draft again sets the content status to DRAFT and the interface offers the Review entry again
    And the same draft can enter PUBLISHING again as a new attempt

  @ACC-08 @requires-wallet-broadcast
  Scenario: Wallet broadcast success is shown as published before OwnWord sync completes
    Given a signed content transaction "TX1" has a wallet broadcast receipt with status accepted
    And no content row exists locally before OwnWord sync
    When the wallet returns the accepted receipt and the interface shows the publication result
    Then the product status is PUBLISHED
    And the interface shows "已发布" without waiting for indexer, pending confirmation or a network-acceptance flag
    And proof and confirmation fields are read from the local snapshot
    And any missing proof or confirmation field is shown as "-" or omitted
    And the interface does not claim MINED and does not display a confirmation count

  @ACC-08 @requires-wallet-broadcast
  Scenario: OwnWord verification and write make the published content locally readable
    Given a signed content transaction "TX1" has a wallet broadcast receipt with status accepted
    And the accepted receipt has made the product status PUBLISHED
    When OwnWord verifies the AIP signature and author attribution and writes the content row
    Then the sync request returns 200 or 201 applied
    And reading "TX1" returns the locally written content
    And the publication acceptance is met by wallet broadcast success, OwnWord write success and local readability

  @ACC-08 @requires-wallet-broadcast
  Scenario: OwnWord sync failure keeps the published state and retries the same transaction
    Given a signed content transaction "TX1" has a wallet broadcast receipt with status accepted
    And the OwnWord sync request for "TX1" fails with a network, 5xx or timeout error
    When the user opens the publication result
    Then the product status remains PUBLISHED
    And the interface shows "已发布，同步失败可重试"
    And the retry uses the same transaction id "TX1" and does not broadcast a new transaction
    And no content row is claimed to exist until OwnWord writes it

  @ACC-08 @requires-chain-link
  Scenario: Viewing the chain transaction opens the fixed Bitails link in a new tab
    Given published content "TX1" is readable
    When the user chooses "查看链上交易"
    Then the interface opens "https://bitails.io/tx/TX1" in a new browser tab
    And no third-party API request is made by OwnWord
    And no third-party response is written back to OwnWord data or state

  @ACC-12
  Scenario: Replaying the same transaction id does not create a second content record
    Given content transaction "TX1" by "BAP_A" has been synchronized once
    When the same transaction id "TX1" is synchronized again by "BAP_A"
    Then the sync request returns 200 applied without creating a second row
    When the same transaction id "TX1" is synchronized by "BAP_B"
    Then the sync request returns 409 OPERATION_CONFLICT without creating a second row
    And every retry and recovery path uses the same transaction id

  @ACC-12
  Scenario: Concurrent synchronization of one transaction id converges to an idempotent result
    Given two sync requests for the same transaction id "TX1" and author "BAP_A" arrive concurrently
    When both requests complete
    Then at most one content row exists for "TX1"
    And the same author receives 201 and 200 (or 200 on both) and never two rows
    And a different author receives 201 and 409 OPERATION_CONFLICT
    And a 503 is not treated as a normal concurrent result

  @ACC-09 @REL-04 @requires-revision-protocol
  Scenario: Editing published content creates a new version and keeps the old one readable
    Given published content "TX1" by "BAP_A" is readable
    And the edited body differs from the body of "TX1"
    When the author publishes an edit as a new content transaction "TX2" with "TX1" as its previous version
    Then the sync request is accepted with 201 applied
    And exactly one new content row is written for "TX2"
    And "TX2" is readable at its own transaction id
    And "TX1" remains readable at its fixed transaction id
    And third-party public protocol interop for the previous-version link is verified only after the Revision migration closes

  @REL-04 @requires-legacy-revision-exception
  Scenario: Incomplete history keeps a known latest version and does not block a revision
    Given an attributed content "TX0" by "BAP_A" records a previous version that cannot be read
    And published content "TX1" by "BAP_A" has a readable version line from its root
    And "TX0" and "TX1" share the same root
    And the single-content read of "TX0" returns 202 with authorBapId "BAP_A"
    And the versions response for "TX1" reports revision.status "incomplete", latestKnownTxid "TX1" and history coverage incomplete
    And the interface offers the revision entry for "TX1" with a history-coverage notice
    When the author publishes a revision "TX2" with "TX1" as the previous version
    Then the sync request is accepted with 201 applied
    And exactly one new content row is written for "TX2" with "TX1" as its previous version
    And "TX0", "TX1" and "TX2" remain readable at their own transaction ids

  @REL-04 @requires-legacy-revision-exception
  Scenario: Historical competing successors stay readable without a chosen winner
    Given two readable content transactions "TX2a" and "TX2b" by "BAP_A" share the previous version "TX1"
    When the content and its versions are read
    Then both "TX2a" and "TX2b" are returned in the version list
    And the versions response reports revision.status "conflict" with latestKnownTxid null
    And the interface shows "存在多个版本"
    And the page shows only user-facing labels such as "并行" and "历史版本", not internal relationship enums
    And both versions remain readable at their own transaction ids
    And no version is labelled "最新已知版本"

  @REL-03
  Scenario: Unattributed content is not presented as an identity's work
    Given a content transaction "TX1" whose signer has no unique BAP identity attribution
    When the transaction is synced
    Then the sync request returns 202 unattributed
    And no content row is written for "TX1"
    And reading "TX1" publicly returns 404 not-found
    And "TX1" does not appear in any author's content list
    And no profile is presented as its author

  @REL-04 @requires-legacy-revision-exception
  Scenario: New revisions may keep using the legacy private fields as a registered exception
    Given the public revision protocol migration has not closed
    And published content "TX1" by "BAP_A" is readable
    And a new content transaction "TX2" carries ownword.revision=1, ownword.rootTxid="TX1" and ownword.previousTxid="TX1"
    When "TX2" is published as a revision of "TX1"
    Then the sync request is accepted with 201 applied
    And exactly one new content row is written for "TX2"
    And the content row for "TX2" records "TX1" as its root version and "TX1" as its previous version
    And the versions response returns both "TX1" and "TX2" with latestKnownTxid "TX2"

  @ACC-10 @REL-04 @requires-legacy-revision-exception
  Scenario: Publishing from a version that already has a successor is rejected
    Given published content "TX1" by "BAP_A" already has a successor "TX2"
    And a device still holds "TX1" as its revision baseline
    When that device publishes an edit as a new transaction "TX3" with "TX1" as its previous version
    Then the sync request is rejected with 409 REVISION_CONFLICT
    And the error envelope carries code REVISION_CONFLICT with retryable false and field null
    And no content row is written for "TX3"
    And "TX1" remains readable at its transaction id
    And "TX2" remains readable at its transaction id
    And the interface keeps the draft and offers the current latest version "TX2" for a new revision

  @ACC-11 @REL-04 @requires-legacy-revision-exception
  Scenario: Publishing an unchanged body does not create a version
    Given published content "TX1" by "BAP_A" has body digest "D1"
    When the author submits a revision whose body digest is also "D1"
    Then the sync request is rejected with 422 REVISION_UNCHANGED
    And the error envelope carries code REVISION_UNCHANGED with retryable false and field null
    And no new content row or version is created
    And "TX1" remains readable as the current known version
    And the interface shows "内容没有变化" and keeps the draft

  @REL-04 @requires-legacy-revision-exception
  Scenario: A historical parallel version freezes new revisions but keeps old versions readable
    Given content "TX1" has two readable successors "TX2a" and "TX2b" by "BAP_A"
    When the author publishes a new revision "TX3" from "TX2a"
    Then the sync request is rejected with 409 REVISION_CONFLICT
    And no content row is written for "TX3"
    And "TX1", "TX2a" and "TX2b" remain readable at their own transaction ids
    And the interface shows "存在多个版本" and does not offer a revision entry
