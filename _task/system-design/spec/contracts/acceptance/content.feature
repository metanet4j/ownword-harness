# Sources: 核心认知-Content.md §6.1/§7.4/§7.5/§8/§9.3/§10.3/§11; 核心认知-共有.md §5.5/§6.3/§10.8; Identity 核心认知 §6.6; Content 领域设计 §3/§6/§7
# Review: needs-review. All scenarios are design-level assertions; not executable tests. Content is outside the v0.1.0 Identity-only target.
# @requires-revision-protocol: blocked by the public Revision protocol migration (Content 核心认知 §12); do not treat as current pass status.
# @requires-indexer and @requires-mainnet are pending external evidence, not pass status.
# The ownword.* revision MAP fields are legacy; they must not be extended or used as the basis for a new revision.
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
    And no new revision is appended from that baseline

  @REL-04
  Scenario: Competing successors remain branches
    Given two readable content transactions share the same previous version and author
    When the revision relationship is resolved
    Then both versions are retained
    And no version is chosen by publish time or transaction id ordering
    And further revision appends are blocked until the branch is resolved

  @REL-03
  Scenario: Unattributed content is not presented as an identity's work
    Given a content transaction whose signer has no unique BAP identity attribution
    When the content is read publicly
    Then the content is not presented as an attributed work
    And it does not appear in any author's content list
    And no profile is presented as its author

  @REL-04 @requires-revision-protocol
  Scenario: Legacy private revision fields do not authorize a new revision
    Given a new content transaction carries ownword.revision, ownword.rootTxid or ownword.previousTxid
    When the publication path evaluates whether it is a revision
    Then those fields are treated as legacy
    And they are not accepted as the public revision relationship
    And the transaction is not published as a verified new revision
