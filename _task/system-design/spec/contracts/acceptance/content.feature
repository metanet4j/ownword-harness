# Sources: 核心认知-Content.md §6.1/§7.4/§7.5/§8/§9.3/§10.3/§11（第 7–11 项，ACC-07～ACC-11）/§12; 核心认知-共有.md §5.5/§6.3/§10.8; Identity 核心认知 §6.6; Content 领域设计 §3/§6/§7; Content 读取与投影实现设计 §5.1.3/§5.1.4/§5.3.5/§5.3.9/§6.2
# Review: needs-review. 10 design-level scenarios; all are assertions, not executable tests. The 2026-12-03 user ruling fixes one version line per article, rejects late revisions, freezes articles with historical parallel versions, and keeps the legacy fields accepted as a registered exception. Content is outside the v0.1.0 Identity-only target.
# Tag classes and release conditions:
# - @requires-revision-protocol: only ACC-09. It can be verified only against the third-party public Revision protocol (target protocol, field mapping, parser and test vectors tracked by 核心认知-Content §12); until that migration closes it is not a current pass status.
# - @requires-legacy-revision-exception: ACC-10, ACC-11, the legacy-field scenario, the incomplete-history scenario and both historical-parallel scenarios. They may be executed while the registered temporary exception in 核心认知-Content §7.5 is in force, using only the three existing ownword.* fields; the exception adds no field. When the public revision protocol migration closes, these scenarios are re-verified under the target protocol and this label expires.
# - @requires-indexer: pending external chain/indexer evidence, not a pass status.
@content @v0_2_0 @draft
Feature: Content publication, revision and public reading remain verifiable

  @ACC-07 @wallet
  Scenario: Wallet rejection keeps the draft unchanged and cancels publication
    Given a connected identity "BAP_A" has a saved markdown draft titled "Hello"
    And the review snapshot freezes author "BAP_A" and the draft body
    When the user confirms publication and the wallet rejects the request before any transaction is submitted
    Then the content status is CANCELLED and the interface shows "签名已取消"
    And the draft body, media type and author remain unchanged
    And no transaction id is recorded for the cancelled publication
    And opening the same draft again sets the content status to DRAFT and the interface offers the Review entry again

  @ACC-08 @requires-indexer
  Scenario: Network acceptance before mining is shown as published with confirmation pending
    Given a signed content transaction "TX1" has a broadcast receipt
    And the network has accepted "TX1" but it is not mined
    When the content read returns proof.networkAccepted = true with no confirmations
    Then the content status is PUBLISHED
    And the interface shows "Confirmation pending"
    And the interface does not claim MINED and does not display a confirmation count

  @ACC-09 @REL-04 @requires-revision-protocol
  Scenario: Editing published content creates a new version and keeps the old one readable
    Given published content "TX1" by "BAP_A" is readable
    And the edited body differs from the body of "TX1"
    When the author publishes an edit as a new content transaction "TX2" with "TX1" as its previous version
    Then the sync request is accepted with 201 applied
    And exactly one new content row is written for "TX2"
    And "TX2" is readable at its own transaction id
    And "TX1" remains readable at its fixed transaction id
    And a reader that only uses public protocol data resolves the previous version of "TX2" as "TX1"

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
