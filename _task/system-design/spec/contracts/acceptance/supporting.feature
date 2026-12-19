# Sources: 核心认知-共有.md §4/§5.4/§5.5/§6.3/§10.8; ADR-002; ADR-Review无快照; 核心认知-支撑域.md; Domain/Supporting SUP-01..10
# Review: needs-review. Design assertions only; execution evidence belongs to acceptance reports.
@supporting @v1_0_0 @draft
Feature: Wallet execution and public transaction evidence have explicit support boundaries

  @SUP01 @SUP02
  Scenario: Wallet manages authorization and own identity operations
    Given Yours provides account, permission and identity actions
    When OwnWord requests an identity or profile operation
    Then the adapter delegates the operation under the original site authorization
    And OwnWord does not manage wallet private keys or a parallel identity lifecycle

  @SUP03
  Scenario: Spending signatures do not establish business identity attribution
    Given a transaction has valid funding and ordinal input signatures
    But no verified BAP signature covers its business payload and critical target
    When the transaction evidence is verified
    Then BAP business attribution is not verified

  @SUP03
  Scenario: An arbitrary off-chain message signature is insufficient
    Given signWithBap returns a valid signed message
    But the transaction has no reviewed binding of that message to the business payload
    When the verifier checks identity attribution
    Then it does not accept the message signature alone as transaction identity proof

  @SUP04 @wallet
  Scenario: Transaction construction signing and broadcast belong to the wallet
    Given a business operation requires a signed transaction
    When OwnWord executes the operation
    Then Yours Wallet constructs signs and broadcasts the transaction
    And the frontend does not use @bsv/sdk to construct scripts or business outputs
    And the backend only parses verifies synchronizes and projects the signed transaction

  @SUP04 @requires-wallet-fixture
  Scenario: Unsupported custom encoding stops the operation
    Given the locked wallet path cannot encode the required B MAP and AIP fields
    When OwnWord requests a media tag social or artifact transaction
    Then the operation is reported unsupported
    And the frontend does not add a replacement transaction constructor
    And the capability gap is returned for architecture review

  @SUP03 @SUP04 @requires-protocol
  Scenario: Plain transfer identity signing remains an explicit capability gap
    Given the locked wallet transfer path cannot attach the required BAP identity signature
    When OwnWord requests a transfer that requires transaction identity proof
    Then the operation remains unsupported until a reviewed signing path is verified
    And the application does not add a re-inscription or private protocol to bypass the limitation

  @SUP04
  Scenario: Wallet rejection is shown as a real error
    Given the wallet rejects or cancels an operation before submission
    When the wallet result reaches the application
    Then the interface shows the wallet error or cancellation
    And no Review snapshot Journal or recovery material is written
    And Content drafts remain available by BAP identity

  @SUP05
  Scenario: Synchronization failure does not create a frontend recovery flow
    Given the wallet returned a signed transaction
    And the OwnWord synchronization endpoint returns a non-200 response
    When the application handles the response
    Then it shows the backend error and TxID when available
    And it does not save rawTx Action references or an operation Journal
    And it does not offer same-TxID retry continue or unknown recovery

  @SUP06
  Scenario: Identical transaction synchronization is idempotent by TxID
    Given a transaction has already been synchronized
    When the same raw transaction and expected BAP ID are synchronized again
    Then synchronization returns the existing receipt
    And no duplicate verified publication fact is created

  @SUP06
  Scenario: Reusing a TxID with different content is rejected
    Given a TxID already refers to specific signed content
    When a different raw transaction or author is submitted with that TxID
    Then the backend returns OPERATION_CONFLICT
    And the original transaction evidence remains unchanged

  @SUP07
  Scenario: Transaction existence is distinct from acceptance and mining
    Given a submitter returns HTTP success and a TxID
    When the application derives transaction state
    Then network acceptance and main-chain mining remain independent evidence conclusions
    And business publication waits for its own Contracts conditions

  @SUP07 @proof
  Scenario: Missing chain evidence remains missing
    Given a published transaction has no local network acceptance confirmation or block observation
    When its proof is displayed
    Then missing fields are shown as unavailable or omitted
    And the application does not infer mining confirmation from publication success

  @SUP07 @requires-indexer
  Scenario: Reorganization can downgrade current chain conclusions
    Given a transaction was observed in a particular block
    And that block no longer belongs to the verified main chain
    When chain evidence is refreshed
    Then confirmations and affected public projections are recalculated
    And the old observations and original transaction are retained

  @SUP08 @SUP09
  Scenario: Wallet ordinal inventory is not public history
    Given listOrdinals returns outputs managed by the current wallet
    When a visitor queries an ordinal transaction or its transfer history
    Then the application uses public transaction and ordinal query ports
    And wallet tracking identifiers are not used as public origins or global numbers

  @SUP09
  Scenario: An ordinal successor is resolved by continuity across multiple outputs
    Given a spending transaction contains several one-satoshi outputs
    When the query resolves the successor of a particular ordinal
    Then it verifies the relevant input and sat continuity
    And it does not select the first one-satoshi output by position alone

  @SUP09
  Scenario: Missing history or interrupted pagination remains partial
    Given only part of an ordinal spending chain or owner stream is available
    When the query returns the observed records
    Then the result includes PARTIAL coverage and its continuation or missing boundary
    And it does not claim the current owner or a complete history

  @SUP10
  Scenario: OrdFS sequence does not supply a global inscription number
    Given metadata contains sequence score or blockIdx but no verified global number
    When an artifact summary is assembled
    Then the inscription number remains unresolved
    And the raw metadata fields keep their original meanings

  @SUP01 @SUP07 @SUP09
  Scenario: Simulated evidence is isolated from live chain conclusions
    Given an operation completed in broadcast-mock scope
    When the application switches to mainnet
    Then the simulated wallet and chain receipts cannot establish a live publication or asset fact
    And live observations are queried and verified independently
