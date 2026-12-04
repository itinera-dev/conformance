# Conformance case format

Conformance cases are written in Gherkin, as `.feature` files, and run by Cucumber in each language: cucumber-rs for Rust, cucumber-js for TypeScript, Cucumber-JVM for Kotlin and Java. Each language implements the step definitions once; the cases are shared by every language.

This document is the contract for writing cases. The sentences a case may use are listed in [STEPS.md](STEPS.md).

## Status

Final for version 0.1 of the specification, agreed in [#5](https://github.com/itinera-dev/conformance/issues/5).

## Rules

1. **Only catalogued sentences.** Every `Given`, `When`, `Then`, `And` and `But` line uses a sentence from [STEPS.md](STEPS.md), with its parameters. A sentence outside the catalogue is an error, not an extension. A new sentence is added to the catalogue in the same pull request as the first case that needs it, with its exact meaning.
2. **Scripted steps, not business steps.** The steps of a workflow under test are test steps whose behaviour the scenario dictates: what they request, what they contribute, and how each attempt ends. The same holds for policies and adapters.
3. **The trace is the event stream.** Behaviour is checked by comparing the events the engine emitted, recorded by a reporter, with a table. Other `Then` sentences check the journey's result, which is also observable. A workflow refused before any journey exists has no event stream: its trace is the refusal, the error listing every violation that building the workflow (through the language's builder, while the runner runs) or admitting it returns, and the runner checks that error directly.
4. **One behaviour per scenario.** A scenario checks one rule of the specification. Its name states the rule in plain words.
5. **Cite the source.** The feature's description names the proposal and, once it exists, the section of the specification it checks.
6. **Screen-reader friendly.** Plain sentences and simple tables. No ASCII art, no decorative characters.
7. **A complete stream to read.** A scenario that uses the default dispatcher and a sentence about the event stream as a whole lists at least one reporter that never fails, so that sentence has a complete stream to read ("Running the cases in a language", item 3).

## Writing a scenario

Every scenario is written this way, in every tier, from version 0.1.1, which restated tier 1 in this form.

1. **Script, declare, check.** A case scripts only its own test code: steps, hooks, input adapters and service providers, and what each returns, fails with or takes. It declares what that code requests. It checks what the framework supplied in the `Then` part, and never scripts it.
2. **Define, then bind.** The `Given` part first defines the building blocks: the step policies and their hooks, the workflow policies and theirs, what the hooks request, the input adapters and the service providers. Then the workflow binds them, with its policies and its steps, each step with its policies, inputs, services and outcome, followed by the bindings of its input adapters and service providers. Then come the workflow's settings, each step's settings and script, step by step in declaration order, and last the caller and the runner, such as a cancellation or the recording reporter of test support. A feature with a `Background` keeps the workflow there, and its scenarios define their building blocks after it. Each building block opens with `Given`: an input adapter, a service provider, the step policies, the workflow policies, what the hooks request, and the workflow; the sentences that continue a block, and everything after the workflow, use `And`.
3. **One fact per row.** A table has one row per hook, request, step or attempt, so a cell holds a list only where a row cannot say it, such as a step's inputs. A table's columns are those its sentence defines, and a scenario writes only the columns it uses. An empty cell adds or checks nothing; `none` means answered absent.
4. **Tables from two up.** A single fact of a kind keeps its sentence; two or more go in that kind's table. Input adapters and service providers are the exception: each fact is a sentence, defining them before the workflow and binding them after it, such as `the input adapter "prices" returns 42 when step "charge" requests "amount"` and `the workflow binds the input adapter "prices" to the steps "charge"`.

## Layout

- `cases/tier-N/NNNN-short-name/` holds the cases of one proposal, where `NNNN` is the proposal's number.
- One `.feature` file per topic of the proposal, named after the topic, for example `data-from-the-workflow.feature`.

## Tags

Every feature carries:

- `@tier-N`: the tier it belongs to;
- `@proposal-NNNN`: the proposal it checks.

A scenario added to settle a spec defect also carries `@spec-defect-NNNN`, the number of the defect issue in `spec`, so the correction can be traced. It lives with the cases of the proposal whose text it clarifies.

A scenario added or changed by an amendment lives with the cases of the proposal it amends and also carries the amendment's `@proposal-NNNN`.

A feature or scenario that needs a capability also carries:

