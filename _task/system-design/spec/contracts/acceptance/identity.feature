# 2026-12-18 superseded：Review 快照、Journal/恢复、OUTCOME_UNKNOWN、同 TxID 重试等场景由 ADR-Review无快照-20261218-170000 取代，待按新规则重写；本文件其余领域断言继续有效。
# Sources: 核心认知-共有.md §4.20-21/§10.8; 核心认知-Identity.md F-ID-01~06/§6.4/§6.6/§7.2-7.3/§7.10-7.11/§9.2/§9.2.5-6/§10.2/§11.17/§11.21-26/§12.7-12.11; 核心认知-Artifact.md §9.4; 核心认知-支撑域.md §11.10
# Review: R-01~R-09. All scenarios are design assertions; not executable tests.
# @requires-indexer and @requires-mainnet are pending external evidence, not pass status.
@identity @v0_4_0 @draft
Feature: Consistent BAP identity language and verifiable publication

  @R01 @wallet
  Scenario: Wallet identity action can be requested while public history is unknown
    Given the wallet explicitly provides the initial identity action for the current account
    And the public identity resolution is UNKNOWN
    And no known public conflict or unresolved original execution exists
    When the user confirms the frozen business review
    Then the application requests the wallet identity action under wallet authorization
    And the public identity resolution remains UNKNOWN until independent readback

  @R01
  Scenario: Wallet local absence is not public absence
    Given the wallet has no local identity output for the computed BAP ID
    And public history coverage is insufficient
    When the application maps wallet and public observations
    Then the wallet state and the public UNKNOWN result remain separate
    And the application does not create an independent root-control initialization protocol

  @R01 @wallet
  Scenario: Unknown wallet capability preserves the draft
    Given the wallet identity read fails or the current action permission is unresolved
    When the user requests identity publication
    Then the application preserves the draft and requests wallet recovery or authorization
    And it does not treat the wallet read failure as a new identity

  @R01
  Scenario: Known public identity conflict requires recovery before initialization
    Given public evidence verifies the identity already exists
    And the wallet lacks the corresponding identity tracking record
    When the user requests identity publication
    Then the application requests matching or recovery of the existing wallet identity
    And it does not automatically request another initialization transaction

  @R01 @recovery
  Scenario: Unknown broadcast outcome must be recovered by the original transaction
    Given an identity action has an unresolved original wallet reference or txid
    And its final transaction materials may still require recovery
    When the user resumes the operation
    Then the application recovers the original wallet execution and queries its txid when known
    And it reuses the original operationId
    And the application does not create or broadcast a different initialization transaction

  @R02
  Scenario Outline: Transport identity result maps to the correct public domain meaning
    Given the identity API returns scope "<scope>" and kind "<kind>"
    And the source evidence has the verification classification "<evidence>"
    When the frontend maps the transport result
    Then its public identity conclusion is "<conclusion>"
    And it never promotes mock-only data to mainnet evidence

    Examples:
      | scope          | kind          | evidence           | conclusion  |
      | mainnet        | published     | verified-public    | PUBLISHED   |
      | mainnet        | not-published | sufficient-history | NOT_PUBLISHED |
      | mainnet        | not-published | unknown-history    | UNKNOWN     |
      | mainnet        | unknown       | unknown-history    | UNKNOWN     |
      | mainnet        | incomplete    | missing-proof      | UNKNOWN     |
      | broadcast-mock | stored        | isolated-mock      | UNKNOWN     |
      | broadcast-mock | incomplete    | isolated-mock      | UNKNOWN     |
      | broadcast-mock | empty         | isolated-mock      | UNKNOWN     |

  @R02
  Scenario: Incomplete public profile is not the same as an unpublished identity
    Given a valid public BAP ID declaration exists
    And the public profile has missing required fields
    When the visitor reads the identity
    Then the public identity remains PUBLISHED
    And profile completeness is INCOMPLETE

  @R03
  Scenario: Profile DTO fields map to one domain profile without changing identity type
    Given the transport profile contains name, bio, imageUrl and type
    When the profile mapper reads the transport object
    Then bio maps to BapProfile.description
    And imageUrl maps to BapProfile.image
    And the BapIdentity.type declaration is not silently changed

  @R03 @requires-protocol
  Scenario: Changing profile type requires an explicit identity declaration policy
    Given a published BAP identity has an existing identity type and profile type
    When the user requests a different profile type
    Then the implementation follows the reviewed identity and profile type consistency policy
    And it must not claim a new identity declaration without verifiable on-chain evidence

  @R04 @requires-indexer
  Scenario: Historical signatures remain attributed after a valid key rotation
    Given a published BAP identity signed a transaction using its previous valid key
    And a later valid key rotation is recorded in verifiable chain history
    When the old transaction is verified after the rotation
    Then the original BAP ID is retained
    And verification uses the signing path valid at that transaction's chain position

  @R04
  Scenario: Missing signing-time history leaves attribution unresolved
    Given the key rotation history is incomplete or its chain order is conflicting
    When the application verifies a historical signed transaction
    Then the BAP attribution is UNKNOWN or CONFLICT
    And the frontend does not display a verified identity attribution

  @R05 @sync
  Scenario: Re-synchronizing identical operation and transaction is idempotent
    Given a transaction has already been synchronized with an operationId and txid
    When the same raw transaction and expected BAP ID are synchronized again
    Then synchronization returns the existing verified or pending receipt
    And no duplicate verified publication fact is created

  @R05 @sync
  Scenario: Reusing an operation ID with a different transaction is rejected
    Given an operationId already refers to a specific txid
    When the client synchronizes a different txid with the same operationId
    Then the backend returns an OPERATION_CONFLICT
    And the original raw transaction evidence remains unchanged

  @R05 @sync
  Scenario: UTXO spending proof alone does not establish BAP authorship
    Given a transaction has only a valid UTXO spending signature
    And the transaction lacks a valid BAP identity signature for the business payload
    When the backend verifies BAP attribution
    Then the transaction cannot produce verified BAP identity attribution

  @R05 @sync
  Scenario: Modified signed business payload fails identity signature validation
    Given a raw transaction contains an identity signature covering its business payload
    When a covered field is changed without a valid new identity signature
    Then the backend rejects verified attribution for the modified transaction

  @R06 @recovery
  Scenario: Cancelling a later profile transaction does not undo previous transactions
    Given the identity initialization and avatar transactions are already independently submitted
    And the profile alias signing is cancelled
    When the user resumes the identity creation flow
    Then previously submitted transactions keep their original txid and evidence
    And the application does not describe all steps as rolled back

  @R06 @recovery
  Scenario: Switching wallet identity invalidates unsubmitted authorization
    Given a profile review is open for BAP ID A
    And the user switches the wallet account to BAP ID B
    When a delayed response from the original review arrives
    Then the original unsubmitted authorization is invalid
    And any already submitted transaction remains attributed to BAP ID A

  @R06 @requires-mainnet
  Scenario: A successful mock broadcast is not a verified mainnet publication
    Given an identity initialization was simulated in broadcast-mock scope
    When the user switches the application to mainnet
    Then the simulated receipt cannot be shown as confirmed mainnet publication
    And the public BAP identity must be independently resolved and verified

  @R07 @availability
  Scenario: Maintained disable blocks new operations inside OwnWord
    Given a published BAP identity has an append-only disable record with a reason, operator reference and time
    And the record was written through controlled data maintenance without a wallet signature
    When the client attempts a new identity operation or synchronizes a new operationId for that identity
    Then the backend rejects the operation with IDENTITY_DISABLED
    And no new identity projection or verified attribution is created
    And already stored transactions and evidence remain unchanged

  @R07 @availability
  Scenario: Disabled identity is explicitly unavailable, not missing
    Given an identity disabled in OwnWord still has valid published chain evidence
    When a visitor reads its public identity, profile, content list or relationship list
    Then the response reports availability disabled with an effective time
    And it does not report the identity as not-published, unknown, not-found or empty
    And it does not expose the internal reason or operator reference

  @R07 @availability
  Scenario: Enabling restores the same identity without republishing
    Given an identity was disabled after its identity and content transactions were verified
    When an enable record is appended through controlled data maintenance
    Then the same BAP ID is available again with its existing verified facts
    And no new chain transaction or identity declaration is required
    And the disable and enable records remain append-only

  @R07 @availability
  Scenario: Availability failure never bypasses or fabricates a suspension
    Given the availability store cannot be read for the target identity
    When a new identity operation is requested
    Then the write is rejected with a retryable availability-unknown error
    And public reads report availability unknown rather than enabled or disabled

  @R07 @availability
  Scenario: Disable does not change chain facts or other clients
    Given an identity is disabled in OwnWord
    Then chain evidence, IdentityStatus and public index conclusions for that BAP ID are unchanged
    And another client or protocol reader still observes the same on-chain identity

  @R07 @availability
  Scenario: Repeated disable is audited without changing state twice
    Given an identity is already disabled
    When another disable record is appended through controlled data maintenance
    Then the availability remains disabled
    And a new audit record is appended with operator reference and time
    And a replayed maintenance request with the same reference returns the original record

  @R08 @destruction
  Scenario: Verified root-signed destruction yields a terminal DESTROYED state
    Given a BAP ID history contains an ID transaction with address 0
    And it is signed by the root address of the first ID transaction
    And the destruction and prior rotation chain order is verifiable with sufficient coverage
    When the backend verifies the identity
    Then the public result is DESTROYED with the destruction TxID and proof
    And no new identity operation or new operationId is admitted for that identity
    And stored transactions, content and proofs remain traceable

  @R08 @destruction
  Scenario: Destroyed identity is reported as destroyed, not missing or disabled
    Given an identity is DESTROYED with verified evidence
    When a visitor reads its public identity, profile, content or relationship data
    Then the response reports destroyed with the destruction evidence
    And it is not reported as not-published, unknown, not-found or disabled
    And historical content remains readable with the author marked destroyed

  @R08 @destruction
  Scenario: Destruction is never inferred from local state or missing indexer support
    Given an identity has a disabled record, or the indexer rejects address 0, or only a REVOKE attestation exists
    When the backend resolves the identity
    Then the result is not DESTROYED
    And the identity keeps ACTIVE or UNKNOWN with the unresolved reason

  @R08 @destruction
  Scenario: A destroyed identity cannot be re-enabled
    Given an identity is DESTROYED and an enable availability record is later appended
    When the identity is resolved and an operation is attempted
    Then the terminal result remains DESTROYED
    And the enable record is kept only as history
    And no identity operation is admitted

  @R08 @destruction
  Scenario: Conflicting or reorged destruction evidence stays unresolved
    Given destruction evidence is conflicting, reorged or missing coverage
    When the identity is resolved
    Then the result is UNKNOWN or CONFLICT with the reasons and sources
    And DESTROYED is not displayed until the evidence is re-verified

  @R09 @attribution
  Scenario: Every projected on-chain record has one verified identity attribution
    Given an on-chain post, relationship record or artifact operation carries an AIP signature by a key valid at signing time
    When the backend projects the record
    Then the record is attributed to exactly one BAP ID with V-ID-06 evidence
    And consumers display that BAP ID as author or relationship endpoint
    And the evidence keeps the transaction, signature location, signing-time path and source

  @R09 @attribution
  Scenario: Missing or mismatched signature cannot produce an author
    Given an on-chain record lacks a valid identity signature or its signed payload was changed
    When the backend attributes the data
    Then the result is UNATTRIBUTED or CONFLICT with the reason
    And no author, relationship endpoint or artifact ownership is displayed for it

  @R09 @attribution
  Scenario: Address, owner or self-declared identity cannot replace attribution
    Given a record has a payer address, UTXO owner, artifact creator or owner, or a self-declared bapId
    And it has no valid identity signature over the business payload
    When the backend resolves attribution
    Then it is not attributed from any of those fields
    And the record remains unattributed or unknown

  @R09 @attribution
  Scenario: Rotation preserves historical attribution
    Given a record was signed by a key that was later rotated
    When attribution is recomputed
    Then it remains attributed to the same BAP ID
    And verification uses the key path valid at the record's signing time

  @R09 @attribution
  Scenario: Ambiguous signing address stays in conflict
    Given the same signing address can be reached from more than one BAP ID
    When the backend attributes the record
    Then the result is CONFLICT
    And no author is chosen by last-write or local ordering

  @R09 @attribution
  Scenario: Insufficient mainnet history does not become simulated proof
    Given mainnet history or checkpoint coverage is insufficient for signing-time attribution
    When the backend projects the record
    Then the result is UNKNOWN with history-coverage-unknown
    And simulated attribution is not promoted to a mainnet proof

  @R09 @attribution
  Scenario: Explicit identityKey attribute agrees with the signature
    Given an on-chain record carries an explicit bapID or identityKey attribute in its protocol payload
    And its identity signature resolves to the same BAP ID at signing time
    When the backend attributes the record
    Then the result is ATTRIBUTED with the explicit field as the identity attribute
    And consumers may display that BAP ID as author or endpoint

  @R09 @attribution
  Scenario: Explicit identityKey attribute conflicts with the signature
    Given an on-chain record carries an explicit bapID or identityKey attribute
    And its identity signature resolves to a different BAP ID
    When the backend attributes the record
    Then the result is CONFLICT
    And the backend does not choose between the field and the signature
    And no author or endpoint is displayed

  @R09 @attribution
  Scenario: Signature-only identity attribute is allowed where the protocol defines no field
    Given a protocol record has no explicit bapID or identityKey field by specification
    And it carries a valid identity signature over the business payload
    When the backend attributes the record
    Then the identity attribute comes from the signing-time key path
    And the result is ATTRIBUTED only when the BAP ID is unique
