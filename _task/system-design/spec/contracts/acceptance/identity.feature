# Sources: 核心认知-共有.md §4/§6.3/§10.8; 核心认知-Identity.md F-ID-01~06/§6.4/§6.6/§7.2-7.3/§7.10-7.11/§9.2/§9.2.5-6/§10.2/§11.17/§11.21-26/§12.7-12.11; ADR-Review无快照; ADR-002
# Review: R-01~R-09. All scenarios are design assertions; not executable tests.
# @requires-indexer and @requires-mainnet are pending external evidence, not pass status.
@identity @v1_0_0 @draft
Feature: Consistent BAP identity language and verifiable publication

  @R01 @wallet
  Scenario: Wallet identity action can be requested while public history is unknown
    Given the wallet explicitly provides the initial identity action for the current account
    And the public identity resolution is UNKNOWN
    And no known public conflict or unresolved original execution exists
    When the user confirms the current Review value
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
    Then the application preserves the current draft or input and shows the wallet error
    And it does not create a recovery or authorization journal
    And it does not treat the wallet read failure as a new identity

  @R01
  Scenario: Known public identity conflict requires wallet reconciliation before initialization
    Given public evidence verifies the identity already exists
    And the wallet lacks the corresponding identity tracking record
    When the user requests identity publication
    Then the application asks the user to reconcile the existing wallet identity
    And it does not automatically request another initialization transaction

  @R01
  Scenario: Wallet or synchronization failure does not create a recovery flow
    Given an identity action returns a wallet error or its synchronization fails
    When the application handles the result
    Then the interface shows the real error
    And the application does not save rawTx Action references or an operation Journal
    And it does not offer same-TxID retry continue or unknown recovery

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
  Scenario: Re-synchronizing an identical transaction is idempotent by TxID
    Given a transaction has already been synchronized with its txid
    When the same raw transaction and expected BAP ID are synchronized again
    Then synchronization returns the existing verified or pending receipt
    And no duplicate verified publication fact is created

  @R05 @sync
  Scenario: Reusing a TxID with different content or author is rejected
    Given a txid already refers to specific signed content
    When the client synchronizes different content or another author with that txid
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

  @R06
  Scenario: Cancelling a later profile transaction does not undo previous transactions
    Given the identity initialization and avatar transactions are already independently submitted
    And the profile alias signing is cancelled
    When the user starts a new current-value Review
    Then previously submitted transactions keep their original txid and evidence
    And the application does not describe all steps as rolled back

  @R06
  Scenario: Switching wallet identity clears unsubmitted authorization
    Given a profile review is open for BAP ID A
    And the user switches the wallet account to BAP ID B
    When a delayed response from the original review arrives
    Then the original unsubmitted input and Review are cleared
    And no Review expired or recovery state is shown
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
    When the client attempts a new identity operation or synchronizes a new signed transaction for that identity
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
    And no new identity operation or signed transaction is admitted for that identity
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

  @ID-V01 @visual
  Scenario: My Identity uses the prototype title and name scale
    Given the My Identity page is open at 1440px
    Then My Identity is the page h1
    And the name uses 20px Sans weight 500 with a 48px avatar
    And the name link has no inline chevron

  @ID-V02 @a11y
  Scenario: Public profile entry is keyboard reachable
    Given the My Identity page is open
    When the user tabs to the public profile action
    Then a 44px icon button with an accessible name opens the public profile
    And focus remains visible

  @ID-V03 @responsive
  Scenario: Long identity content fits a 390px viewport
    Given a long identity name and full BAP ID are displayed at 390px
    Then the name uses 18px and wraps without horizontal overflow
    And the identifier and Artifact summary stack in one column

  @ID-V04 @visual
  Scenario: Review and Ready use the compact name scale
    Given an Identity Review or Ready screen is open
    Then the name uses 18px Sans weight 500
    And the avatar remains 48px

  @ID-V05 @visual
  Scenario: Desktop identifier columns share a baseline and copy the full BAP ID
    Given the My Identity page is open at 1440px
    Then the BAP ID and Artifact summary labels and values share the same top baseline
    And copying the BAP ID returns the complete original value

  @ID-R01 @review-stateless
  Scenario: Identity Review displays the current input without a snapshot
    Given the user edits the current profile draft
    When the user opens Review
    Then Review displays the current draft and current operation Identity
    And the page shows no Review expired message or recovery action

  @ID-R02 @review-stateless
  Scenario: Rotation Review displays current values without recovery state
    Given the user starts a key rotation
    When Review is open
    Then it displays the current BAP ID current address and rotation impact
    And the page shows no rotationReviewInvalid message recovery action or unknown state

  @ID-R03 @review-stateless
  Scenario: Wallet switch clears unsubmitted Identity input
    Given an unsubmitted Identity or rotation Review is open
    When the user switches Wallet account
    Then the current input and Review are cleared
    And already submitted transactions remain attributed to the original Identity

  @ID-A11Y @a11y
  Scenario: Identity controls expose names focus and non-color states
    Given the My Identity Review or Security page is open
    Then icon-only controls have accessible names
    And keyboard focus follows the visible action order
    And status is not communicated by color alone
