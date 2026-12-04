@tier-2 @proposal-0133
Feature: Declaring wrapping hooks
  Checks proposal 0133 (hooks before and after a journey, a step and an
  attempt): any number of the policies attached to a step, or to a workflow,
  may define each of the six hooks, so `hook defined twice` does not apply to
  them, while it still applies to the hooks of tier 1. Every request of an
  after hook must be optional, except the journey ID, roles, the means of
  emitting, the step's name, the attempt number, the ending and the number of
  attempts, which always exist; a required one is the violation `required
  request in after hook`, found when the workflow is built.

  Scenario: Two policies of one step may define the same wrapping hook, and so may two workflow policies
    Given the step policies and their hooks:
      | policy | hook          |
      | tx     | before step   |
      | tx     | after attempt |
      | lock   | before step   |
      | lock   | after attempt |
    Given the workflow policies and their hooks:
      | policy | hook          |
      | audit  | after journey |
      | trace  | after journey |
    Given a workflow "orders" with the policies "audit", "trace" and the steps:
      | step   | policies | outcome |
      | charge | tx, lock | success |
    When the workflow runs
    Then the journey succeeded

  Scenario: Two policies of one step may both define the same wrapping hook, such as after step, but not the same outcome hook, such as the success hook
    Given the step policies and their hooks:
      | policy | hook            |
      | tx     | after step      |
      | tx     | on step success |
      | lock   | after step      |
      | lock   | on step success |
    Given a workflow "orders" with the steps:
      | step   | policies | outcome |
      | charge | tx, lock | success |
    When the workflow is admitted
    Then admission is refused with the violations:
      | violation          |
      | hook defined twice |

  Scenario: An after attempt hook that requires what the step contributed is refused
    Given a step policy "tx" defines the hook "after attempt"
    And the hook "after attempt" of policy "tx" requests step data "receipt" of type string
    Given a workflow "orders" with the steps:
      | step   | policies | outcome |
      | charge | tx       | success |
    When the workflow is admitted
    Then admission is refused with the violations:
      | violation                      |
      | required request in after hook |
    And no journey ID was produced

  Scenario: An after journey hook that requires data from the workflow is refused
    Given a workflow policy "audit" defines the hook "after journey"
    And the hook "after journey" of policy "audit" requests data from the workflow "order" of type string
    Given a workflow "orders" with the policies "audit" and the steps:
      | step   | outcome |
      | charge | success |
    When the workflow is admitted
    Then admission is refused with the violations:
      | violation                      |
      | required request in after hook |

  Scenario: An after step hook that requires the failure reason is refused
    Given the step policies and their hooks:
      | policy | hook       |
      | tx     | after step |
    And the hook "after step" of policy "tx" requests the failure reason
    Given a workflow "orders" with the steps:
      | step   | policies | outcome |
      | charge | tx       | success |
    When the workflow is admitted
    Then admission is refused with the violations:
      | violation                      |
      | required request in after hook |

  Scenario: After hooks may require the step's name, the attempt number, the ending, the number of attempts and the journey ID
    Given the step policies and their hooks:
      | policy | hook          |
      | tx     | after attempt |
      | tx     | after step    |
    Given the hooks request:
      | policy | hook          | request            |
      | tx     | after attempt | step name          |
      | tx     | after attempt | attempt number     |
      | tx     | after attempt | ending             |
      | tx     | after attempt | journey ID         |
      | tx     | after step    | number of attempts |
    Given a workflow "orders" with the steps:
      | step   | policies | outcome |
      | charge | tx       | success |
    And the workflow's ID generator returns "J-1"
    When the workflow runs
    Then the hooks received:
      | policy | hook          | endings   | number of attempts | attempt number | step name | journey ID |
      | tx     | after attempt | succeeded |                    | 1              | charge    | J-1        |
      | tx     | after step    |           | 1                  |                |           |            |
    And the journey succeeded

  Scenario: When data a before attempt hook requires is missing, the journey is aborted and the after attempt hook still runs
    Given the step policies and their hooks:
      | policy | hook           |
      | tx     | before attempt |
      | tx     | after attempt  |
    And the hook "before attempt" of policy "tx" requests data from the workflow "order" of type string
    Given a workflow "orders" with the steps:
      | step   | policies | outcome |
      | charge | tx       | success |
    And the data bag is empty
    When the workflow runs
    Then the events include, in order:
      | event           | step   | policy | hook           | key   | code                  |
      | journey_aborted | charge | tx     | before attempt | order | required data missing |
    And the hook "after attempt" of policy "tx" was called 1 times
    And the journey was aborted with the abort reason "required data missing"
