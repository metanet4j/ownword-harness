# Sources: 核心认知-Content.md §6.1/§7.4/§7.5/§8/§9.3/§10.3/§11/§12; 核心认知-共有.md §4/§5.5/§6.3; Contracts-Content-v0.2.0; ADR-Review无快照
# Review: needs-review. Design assertions only; execution evidence belongs to acceptance reports.
@content @v1_0_0 @draft
Feature: Content publication revision and public reading remain verifiable

  @ACC-07 @requires-wallet-broadcast
  Scenario: Wallet rejection keeps the current draft unchanged
    Given a connected identity "BAP_A" has a saved markdown draft titled "Hello"
    When the user confirms the current Review value and the wallet rejects the request before any transaction is submitted
    Then the interface shows the wallet cancellation or error
    And the draft body media type and author remain unchanged
    And no Review snapshot operation Journal or recovery material is written
    And opening the same draft again offers Review with the current draft value

  @ACC-08 @requires-wallet-broadcast
  Scenario: Current Review value is published without a frozen snapshot
    Given a saved draft has been edited since it was last opened
    When the user opens Review and confirms publication
    Then Review displays the current draft body and current operation Identity
    And the wallet signs the value confirmed at submission time
    And no ReviewSnapshot or expiry comparison is created

  @ACC-08 @requires-wallet-broadcast
  Scenario: Wallet broadcast and successful OwnWord sync produce a readable receipt
    Given a signed content transaction "TX1" has a wallet broadcast receipt with status accepted
    When OwnWord verifies the AIP signature and author attribution and writes the content row
    Then the sync request returns 200 applied
    And reading "TX1" returns the locally written content
    And the result page shows a readable success receipt
    And proof and confirmation fields come from the local snapshot
    And missing proof or confirmation fields are shown as "-" or omitted without claiming MINED

  @ACC-08 @requires-wallet-broadcast
  Scenario: OwnWord sync failure keeps the draft and shows the real error
    Given a signed content transaction "TX1" has a wallet broadcast receipt with status accepted
    And the OwnWord sync request for "TX1" fails with a network 5xx timeout or business error
    When the application handles the failed sync
    Then it shows the error and TxID when available
    And the draft remains saved
    And the application does not claim a successful OwnWord write
    And it does not save rawTx or offer same-TxID retry continue or unknown recovery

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

  @ACC-12
  Scenario: Concurrent synchronization of one transaction id converges to an idempotent result
    Given two sync requests for the same transaction id "TX1" and author "BAP_A" arrive concurrently
    When both requests complete
    Then at most one content row exists for "TX1"
    And the same author receives 200 responses and never two rows
    And a different author receives 409 OPERATION_CONFLICT
    And a 503 is not treated as a normal concurrent result

  @ACC-09 @REL-04 @requires-revision-protocol
  Scenario: Editing published content creates a new version and keeps the old one readable
    Given published content "TX1" by "BAP_A" is readable
    And the edited body differs from the body of "TX1"
    When the author publishes an edit as a new content transaction "TX2" with "TX1" as its previous version
    Then the sync request returns 200 applied
    And exactly one new content row is written for "TX2"
    And "TX2" is readable at its own transaction id
    And "TX1" remains readable at its fixed transaction id
    And third-party public protocol interop is verified only after the Revision migration closes

  @REL-04 @requires-legacy-revision-exception
  Scenario: Incomplete history keeps a known latest version and does not block a revision
    Given an attributed content "TX0" by "BAP_A" records a previous version that cannot be read
    And published content "TX1" by "BAP_A" has a readable version line from its root
    And "TX0" and "TX1" share the same root
    And the single-content read of "TX0" returns 202 with authorBapId "BAP_A"
    And the versions response for "TX1" reports revision.status "incomplete" with latestKnownTxid "TX1"
    When the author publishes a revision "TX2" with "TX1" as the previous version
    Then the sync request returns 200 applied
    And "TX0" "TX1" and "TX2" remain readable at their own transaction ids

  @REL-04 @requires-legacy-revision-exception
  Scenario: Historical competing successors stay readable without a chosen winner
    Given two readable content transactions "TX2a" and "TX2b" by "BAP_A" share the previous version "TX1"
    When the content and its versions are read
    Then both "TX2a" and "TX2b" are returned in the version list
    And the versions response reports revision.status "conflict" with latestKnownTxid null
    And the interface shows "存在多个版本"
    And the page shows only user-facing labels such as "并行" and "历史版本" not internal relationship enums
    And both versions remain readable at their own transaction ids

  @REL-03
  Scenario: Unattributed content is not presented as an identity's work
    Given a content transaction "TX1" whose signer has no unique BAP identity attribution
    When the transaction is synced
    Then the sync request returns 422 IDENTITY_UNATTRIBUTED
    And no content row is written for "TX1"
    And reading "TX1" publicly returns 404 not-found
    And "TX1" does not appear in any author's content list
    And no profile is presented as its author

  @REL-04 @requires-legacy-revision-exception
  Scenario: New revisions may keep using the legacy private fields as a registered exception
    Given the public revision protocol migration has not closed
    And published content "TX1" by "BAP_A" is readable
    And a new content transaction "TX2" carries ownword.revision=1 ownword.rootTxid="TX1" and ownword.previousTxid="TX1"
    When "TX2" is published as a revision of "TX1"
    Then the sync request returns 200 applied
    And exactly one new content row is written for "TX2"
    And the versions response returns both "TX1" and "TX2" with latestKnownTxid "TX2"

  @ACC-10 @REL-04 @requires-legacy-revision-exception
  Scenario: Publishing from a version that already has a successor is rejected
    Given published content "TX1" by "BAP_A" already has a successor "TX2"
    And a device still holds "TX1" as its revision baseline
    When that device publishes an edit as a new transaction "TX3" with "TX1" as its previous version
    Then the sync request is rejected with 422 REVISION_CONFLICT
    And the error envelope carries code REVISION_CONFLICT with retryable false and field null
    And no content row is written for "TX3"
    And "TX1" and "TX2" remain readable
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
    Then the sync request is rejected with 422 REVISION_CONFLICT
    And no content row is written for "TX3"
    And "TX1" "TX2a" and "TX2b" remain readable at their own transaction ids
    And the interface shows "存在多个版本" and does not offer a revision entry
