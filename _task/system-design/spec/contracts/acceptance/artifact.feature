# Source: spec/prd/v0.3.0/设计文档v0.3.0-20260918-215142.md; updated by spec/domain/artifact/决策记录-OwnWord-Binding协议-v0.1.0-20261205-174000.md
# Status: needs-review; OwnWord Binding protocol direction accepted on 2026-12-05, but encoding/verifier and implementation are not verified. Transfer is deferred to v0.1.1.
@artifact @contract @draft
Feature: Identity Artifact current binding eligibility
  As an OwnWord identity holder
  I can set an Artifact as Current with verifiable OwnWord Binding evidence

  Scenario: Inscription number has not been assigned
    Given the Wallet controls an Artifact with no verified Inscription Number
    When the user sets that Artifact as Current
    Then the application must create and verify a valid OwnWord Binding
    And the Artifact must become Current while showing that the number is pending

  Scenario: Current binding cannot be inferred from asset ownership alone
    Given an Artifact has a known current owner
    And no valid IdentityNFTBinding can be verified
    When a visitor resolves the Artifact's associated BAP identity
    Then the application must not infer a BAP ID from the owner
    And the Artifact can still be displayed without a current associated identity

  Scenario: Transfer invalidates the previous Current binding
    Given an Artifact is Current for BAP identity A
    When the Artifact is transferred to a different owner and the transfer is observed
    Then the previous Binding becomes historical
    And the digital ID no longer resolves to A as its current association
