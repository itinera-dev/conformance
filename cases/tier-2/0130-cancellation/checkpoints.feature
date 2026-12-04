@tier-2 @proposal-0130 @proposal-0133
Feature: A journey cancelled while none of its own code is running
  Checks proposal 0130 (cancelling a journey): when the caller triggers the
  journey's cancellation token after `journey_started`, the journey stops at
  the next checkpoint. What comes after that checkpoint does not run: no
  further step or attempt, outcome hook, rescue, before hook or workflow hook.
  The after hooks of proposal 0133 not yet called run with the ending
  `cancelled`, `journey_cancelled` names the checkpoint and is the last event,
  and `run` ends as the language's cancellation does. The runner cancels in
  reaction to an event: the token is triggered before the recording reporter
  returns from it, so the journey cannot pass its next checkpoint first.

  Scenario: A journey cancelled right after a step succeeds still reports the success, but commits nothing and runs no outcome hook, only the after hooks
    Given the step policies and their hooks:
      | policy | hook            |
      | tx     | after attempt   |
      | tx     | after step      |
      | tx     | on step success |
    Given the workflow policies and their hooks:
      | policy | hook                |
      | audit  | after journey       |
      | audit  | on workflow success |
    Given the hooks request:
      | policy | hook          | request |
      | tx     | after attempt | ending  |
      | tx     | after step    | ending  |
      | audit  | after journey | ending  |
    Given a workflow "orders" with the policies "audit" and the steps:
      | step   | policies | outcome |
      | charge | tx       | success |
      | ship   |          | success |
    And step "charge" contributes "receipt" = "R-1"
    And the caller cancels the journey on "step_succeeded" of "charge"
    When the workflow runs
    Then the events include, in order:
      | event             | step   | attempt | policy | hook          | checkpoint             |
      | step_succeeded    | charge | 1       |        |               |                        |
      | hook_called       | charge | 1       | tx     | after attempt |                        |
      | hook_called       | charge |         | tx     | after step    |                        |
      | hook_called       |        |         | audit  | after journey |                        |
      | journey_cancelled | charge | 1       |        |               | after the step returns |
    And the last event is "journey_cancelled"
    And the hooks received:
      | policy | hook                | calls | endings   |
      | tx     | after attempt       |       | cancelled |
      | tx     | after step          |       | cancelled |
      | audit  | after journey       |       | cancelled |
      | tx     | on step success     | 0     |           |
      | audit  | on workflow success | 0     |           |
    And no contribution of "receipt" was committed
    And step "charge" ended as abandoned after 1 attempts
    And step "ship" ended as not executed after 0 attempts
    And the run ended as cancelled

  Scenario: When the journey is cancelled right after an attempt fails, the after attempt hook still receives its reason and contributions
    Given the step policies and their hooks:
      | policy | hook          |
      | tx     | after attempt |
    Given the hooks request:
      | policy | hook          | request        | key     | type   | optional |
      | tx     | after attempt | failure reason |         |        | yes      |
      | tx     | after attempt | step data      | receipt | string | yes      |
    Given a workflow "orders" with the steps:
      | step   | policies |
      | charge | tx       |
    And step "charge" attempts:
      | attempt | outcome | code     | message | details | contributes        |
      | 1       | failure | declined | no      | {}      | {"receipt": "R-1"} |
    And the caller cancels the journey on "step_failed" of "charge"
    When the workflow runs
    Then the hook "after attempt" of policy "tx" received the failure reason with code "declined", message "no" and details {}
    And the hook "after attempt" of policy "tx" received step data "receipt" = "R-1"
    And the run ended as cancelled

  Scenario: A journey cancelled right after a failed attempt does not retry it
    Given a step policy "tx" defines the hook "on step retry"
    Given a workflow "orders" with the steps:
      | step   | policies |
      | charge | tx       |
    And the workflow lists the reporters "trace"
    And step "charge" allows 2 retries
    And step "charge" attempts:
      | attempt | outcome | code        |
      | 1       | failure | unreachable |
    And the caller cancels the journey on "step_failed" of "charge"
    When the workflow runs
    Then the events include, in order:
      | event             | step   | attempt | checkpoint             |
      | step_failed       | charge | 1       |                        |
      | journey_cancelled | charge | 1       | after the step returns |
    And the hook "on step retry" of policy "tx" was not called
    And the reporter "trace" did not receive the event "step_retrying"
    And the reporter "trace" received the event "attempt_started" 1 times
    And the run ended as cancelled

  Scenario: A journey cancelled once a retry is decided starts no further attempt
    Given a workflow "orders" with the steps:
      | step   |
      | charge |
    And the workflow lists the reporters "trace"
    And step "charge" allows 2 retries
    And step "charge" attempts:
      | attempt | outcome | code        |
      | 1       | failure | unreachable |
    And the caller cancels the journey on "step_retrying" of "charge"
    When the workflow runs
    Then the events include, in order:
      | event             | step   | checkpoint     |
      | step_retrying     | charge |                |
      | journey_cancelled | charge | before attempt |
    And the reporter "trace" received the event "attempt_started" 1 times
    And step "charge" ended as abandoned after 1 attempts
    And the run ended as cancelled

  Scenario: A journey cancelled once a rescue is decided does not run the rescue step
    Given a workflow "orders" with the steps:
      | step   |
      | charge |
    And step "charge" has a rescue step
    And step "charge" attempts:
      | attempt | outcome | code    |
      | 1       | failure | expired |
    And step "charge_rescue" succeeds
    And the caller cancels the journey on "step_rescuing" of "charge"
    When the workflow runs
    Then the events include, in order:
      | event             | step   | checkpoint    |
      | step_rescuing     | charge |               |
      | journey_cancelled | charge | before rescue |
    And step "charge_rescue" was built 0 times, each time as a new instance
    And the run ended as cancelled

  Scenario: A journey cancelled just before a success hook does not call it, and the step stays succeeded, its after step hooks run only once
    Given the step policies and their hooks:
      | policy | hook            |
      | tx     | after step      |
      | tx     | on step success |
    Given a workflow "orders" with the steps:
      | step   | policies | outcome |
      | charge | tx       | success |
    And step "charge" contributes "receipt" = "R-1"
    And the caller cancels the journey on "contribution_committed" of "charge"
    When the workflow runs
    Then the events include, in order:
      | event                  | step   | policy | hook       | checkpoint  |
      | hook_called            | charge | tx     | after step |             |
      | contribution_committed | charge |        |            |             |
      | journey_cancelled      |        |        |            | before hook |
    And the hooks received:
      | policy | hook            | calls |
      | tx     | after step      | 1     |
      | tx     | on step success | 0     |
    And step "charge" ended as succeeded after 1 attempts
    And the run ended as cancelled

  Scenario: A journey cancelled just before a failure hook does not call it, and the step stays failed, its after step hooks run only once
    Given the step policies and their hooks:
      | policy | hook            |
      | tx     | after step      |
      | tx     | on step failure |
    Given a workflow policy "audit" defines the hook "on workflow failure"
    Given a workflow "orders" with the policies "audit" and the steps:
      | step   | policies |
      | charge | tx       |
    And step "charge" attempts:
      | attempt | outcome | code     |
      | 1       | failure | declined |
    And the caller cancels the journey on "step_given_up" of "charge"
    When the workflow runs
    Then the events include, in order:
      | event             | step   | policy | hook       | checkpoint  |
      | step_given_up     | charge |        |            |             |
      | hook_called       | charge | tx     | after step |             |
      | journey_cancelled |        |        |            | before hook |
    And the hooks received:
      | policy | hook                | calls |
      | tx     | after step          | 1     |
      | tx     | on step failure     | 0     |
      | audit  | on workflow failure | 0     |
    And step "charge" ended as failed after 1 attempts
    And the run ended as cancelled

  Scenario: A journey cancelled before a step's turn leaves that step not executed, and none of its hooks run
    Given the step policies and their hooks:
      | policy | hook            |
      | done   | on step success |
      | tx     | before step     |
      | tx     | after step      |
    Given a workflow "orders" with the steps:
      | step   | policies | outcome |
      | charge | done     | success |
      | ship   | tx       | success |
    And the caller cancels the journey on "hook_called" of "charge"
    When the workflow runs
    Then the events include, in order:
      | event             | step   | policy | hook            | checkpoint  |
      | hook_called       | charge | done   | on step success |             |
      | journey_cancelled |        |        |                 | before step |
    And the hooks received:
      | policy | hook        | calls |
      | tx     | before step | 0     |
      | tx     | after step  | 0     |
    And the policy "tx" was built 0 times
    And step "ship" ended as not executed after 0 attempts
    And the run ended as cancelled

  Scenario: A journey cancelled as an attempt starts, before anything is built, runs only the after hooks of the policies already built
    Given the step policies and their hooks:
      | policy | hook           |
      | tx     | before attempt |
      | tx     | after attempt  |
      | lock   | before step    |
      | lock   | after step     |
    And the hook "after step" of policy "lock" requests its ending
    Given a workflow "orders" with the steps:
      | step   | policies | outcome |
      | charge | tx, lock | success |
    And the workflow lists the reporters "trace"
    And the caller cancels the journey on "attempt_started" of "charge"
    When the workflow runs
    Then the events include, in order:
      | event             | step   | attempt | policy | hook       | checkpoint      |
      | attempt_started   | charge | 1       |        |            |                 |
      | hook_called       | charge |         | lock   | after step |                 |
      | journey_cancelled | charge | 1       |        |            | before building |
    And the reporter "trace" did not receive the event "step_succeeded"
    And the hooks received:
      | policy | hook           | calls | endings   |
      | tx     | before attempt | 0     |           |
      | tx     | after attempt  | 0     |           |
      | lock   | after step     |       | cancelled |
    And step "charge" was built 0 times, each time as a new instance
    And step "charge" ended as abandoned after 1 attempts
    And the run ended as cancelled

  Scenario: A journey cancelled while a rescue step runs abandons the rescue step, and the cancellation names it and the step it rescues
    Given a workflow "orders" with the steps:
      | step   |
      | charge |
    And the workflow lists the reporters "trace"
    And step "charge" has a rescue step
    And step "charge" attempts:
      | attempt | outcome | code    |
      | 1       | failure | expired |
    And step "charge_rescue" succeeds
    And the caller cancels the journey on "step_succeeded" of "charge_rescue"
    When the workflow runs
    Then the events include, in order:
      | event             | step          | rescue        | checkpoint             |
      | step_succeeded    | charge_rescue |               |                        |
      | journey_cancelled | charge        | charge_rescue | after the step returns |
    And the reporter "trace" did not receive the event "step_rescued"
    And step "charge_rescue" ended as abandoned after 1 attempts
    And the run ended as cancelled
