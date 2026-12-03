# Sources: 核心认知-Content.md §6.1/§7.4/§7.5/§8/§9.3/§10.3/§11（第 7–11 项）; 核心认知-共有.md §5.5/§6.3/§10.8; Identity 核心认知 §6.6; Content 领域设计 §3/§6/§7; Content 读取与投影实现设计 §3.5/§3.7
# Review: needs-review. 10 design-level scenarios; all are assertions, not executable tests. The 2026-12-03 user ruling fixes one version line per article, rejects late revisions, freezes articles with historical parallel versions, and keeps the legacy fields accepted as a registered exception. Content is outside the v0.1.0 Identity-only target.
# @requires-revision-protocol: blocked by the public Revision protocol migration (Content 核心认知 §12); do not treat as current pass status.
# @requires-indexer and @requires-mainnet are pending external evidence, not pass status.
# The ownword.* revision MAP fields are accepted only as the registered product exception; the exception expires when the public revision protocol migration closes.
@content @v0_2_0 @draft
Feature: Content publication, revision and public reading remain verifiable

  @ACC-07 @wallet
  Scenario: Wallet rejection keeps the draft unchanged and cancels publication
    Given a connected identity "BAP_A" has a saved markdown draft titled "Hello"
    And the review snapshot freezes author "BAP_A" and the draft body
    When the user confirms publication and the wallet rejects the request before any transaction is submitted
    Then the content status is CANCELLED
    And the draft body, media type and author remain unchanged
    And no transaction id is recorded for the cancelled publication

  @ACC-08 @requires-indexer
  Scenario: Network acceptance before mining is shown as published with confirmation pending
    Given a signed content transaction "TX1" has a broadcast receipt
    And the network has accepted "TX1" but it is not mined
    When the content read returns the accepted observation
    Then the content status is PUBLISHED
    And the interface shows "Confirmation pending"
    And it does not claim MINED or a confirmation count

  @ACC-09 @REL-04 @requires-revision-protocol
  Scenario: Editing published content creates a new version and keeps the old one readable
    Given published content "TX1" by "BAP_A" is readable
    And the edited body differs from the body of "TX1"
    When the author publishes an edit as a new content transaction "TX2"
    Then "TX2" is readable at its own transaction id
    And "TX1" remains readable at its fixed transaction id
    And the relation between "TX2" and "TX1" is verifiable from public protocol data

  @REL-04 @requires-revision-protocol
  Scenario: A missing previous version cannot become the unique latest version
    Given a content record claims a previous version that cannot be read
    When the revision relationship is resolved
    Then the relationship is incomplete
    And the interface does not claim a unique latest version
    And publishing continues against the currently known latest version

  @REL-04 @requires-revision-protocol
  Scenario: Historical competing successors stay readable and freeze further revisions
    Given two readable content transactions by "BAP_A" share the same previous version
    When the revision relationship is resolved
    Then both versions are retained
    And no version is chosen by publish time or transaction id ordering
    And the relationship is conflicted rather than a single version line
    And further revision appends are rejected

  @REL-03
  Scenario: Unattributed content is not presented as an identity's work
    Given a content transaction whose signer has no unique BAP identity attribution
    When the content is read publicly
    Then the content is not presented as an attributed work
    And it does not appear in any author's content list
    And no profile is presented as its author

  @REL-04 @requires-revision-protocol
  Scenario: New revisions may keep using the legacy private fields as a registered exception
    Given the public revision protocol migration has not closed
    And a new content transaction carries ownword.revision, ownword.rootTxid and ownword.previousTxid
    When the publication path evaluates whether it is a revision
    Then the fields are accepted as the revision relation for this transition period
    And the revision is applied as a new version when the write-side checks pass
    And this acceptance is the explicit temporary exception registered in 核心认知-Content §7.5 to 核心认知-共有 §5.5
    And the exception expires when the public revision protocol migration closes

  @ACC-10 @REL-04 @requires-revision-protocol
  Scenario: Publishing from a version that already has a successor is rejected
    Given published content "TX1" by "BAP_A" already has a successor "TX2"
    And a device still holds "TX1" as its revision baseline
    When that device publishes an edit as a new transaction "TX3" with "TX1" as its previous version
    Then the sync request is rejected with 409 REVISION_CONFLICT
    And "TX3" is not written to the content projection
    And "TX1" and "TX2" remain readable
    And the draft stays available for the user to refresh to "TX2" and apply again

  @ACC-11 @REL-04 @requires-revision-protocol
  Scenario: Publishing an unchanged body does not create a version
    Given published content "TX1" by "BAP_A" has body digest "D1"
    When the author submits a revision whose body digest is also "D1"
    Then the sync request is rejected with 422 REVISION_UNCHANGED
    And no new content row or version is created
    And "TX1" remains readable as the current known version

  @REL-04 @requires-revision-protocol
  Scenario: A historical parallel version freezes new revisions but keeps old versions readable
    Given content "TX1" has two readable successors "TX2a" and "TX2b" by "BAP_A"
    When the author publishes a new revision from "TX2a"
    Then the sync request is rejected with 409 REVISION_CONFLICT
    And no new version is appended
    And "TX1", "TX2a" and "TX2b" remain readable at their own transaction ids
