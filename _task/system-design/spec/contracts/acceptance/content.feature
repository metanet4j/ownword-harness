# Sources: 核心认知-Content.md §6.1/§7.4/§7.5/§8/§9.3/§10.3/§11/§12; 核心认知-共有.md §4/§5.5/§6.3; Contracts-Content-v0.4.0; Contracts-Social-v0.1.0; ADR-Review无快照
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

  @M01-A @media
  Scenario: Media library lists published media for the current identity
    Given the current BAP has staged and published media
    When the user opens the Media tab
    Then the library shows preview title MIME size duration status and usage for each published item
    And media from another BAP is not shown

  @M02-A @M02-B @media
  Scenario: Upload validates each file without blocking other files
    Given the user selects a valid PNG and a file exceeding 2 MiB
    When upload completes
    Then the PNG is staged in memory
    And the oversized file shows a validation error
    And the valid file remains available

  @M03-A @media
  Scenario: Staged media is memory-only and not presented as public
    Given a staged media item is in the current page queue
    When the user cancels Review or reloads the page
    Then the item is not written to IndexedDB
    And the public page does not display the local title or note as signed metadata

  @M04-A @M04-B @media
  Scenario: Delete protects published media and cancels staged items
    Given a media item is published or referenced by a draft
    When the user attempts to delete it
    Then deletion is disabled with an explanation
    And a staged item can be removed by cancelling Review

  @M05-A @M05-B @media
  Scenario: Media publishes as an independent signed Content Post
    Given a valid staged media item and current Review value
    When the Wallet signs and broadcasts and contents sync returns 200
    Then a new media txid is readable with MIME bytes author and Proof
    And cancellation or failure keeps the staged media in memory without recovery state

  @M05-C @media
  Scenario: Media bytes are archived after chain sync without changing the txid
    Given a signed media transaction "TX1" has been synchronized and is readable
    When the author uploads the original bytes to PUT /api/v1/contents/TX1/media
    Then the response returns 200 with the same txid author MIME size and digest
    And reading the media returns the archived bytes

  @M05-D @media
  Scenario: Media archive upload retry is idempotent and rejects bytes that differ from the chain record
    Given media "TX1" already has an archive for the original bytes
    When the same author uploads the same bytes again
    Then the upload returns 200 without creating a second archive
    When the same txid is uploaded with different bytes
    Then the upload returns 422 CONTENT_DIGEST_MISMATCH
    When the same txid is uploaded with a different MIME
    Then the upload returns 415 CONTENT_UNSUPPORTED
    And the existing archive and chain conclusion remain unchanged

  @M06-A @M06-B @M06-C @media
  Scenario: Only published media can be inserted into Markdown
    Given the media selector contains staged and published items
    When the user inserts a published image or audio video item
    Then the editor receives the public Markdown image or link syntax
    And staged media cannot be inserted

  @M07-A @M08-A @M08-B @media
  Scenario: Media rendering is consistent and resource failure is isolated
    Given the same published media appears in preview Review private reading and public reading
    When the media resource is available
    Then all surfaces resolve the same txid MIME and bytes
    And when the resource fails the article text and signature conclusion remain readable

  @M09-A @M10-A @media
  Scenario: Public homepage and account switching handle media correctly
    Given published media exists for the current BAP
    Then it appears in the public mixed stream and type filter
    And switching BAP clears the current Review and loads the other BAP media library

  @T01-A @T01-B @T01-C @tags
  Scenario: Tags enforce product limits and normalization
    Given the tag editor has four tags
    When the user adds a duplicate blank or 25 Unicode character tag
    Then the invalid tag is rejected with a specific message
    And a fifth valid tag can be added but a sixth is blocked

  @T02-A @tags
  Scenario: Tags Review displays current values without expiry
    Given the user changes draft tags after opening Review
    When the user reopens Review
    Then Review displays the current tags
    And no Review expired or snapshot state is shown

  @T03-A @T03-B @tags
  Scenario: Public tag results combine articles and media
    Given published articles and media share a tag
    When a visitor opens the tag result page
    Then both content types appear with pagination
    And an empty result or query failure is shown explicitly

  @T04-A @tags
  Scenario: Tag Proof is independently verifiable
    Given a published content transaction has a Tags output
    When Proof is displayed
    Then the Tags output and its AIP signature are traceable to the same BAP ID

  @T05-A @tags
  Scenario: Tag-only changes create a new Revision without changing old tags
    Given a published article has body digest D1 and tag writing
    When the author publishes the same body with tag ownership
    Then a new Revision is created
    And the old version keeps tag writing

  @X01 @media @tags
  Scenario: Media and tag interactions fit narrow screens and keyboard use
    Given the media library or tag editor is open at 320px
    Then there is no horizontal overflow
    And upload filter insert and tag controls are keyboard reachable

  @M05-C @T01-D @protocol
  Scenario: Content protocol accepts separate Tags output and rejects malformed layouts
    Given a content output and a separate Tags output each carry a valid AIP for the same BAP
    Then synchronization accepts the transaction
    And an inline MAP ADD tags script is rejected with INVALID_PROTOCOL
    And a missing Tags AIP is rejected with INVALID_PROTOCOL
    And an invalid Tags AIP signature is rejected with SIGNATURE_INVALID
    And a Tags signer from another BAP is rejected with IDENTITY_MISMATCH

  @M02-C @media-boundary
  Scenario: Media size and raw transaction limits are enforced at the boundary
    Given a media payload of exactly 2 MiB
    Then the media size is accepted
    And a payload of 2 MiB plus one byte is rejected with CONTENT_TOO_LARGE
    And a rawTx hex string exceeding 12 MiB is rejected with INVALID_TRANSACTION

  @S01-A @social
  Scenario: Like creates one current positive action
    Given the current BAP has not liked the target content
    When the user confirms Like and the Wallet approves
    Then a like action is synchronized and the count increases once
    And repeated clicks do not submit duplicate concurrent actions

  @S01-B @social
  Scenario: Unlike withdraws the current positive action
    Given the current BAP has liked the target content
    When the user confirms Unlike and the Wallet approves
    Then an unlike action is appended
    And the current viewer state and count are updated

  @S02-A @social
  Scenario: Reply publishes a new signed Post
    Given the current BAP has a valid reply draft
    When the user reviews the current reply and the Wallet approves
    Then a new Post with the target context is synchronized
    And it appears in the target detail and the reply author homepage

  @S02-B @S02-C @social
  Scenario: Comment tree keeps three layers and migrates legacy replies
    Given the target has root second-level and third-level comments
    And an old Reply from Mongo or a fixture lacks hierarchy fields
    When the comment tree is opened
    Then the old Reply is shown as a root comment
    And the third-level comments can be replied to
    And the real reply target is retained
    And a reply to a third-level comment is shown as a sibling under the same second-level comment
    And the total count includes every level

  @S02-D @social
  Scenario: A reply to a third-level comment is flattened as a sibling
    Given a third-level comment exists under a second-level parent
    When a reply targets the third-level comment
    Then the stored reply target remains the third-level txid
    And the display keeps it under the same second-level parent at depth three
    And no fourth layer is created

  @S03-A @social
  Scenario: Repost amplifies the original without copying it
    Given the current BAP has not reposted the target
    When the user confirms Repost and the Wallet approves
    Then a repost action is synchronized
    And the author homepage shows a repost card referencing the original
    And the original author and bytes remain unchanged

  @S03-B @social
  Scenario: Duplicate Repost is rejected
    Given the current BAP already reposted the target
    When the user attempts another Repost
    Then the backend returns 409 REPOST_CONFLICT
    And the interface explains the existing record

  @S04-A @S04-B @social
  Scenario: Social failures and identity switches do not create recovery state
    Given a social Review or submission is in progress
    When the Wallet rejects the request or the user switches Identity
    Then the interface shows cancellation or the real error
    And no unknown recovery action is offered
    And already submitted actions remain under the original Identity

  @S05-A @social
  Scenario: Social controls fit narrow screens and keyboard use
    Given the content card or detail is open at 320px
    When the user performs Like Reply or Repost
    Then there is no horizontal overflow
    And controls have accessible names visible focus and non-color status

  @S01-C @S04-C @protocol
  Scenario: Social sync rejects malformed actions and replays identical transactions
    Given a social action has an invalid MAP missing AIP or mismatched BAP
    When it is submitted
    Then the backend returns INVALID_PROTOCOL SIGNATURE_INVALID or IDENTITY_MISMATCH as applicable
    And an identical previously synchronized transaction replays with 200
    And the same TxID with another author returns 409 OPERATION_CONFLICT

  @S01-D @social-read
  Scenario: Social summary exposes counts viewer state and real failures
    Given a target has synchronized likes reposts and comments
    When the summary is read with and without viewerBapId
    Then counts include all synchronized records
    And viewer is null when no viewer is supplied
    And a storage failure returns 503 instead of zero counts

  @S02-E @social-read
  Scenario: Comment pagination supports a complete detail tree
    Given more than one page of root and child comments exists
    When the reader follows nextCursor and childrenNextCursor and deduplicates by TxID
    Then the complete three-level tree is loaded
    And INVALID_CURSOR and INVALID_LIMIT are returned for invalid paging input
    And a mid-load failure keeps loaded nodes and shows incomplete coverage

  @S03-C @social-read
  Scenario: Author stream merges reposts and preserves unavailable targets
    Given an author has content and reposts including an unavailable target
    When the public author stream is read
    Then content and repost cards are merged and ordered by the server
    And each repost target includes the original author when available
    And an unavailable target remains visible with target null

  @M05-E @media
  Scenario: Media archive retry after a storage failure preserves the synchronized txid
    Given a signed media transaction has been synchronized and its first archive upload returns 503
    When the author retries the archive upload
    Then only the media upload is repeated
    And the transaction is not signed or synchronized again
    And the same txid has exactly one archive row with the original bytes