- `@capability-sync` or `@capability-async`: the execution mode it requires;
- `@capability-testing`: test support (proposal 0108), which a language claims as the capability `testing`;
- `@capability-value-conversions`: value conversions (proposal 0113), which a language claims as the capability `value-conversions` when its executor calls, while a journey runs, code the application supplies or customises to turn its objects into values, or values into its types, or to check them; any other language does not claim it;
- a tag for a rule a language may make impossible to express (proposal 0054): `@invalid-lifecycle`, `@role-not-provided`, `@mode-not-accepted`, `@non-value`, `@late-handle`, `@bag-write` (proposal 0091), `@rescue-skip` (proposal 0003), `@journey-scope-request` or `@no-instance` (proposal 0095), `@undeclared-handles` or `@fake-service-type` (proposal 0108), `@attempt-zero`, `@attempt-negative` or `@attempt-fraction` (proposal 0119), `@unexpected-result`, `@non-string-journey-id` or `@empty-journey-id` (proposal 0122), `@pending-not-declared`, `@rescue-pending`, `@negative-delay` or `@fractional-duration` (proposal 0134), `@dropped-journey`, `@asynchronous-drop-hook` or `@language-checkpoint` (proposal 0130); a language that has no language checkpoints excludes `@language-checkpoint` this way, and its tech spec says so;
- other capability tags as later tiers add them.

A language runs every scenario whose proposals are all listed in its manifest (see below), excluding capabilities it does not claim, and every one must pass. When a language moves to cases holding a new amendment, everything else keeps running, and the amendment's scenarios wait until it is listed. Listing an amendment is how a language declares it implemented: from that pull request on, its scenarios run with everything already listed. It claims tier N of a specification version once every proposal of tiers 1 to N is listed, except a proposal whose every scenario needs a capability it does not claim, such as proposal 0108 (test support) for a language that does not claim `testing`, or proposal 0113 (value conversions) for one that does not claim `value-conversions`: such a proposal is listed only by a language that claims its capability.

## Values and types

- **Keys** are strings, written in double quotes.
- **Values** are written as JSON: `"text"`, `42`, `4.5`, `true`, `null`, `[1, 2]`, `{"a": 1}`.
- **Types** use this neutral vocabulary: `string`, `integer`, `number`, `boolean`, `list`, `object`. A language maps each to its own types in its step definitions.
- **Service types** are test interfaces defined in [STEPS.md](STEPS.md), "Services": `labeller` and `meter` (proposal 0095), with two implementations of `labeller`, `first labeller` and `second labeller` (proposal 0104).
- **Converted types** are types of the runner's own whose value conversions are scripted, defined in [STEPS.md](STEPS.md), "Value conversions": `throwing record` and `rejected record` (proposal 0113). They are written where a type is, and only in scenarios tagged `@capability-value-conversions`.
- **Numbers.** A JSON number written without a fraction or an exponent, such as `42`, is an `integer`. Any other JSON number, such as `4.5` or `4.0`, is a `number`.
- **Cases MUST NOT depend on whether an `integer` is also a `number`.** No case requests `number` for an integer value, or `integer` for a non-integer value, and expects either success or `wrong type`: languages differ on it. A wrong-type scenario uses types that differ in every language, such as `string` against `integer`.

## Events

Event tables use one row per event. The column `event` is required; any of these columns may be added, and **an empty cell is not compared**:

