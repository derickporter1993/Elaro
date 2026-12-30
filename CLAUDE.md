# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

Elaro is a Salesforce 2GP managed package (namespace `elaro`, API `66.0`) for compliance monitoring, evidence collection and AI governance. The repo has three surfaces, and each one is validated on its own:

- `force-app/`: the main `elaro` package (about 400 Apex classes and 60 LWCs).
- `force-app-healthcheck/`: the separate `Elaro Health Check` package, a self-contained scanner set (`HealthCheckScanner`, `MFAComplianceScanner`, `ProfilePermissionScanner`, `ToolingApiService`, and so on) with its own logger (`HCLogger`) and permission sets. It does not depend on `force-app`.
- `platform/`: an independent Turborepo TypeScript monorepo (`types` → `sf-client`, `masking` → `cli`). See `docs/architecture/ADR-001-dual-repo-strategy.md`.

Use `sf` only. `sfdx` is removed.

## Commands

```bash
npm ci                      # also installs platform/ deps via postinstall
npm run precommit           # preflight + prettier check + eslint (max 3 warnings) + LWC jest
npm run fmt / npm run lint:fix
npm run test:unit           # LWC Jest (sfdx-lwc-jest); platform/ is excluded
npx jest force-app/main/default/lwc/<component>   # one LWC's tests

# Scratch org (alias elaro-dev, uses config/elaro-scratch-def.json)
npm run org:create && npm run sf:deploy
scripts/orgInit.sh [alias]  # create scratch org + deploy + assign Elaro_Admin permset
npm run sf:deploy:validate  # dry-run deploy

# Apex tests
npm run test:apex                                            # all, with coverage
sf apex run test -o elaro-dev --tests MyClassTest -c -r human -w 10
sf apex run test -o elaro-dev --tests MyClassTest.myMethod -r human -w 10
sf apex run test -o elaro-dev --test-level RunLocalTests --code-coverage --wait 30

# Package structure check (each package directory separately)
sf project convert source --root-dir force-app --output-dir /tmp/elaro-main-mdapi
sf project convert source --root-dir force-app-healthcheck --output-dir /tmp/elaro-hc-mdapi

# AppExchange static scan (same as CI)
sf code-analyzer run --workspace force-app --workspace force-app-healthcheck \
  --rule-selector AppExchange --rule-selector Recommended:Security --output-file /tmp/ca.html

# Platform workspace
cd platform && npm run lint && npm run typecheck && npm run test && npm run build
```

CI (`.github/workflows/elaro-ci.yml`) runs `npm audit`, fmt:check, lint, Jest, Code Analyzer (SARIF upload), a metadata directory check, and the platform build. CI does not deploy to an org or run Apex tests. Run those yourself against an org before you call a change release-ready. Commit messages must use lowercase Conventional Commits (`feat|fix|docs|test|chore|refactor|style|perf|ci|build|merge|security|revert`), per `.husky/commit-msg`.

## Architecture (force-app)

**Layering.** `*Controller` classes are `with sharing`, expose `@AuraEnabled` methods for LWCs, and catch exceptions, log them, and throw `AuraHandledException`. `*Service` and engine classes are `inherited sharing`. `without sharing` is allowed only with a `SECURITY:` justification comment. One example is `ElaroReasoningEngine`, which writes to the `Elaro_Compliance_Graph__b` Big Object.

**Two framework abstractions exist side by side. Check which one a feature uses before you extend it.**

- `IRiskScoringService` is resolved through `ComplianceServiceFactory.getService(framework)`. HIPAA, SOC2, GDPR, CCPA and PCI_DSS are hard-wired in a `switch`. Other frameworks are resolved from config through `Type.forName` on a class name. Implementations extend `ComplianceServiceBase`, which supplies policy loading from `Compliance_Policy__mdt`, gap creation, evidence and audit logging. Subclasses implement `getFrameworkName()`, `evaluateControls()` (which returns `Violation`s) and `getFrameworkMultiplier()`. The factory also returns `IAccessControlService` and `IBreachNotificationService` implementations for each framework.
- `IComplianceModule` (`HIPAAModule`, `SOC2Module`, `GDPRModule`, `FINRAModule`, `AIGovernanceService`) covers controls, scores, gaps and the report blob for each audit package. `OrchestrationService` runs scans across frameworks for the Command Center. It runs them synchronously for up to 5 frameworks and otherwise queues them as Queueables. Results go to `Compliance_Score__c`.

**Metadata-driven rule engine.** `ComplianceOrchestrationEngine` loads a workflow template (`WorkflowTemplateReader`) and runs `ComplianceRuleEvaluator`. That evaluator loads active `Compliance_Rule__mdt` rows and dispatches by evaluation type: `SOQL_QUERY` → `SOQLQueryEvaluator`, `METADATA_CHECK` → `MetadataCheckEvaluator`, `CONFIG_SCAN` → `ConfigScanEvaluator`. Each run writes `Workflow_Execution__c` and `Step_Execution__c` audit records, then `ComplianceScoreAggregator` rolls up the scores. Other behavior is also driven by CMDT: `Compliance_Policy`, `Compliance_Action`, `Correlation_Rule`, `AI_Classification_Rule`, `Assessment_Wizard_Config`, `Elaro_Scheduler_Config`.

