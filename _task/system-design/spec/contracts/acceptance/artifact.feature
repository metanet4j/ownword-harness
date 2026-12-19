# Sources: Artifact 核心认知 §6.1/§7.6/§7.14/§7.15/§9.4/§11/§12; Contracts-Artifact-v0.3.0; ADR-Artifact Transfer 协议族 v2; ADR-Review无快照
# Review: needs-review. Design assertions only; execution evidence belongs to acceptance reports.
@artifact @v1_0_0 @draft
Feature: Artifact ownership binding and BAP transfer remain verifiable

  @A1
  Scenario: Create initializes owner BAP without automatically binding Current
    Given the current Wallet controls a BAP Identity that creates an Artifact
    When creation succeeds with a valid SIGMA identity signature
    Then the created BAP is the initial ownerBapId
    And no ACTIVE Binding is created automatically
    And the result shows created but not associated with Current

  @A2
  Scenario: Only the current owner BAP can set Current
    Given an Artifact has ownerBapId A
    And BAP B does not own it
    When BAP B attempts to set the Artifact as Current
    Then the backend rejects the operation without changing Current
    When BAP A sets the Artifact as Current
    Then the new Binding becomes ACTIVE and the previous Binding becomes HISTORICAL

  @A3
  Scenario: Transfer selects a recipient BAP and resolves its Artifact address
    Given the current owner BAP controls the Artifact output
    When the owner chooses recipient BAP B
    Then the application resolves B's Artifact address through the Identity endpoint
    And the Review shows the current asset origin outpoint recipient BAP and address
    And the transfer form does not accept a raw recipient address or root address

  @A4
  Scenario: Transfer requires both BAP identity and owner spending signatures
    Given a transfer transaction spends the current Artifact output
    When it lacks a valid BAP identity signature or owner spending signature
    Then the backend rejects it with the corresponding 422 error
    And no transfer ledger row or ownerBapId change is written

  @A5
  Scenario: OWB2 transfer updates ownership immediately after broadcast
    Given a valid OWB2 transfer transaction has been broadcast and submitted for synchronization
    When the backend verifies the canonical payload signatures output and address
    Then ownerBapId becomes the recipient BAP immediately
    And the previous Current Binding becomes HISTORICAL with reason TRANSFERRED
    And the result does not show ownership pending confirmation

  @A6
  Scenario: Inventory includes received assets that are not bound as Current
    Given BAP B has received an Artifact but has not set it as Current
    When BAP B opens inventory
    Then the Artifact appears in held with current null
    And it does not appear in associationHistory for BAP B
    And other held count equals held minus current

  @A7
  Scenario: Legacy BIND migration preserves the current spendable output
    Given a legacy Artifact was created at O0 and bound to O1
    When the preflight and migration complete successfully
    Then ownership derivation walks from O0 to O1 through the migrated BIND movement
    And subsequent BIND REMOVE or TRANSFER uses O1 as the current output
    And a legacy row without sufficient evidence aborts the migration

  @A8
  Scenario: Key rotation does not invalidate historical signatures or ownership
    Given an Artifact output is locked to a previous valid BAP signing address
    And the BAP has rotated to a new current signing address
    When the Wallet can still sign with the historical address and submits a valid transfer
    Then the signature is verified against the BAP key history valid at signing time
    And ownership remains attributed to the same BAP Identity

  @A9
  Scenario: Artifact Review and transfer do not persist recovery state
    Given the user opens an Artifact Review or transfer form
    When the page refreshes or the Wallet account changes
    Then the current input and Review are cleared
    And no Review snapshot Journal rawTx or recovery entry is stored
    And failures show the real Wallet or backend error without a recovery action

  @A10
  Scenario: Unsupported payload versions and conflicting MAP are rejected
    Given an OWB2 payload has an unsupported version
    Or a present MAP conflicts with the canonical payload
    When the backend verifies the transfer
    Then it returns the corresponding 422 error
    And no ownership change is written

  @A04
  Scenario: Artifact status filter uses the prototype S2 Picker layout
    Given the Artifact inventory is open at desktop width
    When the status filter is displayed
    Then it uses the S2 Picker with the same height as the view switch
    And the longest option fits without widening the control beyond the prototype width