- `step`, `attempt`: the step and attempt the event concerns;
- `key`: the data key it concerns; for a `journey_aborted` on a hook's or a rescue step's request for the failure reason or the error, `failure reason` or `error` (spec#92, proposal 0003);
- `code`: the reason code it carries, for events about a failure, a skip or an abort;
- `policy`, `hook`, `lifecycle`: for events from or about a hook; `lifecycle` is the lifecycle returned, or `none`; for a `before step`, `bypass` when it bypassed its step (proposal 0133);
- `adapter`: the input adapter an event names;
- `provider`: the service provider an event names, or that emitted a `journey_*` event (proposal 0095);
- `implementation`: the implementation a `service_provided` names, written as the name of an implementation in [STEPS.md](STEPS.md), "Services", such as `second labeller`; the runner compares the event's implementation with the name its language gives that implementation's type, since the format of that name is the language's own (proposal 0104);
- `source`: who made a contribution, or set an entry of global metadata: the step's name, or the policy and hook as `policy, hook` (proposal 0102);
- `cause`: the cause carried by a decision event, such as `retries exhausted`;
- `rescue`: the rescue step a `step_rescuing` or `step_rescued` names (proposal 0003);
- `decided by`: who took a decision: `default`, or the policy and hook as `policy, hook`;
- `message`, `data`: for events emitted by steps, hooks and service providers; `data` is JSON, or `none` for an event that carries no data. `data` is also the data a `service_provided` carries (proposal 0104).
- `pass`, `steps`: the pass a `pass_started` starts, `ordered` or `scheduled`, and the steps an event lists, separated by commas in declared order: for a `pass_started` the steps still pending or waiting, for a `step_waiting` the steps it waits for that are not done (proposal 0134);
- `nbf`, `nbf at`, `weight`, `deferrals left`, `deadline`: the nbf delay in milliseconds, the time it falls at, the weight, how many deferrals are left and the time of the deadline, as a `step_deferred` carries them; `nbf at` is also the nbf a `step_selected` carries (proposal 0134);
- `status before`, `round`, `effective weight`, `lifted from`, `over`: what a `step_selected` carries: the step's status before, `Pending` or `Waiting`, its round, its effective weight, the step it took that weight from, and the other eligible steps it was chosen over, separated by commas in declared order; `status before` is also what a `step_abandoned` carries (proposal 0134);
- `until`: the time a `journey_waiting` waits until, whose `step` is the step that becomes eligible then (proposal 0134);
- `ending`: the journey's ending a `step_abandoned` carries (proposal 0134);
- `hint`: the hint a `step_pending` carries, as JSON (proposal 0134);
- `limit`: for a `step_given_up` with the cause `pending exhausted`, `budget` or `deadline` (proposal 0134);
- `timeout`, `taken`: the attempt timeout and the time taken, in milliseconds, that an `attempt_timed_out` carries, and the journey timeout a `journey_timed_out` carries (proposal 0135);
- `checkpoint`: the checkpoint a `journey_cancelled` or a `journey_timed_out` (proposal 0135) names; its `step` and `attempt` are the step that was running or waited for and its attempt, its `rescue` the rescue step that was running, and its `steps` the steps that became `Abandoned` (proposal 0130);
- `timestamp`: the event's timestamp, from the executor's clock, in ISO 8601 in UTC (proposal 0134);
- `error`: the message of the error a `journey_failed` or `journey_aborted` carries (proposal 0083), or that a `before_hook_failed` or `after_hook_failed` records (proposal 0133). An error's message is the language's own text for it; for a failure scripted with a message, exactly that message.

Two sentences compare them:

- "the events include, in order" checks that these events appear in this order, possibly with others in between;
- "the events are exactly" checks the complete stream.

Event names are those of the engine catalogue of proposal 0011 (Events), as amended by proposals 0040, 0003, 0095, 0102, 0133, 0134, 0130 and 0135, and the `step_*` and `journey_*` events steps, hooks and service providers emit.

## Versions of the cases

This repository is tagged with the specification's versions, in three parts, for example `v0.1.0`. The cases at a tag never change, and a tag is never moved.

- **Release candidates.** Until a version is proven by a first implementation passing all its cases, each change to the cases is released as a new candidate: `v0.1.0-rc.1`, `v0.1.0-rc.2`, and so on. Implementations pin the latest candidate.
- **Proven.** The version is then tagged `v0.1.0`, here and in the specification.
- **Afterwards.** Corrections of spec defects, and restatements of the cases that change no case's meaning, are released as patch versions, such as `v0.1.1`, and accepted proposals as minor versions, such as `v0.2.0`. A restatement keeps every feature file's path and every scenario's name. See "The behaviour specification" in the specification's [PROCESS.md](https://github.com/itinera-dev/spec/blob/main/PROCESS.md).
- **Corrections without cases.** A defect correction that no conformance runner can observe has no cases (the specification's PROCESS.md, "The life of a defect", item 3), so a release cannot claim its patch by passing the cases. Such corrections are listed in `corrections-without-cases.json` at the root of this repository, which maps each version to the numbers of its defect issues in `spec`, for example `{ "v0.1.2": [150] }`. The file is added with the first such correction, is part of the version it is tagged with, and only grows. The release claims check of [itinera-dev/actions](https://github.com/itinera-dev/actions) reads it at each conformance tag a release claims, and refuses a claim whose patches, from the version after the cases the release pinned up to the tag claimed, hold any.
- **Sentences are never removed.** A sentence, a table's column or a value, once released in STEPS.md, stays there in every later version with the same meaning, even when newer cases no longer use it. A language's runner on `main` checks the cases of every version its releases still claim, so it must still read the sentences of those versions.

## Running the cases in a language

Each language repository runs the cases as its conformance tests.

A repository may hold more than one language over one implementation, such as Kotlin and Java on the JVM. Each language it holds is then a language of its own in this format: it has its own manifest, runner, command and report, it lists its own proposals and claims its own tiers and capabilities, and it has its own row in the compatibility table. Each language has a name of lower-case letters, digits and hyphens, starting with a letter, such as `kotlin` or `java`. Its manifest is `conformance-<language>.json`, except that one language may keep the plain `conformance.json`. Items 1 to 4 say `conformance.json` for whichever manifest is the language's.

1. **A manifest**, `conformance.json` at the root of the language repository, states:
   - `cases`: the tag of this repository it runs against, for example `v0.1.0`;
   - `proposals`: the numbers of the proposals it implements, for example `[2, 8]`. A proposal is listed by the pull request that completes it, which also closes the language's implementation issue for it; from then on its cases run on every pull request. The tier the language claims follows from this list;
   - `capabilities`: the capabilities it claims, for example `["sync", "async", "testing"]`;
   - `impossible`: the rules the language makes impossible to express (proposal 0054), as a map from each excluded tag to the scenarios it excludes, each with the test in the language's own suite that proves the rule cannot be expressed:

     ```json
     "impossible": {
       "invalid-lifecycle": [
         {
           "feature": "cases/tier-1/0010-hooks-lifecycles-and-roles/order-and-lifecycles.feature",
           "scenario": "A lifecycle a hook may not return aborts the journey",
           "proof": { "test": "success_hook_cannot_return_retry", "file": "tests/compile_fail/lifecycle.rs" }
         }
       ]
     }
     ```

     Every scenario carrying an excluded tag at the pinned `cases` tag MUST have an entry, and every entry MUST name a scenario that exists there. The language's own CI runs the proving tests.
2. **A runner** in the language repository holds the step definitions for every sentence in [STEPS.md](STEPS.md) and runs the cases with that language's Cucumber implementation. The runner builds each scenario's workflow programmatically, while the program runs, from the scenario's sentences and tables, using the language's public API for constructing workflows; scripted test steps declare their inputs, contributions and outcomes the same way. How a language's own declarative syntax, such as annotations or macros, maps onto that API is tested in the language's own test suite, not here. It is started by one command, documented in the language repository, and:
   - reads the cases from the directory named by the environment variable `ITINERA_CONFORMANCE_CASES`;
   - runs only the scenarios selected by the Cucumber tag expression in `ITINERA_CONFORMANCE_TAGS`;
   - writes a Cucumber JSON report to the file named by `ITINERA_CONFORMANCE_REPORT`, holding only the scenarios that ran;
   - exits with a failure when any selected scenario fails.
3. **The recorder.** The runner gives the executor a dispatcher factory whose dispatchers hold its recording reporter, from which every `Then` sentence about events reads (proposal 0063). When a scenario says the executor uses its default dispatcher, the runner gives no factory, and the scenario's sentences read the reporters the workflow lists. A sentence about one reporter reads that reporter. A sentence about the event stream as a whole, such as an event table, "the last event is", "no event carries the message", "no contribution of ... was committed" or a step's status, reads the stream of the first reporter the workflow lists that never failed: a reporter that failed on any event, `journey_aborted` included, does not count, since it stops receiving events (proposal 0081). A reporter that never failed received every event of the journey. A recording reporter also records every entry of global metadata it receives, in order with the events (proposal 0102). If every listed reporter failed, the scenario is an error in the case, which the runner reports as such, not as a failure of the implementation.

   A scenario tagged `@capability-testing` also reaches its language's test support (proposal 0108): its recording reporter, its fake providers, its scripted runs and its recorders, through the sentences of the "Test support" section of [STEPS.md](STEPS.md). Those sentences read only what the test support kept, and every other sentence keeps the meaning above.
4. **The `run-conformance` action** from [itinera-dev/actions](https://github.com/itinera-dev/actions) reads the manifest, downloads the cases at the pinned tag, builds the tag expression (the scenarios whose proposals are all listed, without capabilities the language does not claim and without its `impossible` tags), sets the three variables and runs the language's command. Before running, it fails if a scenario carrying an excluded tag has no entry in `impossible`, or if an entry names a scenario that does not exist at the pinned tag. In a repository holding several languages, it runs once for each, told which manifest to read and which language's name to give the report.
5. **The report** is the Cucumber JSON and, next to it, an exclusions file the action writes from the manifest: for every excluded scenario, its feature, its name, its tag and its proof. The runner never writes it. Together they are the conformance report a release carries, and the compatibility table reads both, so it tells a scenario excluded with proof from one that was skipped or never run.

   In a repository holding one language, the two files are `cucumber.json` and `exclusions.json`. In a repository holding several, each language's files carry its name, `cucumber-<language>.json` and `exclusions-<language>.json`, such as `cucumber-kotlin.json` and `exclusions-java.json`, even for the language whose manifest keeps the plain name, so that a release carries every language's report side by side.

## When the cases run

- **On every pull request** in a language repository, as a required check, for the proposals already listed. A pull request that breaks a finished proposal cannot be merged, while work on a proposal not yet listed merges freely.
- **Moving to newer cases** is a pull request that changes `cases` in the manifest. Until a language passes the newer cases, only that pull request is affected.
- **On every release** of a language, as a gate: if any case fails, there is no release. A release that passes carries its conformance report as a release asset, which is the proof of what it claims. A release of a repository holding several languages is a release of each of them: it is gated on every language's cases and carries every language's report.

## The scenario pages

This repository publishes its cases on its GitHub Pages site, `https://itinera-dev.org/conformance/`, so that anyone can read a scenario, or link to it, without cloning the repository or signing in to GitHub. The pages are built from the feature files alone, and need no language and no run. [gherkin-glass](https://github.com/marlon-sousa/gherkin-glass) 2 builds them and [gherkin-glass-action](https://github.com/marlon-sousa/gherkin-glass-action) 2 publishes them; their own documents say what a page holds and how it is reached, and this section says only what this repository decides.

1. **One version per tag, and one for `main`.** Every tag, such as `v0.1.1` or `v0.1.0-rc.20`, is a version of the site under `cases/<tag>/`, and `main` is the version under `cases/main/`. A tag's version is published when the tag is pushed and never changes after; `main`'s follows the branch, and its pages say that it is a development version. `cases/` lists the versions: `main`, then the releases, newest first, then the release candidates, newest first, collapsed.
2. **Addresses are gherkin-glass's.** A feature's page, a scenario's anchor and a tag's page are made by gherkin-glass's rules, in its [docs/BEHAVIOUR.md](https://github.com/marlon-sousa/gherkin-glass/blob/main/docs/BEHAVIOUR.md), "Anchors", "Pages" and "Tags", which it changes only in a major version. The scenario "The rescue step's contributions reach the step's second attempt", of `cases/tier-1/0003-rescue-steps/rescuing.feature` at `v0.1.1`, is at `cases/v0.1.1/#tier-1/0003-rescue-steps/rescuing#the-rescue-steps-contributions-reach-the-steps-second-attempt`. Since a patch keeps every path and every scenario's name ("Versions of the cases"), a scenario's address differs between the patches of a version only in its tag. The workflows use gherkin-glass-action by its major version, `v2`, which builds with gherkin-glass 2 only and keeps a breaking change for its next major version, so an address changes only when this repository moves to a new one.
3. **What a version shows.** A page per feature file, a folder page per tier and per proposal, a page per tag listing every scenario that carries it, such as `@proposal-0010`, the step sentences, and search. Each feature's page links to its file on GitHub at that version, and lists the same page in the other versions. Every `@proposal-NNNN` and `@spec-defect-NNNN` also links to issue NNNN of the [specification](https://github.com/itinera-dev/spec). Each version's `assets/anchors.json` maps every scenario to its page and anchor, so that other programs, such as the compatibility table, link to a scenario without making its anchor.
4. **A preview for each pull request.** A pull request from a branch of this repository that adds or changes feature files has a preview of those files alone, at `cases/previews/pr-<number>/`, whose address a comment on the pull request gives; one that changes none has no preview. Each page of a preview says, as a version's does, in which versions it is changed, missing or the same. Search engines are asked not to index it, and it is removed when the pull request closes.
5. **Readable by everyone.** The pages meet gherkin-glass's accessibility rules, its docs/BEHAVIOUR.md, "Accessibility", which its own checks enforce. They need JavaScript: each page is drawn in the browser from the site's data.
6. **Published one version at a time.** Pages serves the branch `gh-pages`. Its folder `cases/` belongs to gherkin-glass-action, which adds each version beside the others, and its root to the compatibility table. Two workflows here, Pages for the versions and Preview for the pull requests, call the actions and never change `main`. The tags made before these workflows existed are published once, by running Pages by hand.

The compatibility table links every scenario it lists to its anchor on the pages of the cases version its row ran against.

## The compatibility table

This repository publishes a compatibility table on its GitHub Pages site: for every released version of every language, the cases version, the tiers and capabilities claimed, and the scenarios passed for each proposal, each scenario it lists linked to its page ("The scenario pages"). A workflow here rebuilds it from the languages' releases, their attached reports and their manifests at each release's tag, on a daily schedule and on demand, and publishes it to Pages without changing this repository's `main` branch. A release carrying reports named for their languages gives one row for each language, named by the name its files carry. That row's scenarios are read from the language's two files, and its cases version and claim from `conformance-<language>.json` at the release's tag, or from `conformance.json` when the repository has no manifest of that name. A release carrying both plain and named reports is shown as an error, not guessed. The rows of one release share its version and are told apart by their languages.