**Async framework.** `StepProcessor` is both a `Queueable` and a `Finalizer`. It runs an ordered `List<Step>` that shares one `StepContext`. Step types are `CursorStep`, `DMLStep`, `CalloutStep`, `ComputeStep`, `FlowStep` and `NoOpStep`. A step re-enqueues while `shouldRestart()` is true. Failures are retried with backoff, and a failed step is re-run from the start, so **every Step must be idempotent**. Progress is logged through `StepLog__e`. Settings come from the `Elaro_Async_Framework_Flags__c` hierarchy setting (via `ElaroAsyncFeatureFlags`). Use Queueable or this framework, never `@future`.

**Triggers.** Triggers have no logic. Every trigger is wrapped in `TriggerRecursionGuard.isFirstRun(name)` / `reset(name)` inside a `try`/`finally`, then delegates to a handler (for example `ElaroEventProcessor`, `ElaroConsentWithdrawalHandler`, `ElaroPCIAccessAlertHandler`, `PerformanceAlertEventTriggerHandler`). Most triggers listen on Platform Events. `Elaro_Raw_Event__e` is a generic envelope: `Event_Type__c` holds the type, such as `PCI_ACCESS`, and `Event_Data__c` holds a JSON payload. It exists to stay under the custom-object limit.

**Audit trail and evidence ("court-defensible").** `ElaroGraphIndexer` indexes entity changes into the `Elaro_Compliance_Graph__b` Big Object, using deterministic SHA-256 node hashes so indexing is idempotent. Big Objects can be queried only on indexed fields and cannot use CRUD/FLS APIs, so access to them is controlled through permission sets. `ElaroReasoningEngine` produces explanations (with a minimum confidence of 0.85, plus a fallback) and records human adjudications into that same graph. `BlockchainVerification` anchors `ContentVersion` evidence hashes with an external timestamp service, and `ElaroAuditPackageGenerator` / `ElaroPDFExporter` build the export packages.

**AI governance.** `AIGovernanceService` (an `IComplianceModule` covering the EU AI Act and NIST AI RMF) uses `AIDetectionEngine` to find Einstein and GenAI metadata (`MLPredictionDefinition`, `Bot`, `GenAiFunction`, `GenAiPlanner`, `ConversationVendorInfo`) through the `Salesforce_Tooling_API` named credential. `AIRiskClassificationEngine` then classifies each system into an Annex III tier (Unacceptable, High, Limited, Minimal) using `AI_Classification_Rule__mdt`, cached in Platform Cache. Separately, `ElaroComplianceCopilotService` calls Claude through the `callout:Elaro_Claude_API` named credential and caches responses in `local.ElaroCache`. Tests use `ElaroClaudeAPIMock`. AI settings live in `Elaro_AI_Settings__c`. Whole modules can be switched off through `FeatureFlags`, backed by the `Elaro_Feature_Flags__c` hierarchy setting; every flag defaults to true.

**Trust Center.** `TrustCenterGuestController` is guest-accessible on Sites, so it is security-critical. It may return only `Trust_Center_View__c` records where `Is_Public__c = true`, and it must validate the token, check that the link is active and not expired on every call, and never touch findings, evidence, `__mdt` or `__e` objects. `scripts/preflight.sh` fails if any `ElaroLogger` call logs `Link_Token__c`.

**Integrations.** Outbound integrations are Queueables: Slack, Teams, Jira, PagerDuty and ServiceNow. All of them use named credentials (`Slack_Webhook`, `Teams_Webhook`, `Jira_API`, `Elaro_Claude_API`), so source code never contains endpoints or secrets.

## Mandatory coding rules (from .cursorrules / CONTRIBUTING.md; treated as auto-fail in review)

- SOQL uses `WITH USER_MODE` (`WITH SECURITY_ENFORCED` is outdated). DML uses `insert as user` or `AccessLevel.USER_MODE`. Dynamic SOQL uses only `Database.queryWithBinds(query, binds, AccessLevel.USER_MODE)`, never string concatenation.
- No SOQL or DML inside loops. Every class declares a sharing keyword. No hardcoded credentials.
- Logging goes through `ElaroLogger.info/warn/error('Class.method', msg[, stack])`, never `System.debug`. The Health Check package uses `HCLogger`.
- Prefer `?.` and `??`. Class ApexDoc needs `@author`, `@since` and `@group`, with no `@description`. Public methods need `@param`, `@return` and `@throws`.
- Tests use `Assert.*` only (never `System.assert*`), always wrap the code under test in `Test.startTest()` / `Test.stopTest()`, and avoid meaningless assertions. Coverage must be at least 85% per class. Use `@IsTest(testFor=...)`, with data from `ElaroTestDataFactory`, `ElaroTestUserFactory` or `ComplianceTestDataFactory`.
- LWC uses `lwc:if/elseif/else` (never `if:true`). All user-facing strings are Custom Labels. Every component handles loading, error and empty states. Components use SLDS and must meet WCAG 2.1 AA (Jest tests use `jest-axe`).
- API breaking changes to watch for: no modifying a Set while iterating it (v62); no `JSON.serialize` on an Exception (v63); explicit access modifiers on abstract and override methods (v65).
