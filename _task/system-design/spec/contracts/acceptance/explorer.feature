# Sources: Explorer 核心认知 §6.1/§7/§10/§11; Explorer/Find v1.0.0 前端设计; Content/Social Contracts
# Review: needs-review. Design assertions only; execution evidence belongs to acceptance reports.
@explorer @v1_0_0 @draft
Feature: Explorer presents verifiable public content and exact lookup results

  @EX-01 @find
  Scenario: Exact BAP ID lookup can be copied and used for relationships
    Given a published Identity has no Artifact
    When a visitor searches its full BAP ID
    Then the Identity is found and the full BAP ID can be copied
    And the Identity can be used as a Relationship target

  @EX-02 @public-homepage
  Scenario: Author stream merges content reposts media and tags
    Given an author has published Markdown media and reposts
    When a visitor opens the author homepage
    Then the server merged stream shows content and repost cards in order
    And media appears in the matching type filter
    And tags link to public tag results

  @EX-03 @public-detail
  Scenario: Public detail combines media tags social actions and comments
    Given a published media or Markdown item has tags likes reposts and comments
    When a visitor opens its public detail
    Then media tags Proof and social summary are visible
    And the comment tree shows at most three levels with the third read-only
    And resource failure does not hide the article text or signature result

  @EX-04 @find
  Scenario: Find uses the identity detail geometry and exact lookup states
    Given the Find page is open at 1440 390 or 320 pixels
    Then the 1440 content axis is 960 pixels
    And the 390 and 320 layouts are full width without horizontal overflow
    And the result identity uses the identity detail type scale
    And long BAP IDs do not overflow
    And found unassociated unverified not-found invalid and service-error results remain distinct

  @EX-05 @read-failure
  Scenario: Public read failures are not presented as empty or complete results
    Given a public stream detail or comment request fails
    When the page renders the failure
    Then loaded content remains visible where possible
    And the page shows an error or incomplete coverage notice
    And it does not display fabricated zero counts or a complete tree

  @EX-06 @navigation
  Scenario: Return navigation preserves the public list context
    Given a visitor opened content from a filtered author stream or tag result
    When the visitor returns from the detail
    Then the original list filter and scroll position are restored
    And browser history is not treated as business state
