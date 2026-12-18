# Mandatory Supplementary Requirements — Architecture, Documentation, Agent Continuity & Deployment
These requirements extend the previous GreenCare master implementation prompt. If any previous technical architecture requirement conflicts with this supplement, follow this supplement while preserving all previously approved features and UI/UX requirements.

## 1. Documentation-first development
Before writing application implementation code, inspect the repository and development environment, then create the complete project documentation.

Create the following files:

File | Purpose

`AGENTS.md` | Mandatory instructions for every AI coding agent working on this repository.

`.github/copilot-instructions.md` | Persistent GitHub Copilot project instructions.

`README.md` | Project overview, installation, configuration, and execution instructions.

`docs/PROJECT_REQUIREMENTS.md` | All functional and non-functional requirements from both prompts.

`docs/FIGMA_DESIGN_AUDIT.md` | Complete analysis of the approved Figma reference.

`docs/ARCHITECTURE.md` | Frontend, backend, database, and infrastructure architecture.

`docs/IMPLEMENTATION_PLAN.md` | Detailed implementation phases, task IDs, dependencies, and acceptance criteria.

`docs/IMPLEMENTATION_STATUS.md` | Current progress and status of every task.

`docs/AGENT_HANDOVER.md` | Instructions allowing another AI agent to resume development.

`docs/CHANGELOG.md` | Chronological implementation and modification history.

`docs/DECISION_LOG.md` | Important technical decisions and their reasoning.

`docs/KNOWN_ISSUES.md` | Unresolved bugs, limitations, and blockers.

`docs/DATABASE_SCHEMA.md` | Complete database architecture, relationships, and constraints.

`docs/API_DOCUMENTATION.md` | Backend endpoints, authentication, requests, and responses.

`docs/ENVIRONMENT_SETUP.md` | Environment variables, dependencies, Docker, and local setup.

`docs/AUTHENTICATION.md` | Supabase Auth and Google OAuth configuration.

`docs/DEPLOYMENT.md` | Cloudflare and backend deployment instructions.

`docs/TESTING.md` | Test strategy, test commands, and verified results.

`docs/SECURITY.md` | Security, secrets, permissions, and data protection requirements.
These files must contain meaningful and detailed project-specific information, not empty placeholders.

Complete the documentation baseline before starting application development. Update it continuously throughout the implementation process.

## 2. Persistent implementation tracking
Divide the project into numbered phases and uniquely identified tasks.

For example:

- PH01-T001: Environment verification.
- PH01-T002: Project documentation.
- PH01-T003: Flutter initialization.
- PH02-T001: Docker configuration.
- PH02-T002: PostgreSQL initialization.
- PH03-T001: Python backend initialization.
- PH04-T001: Supabase authentication.
- PH04-T002: Google OAuth integration.
Every task must have exactly one current status:

- NOT_STARTED
- IN_PROGRESS
- COMPLETED
- BLOCKED
- FAILED
- NEEDS_VERIFICATION
Maintain a master implementation table containing:

- Phase ID.
- Task ID.
- Task description.
- Dependencies.
- Current status.
- Acceptance criteria.
- Modified files.
- Test results.
- Latest relevant Git commit.
- Remaining issues.
Never mark a task as COMPLETED until its acceptance criteria have been satisfied and verified.

## 3. Mandatory checkpoint before and after every task
Before starting any new task:

1. Read `AGENTS.md`.
2. Read `docs/IMPLEMENTATION_STATUS.md`.
3. Read `docs/AGENT_HANDOVER.md`.
4. Inspect the current Git branch, working tree, and recent commits.
5. Verify the status of the previous task.
6. Resolve blocking dependencies or explicitly document them.
7. Update the next task status to IN_PROGRESS.
8. Record the expected changes and verification plan.
After completing each task:

1. Review all modified files.
2. Run relevant tests and static analysis.
3. Record actual test results.
4. Update the task status.
5. Update the implementation checklist.
6. Update the changelog.
7. Update the agent handover document.
8. Create an appropriate Git commit when the changes form a coherent verified checkpoint.
Do not wait until the end of a phase or session to save progress.

Documentation must remain sufficiently up to date that an unexpected interruption, token limit, session termination, or AI model change does not cause loss of implementation context.

## 4. AI agent continuity and handover
The repository itself must serve as the persistent source of project context.

The `docs/AGENT_HANDOVER.md` file must always contain:

- Current implementation phase.
- Last completed task.
- Current active task.
- Exact progress within that task.
- Completed and modified files.
- Remaining changes.
- Pending verification commands.
- Latest successful test results.
- Current errors and blockers.
- Database migration status.
- Current Git branch and latest commit hash.
- External configuration still required.
- The exact next recommended action.
Create clear handover instructions enabling a new agent to continue without access to the previous conversation.

When resuming development:

- Do not recreate the project.
- Do not repeat completed work unnecessarily.
- Do not overwrite existing working implementations.
- Do not reset databases.
- Do not assume unfinished tasks are complete.
- Verify documented progress against the actual repository.
- Continue from the first incomplete or blocked task.
If documentation and actual code disagree, investigate, correct the documentation, and resume safely.

Apply these rules to all future fixes, features, refactoring, and deployment changes.

## 5. Updated mandatory technology stack
Use the following final architecture:

### Frontend

- Flutter and Dart.
- Feature-first Clean Architecture.
- BLoC and Cubit.
- GoRouter.
- GetIt.
- Android, iOS, Windows, and Web.

### Backend

- Python.
- FastAPI.
- SQLAlchemy.
- Pydantic.
- Alembic migrations.
- Uvicorn.
- Pytest.
- RESTful APIs.
- WebSockets or another suitable backend-controlled real-time mechanism.

### Database

- PostgreSQL.
- Docker-based local database environment.
- Persistent Docker volumes.
- Version-controlled database migrations.

### Authentication

- Supabase Authentication.
- Email/password authentication.
- Google OAuth 2.0.
- Supabase-issued access and refresh tokens.

### Infrastructure

- Docker.
- Docker Compose.
- Cloudflare for web hosting, DNS, HTTPS, and appropriate security services.
- GitHub for source-code management.
- GitHub Actions for CI/CD.
PostgreSQL must be the authoritative business database.

Supabase must be used primarily for authentication. Do not introduce a second independent business database that duplicates the Docker-hosted PostgreSQL data.

All critical inventory, orders, payments, reports, and pharmacy operations must be controlled by the Python backend.

## 6. System architecture
Implement the following communication model:

```
Flutter Application
Android / iOS / Windows / Web
             |
             | Supabase Authentication
             | Google OAuth / Email & Password
             |
             | HTTPS REST API + Access Token
             v
Python FastAPI Backend
             |
             | SQLAlchemy
             v
PostgreSQL Database
Docker Container
```
For web deployment:

```
Customer / Pharmacy Employee
              |
              v
Cloudflare
              |
              v
Flutter Web Application
              |
              | HTTPS API
              v
Python Backend
              |
              v
PostgreSQL
```
The Flutter client must never connect directly to the standalone PostgreSQL database.

Do not store privileged database credentials in the Flutter application.

If Supabase Storage is used for product images or private documents, integrate it securely without creating a duplicate business-data architecture.

## 7. Updated repository structure
Organize the project as a monorepo:

```
Pharmacy-Suite/
├── frontend/
│   └── greencare/
│       ├── android/
│       ├── ios/
│       ├── windows/
│       ├── web/
│       ├── lib/
│       ├── assets/
│       ├── test/
│       ├── integration_test/
│       └── pubspec.yaml
├── backend/
│   ├── app/
│   │   ├── main.py
│   │   ├── core/
│   │   ├── api/
│   │   ├── models/
│   │   ├── schemas/
│   │   ├── repositories/
│   │   ├── services/
│   │   ├── dependencies/
│   │   ├── security/
│   │   └── integrations/
│   ├── alembic/
│   ├── tests/
│   ├── Dockerfile
│   ├── alembic.ini
│   ├── pyproject.toml
│   └── .env.example
├── database/
│   ├── scripts/
│   ├── seeds/
│   ├── backups/
│   │   └── .gitkeep
│   └── database_full_migration.sql
├── docker/
├── cloudflare/
├── scripts/
├── docs/
├── .github/
│   ├── workflows/
│   └── copilot-instructions.md
├── docker-compose.yml
├── .env.example
├── .gitignore
├── AGENTS.md
└── README.md
```
Maintain clear separation between frontend, backend, database, infrastructure, and documentation.

Avoid unnecessary duplication of migrations. Alembic must be the authoritative migration history, and `database_full_migration.sql` must remain consistent with it.

## 8. PostgreSQL and Docker configuration
Use the development database name:

```
pharmacy_suite_db
```
Create a Docker Compose configuration including:

- PostgreSQL container.
- FastAPI backend container.
- Persistent PostgreSQL volume.
- Internal Docker network.
- Container health checks.
- Environment-variable configuration.
- Optional pgAdmin development container.
Support the following workflow:

```
docker compose up -d --build
docker compose ps
docker compose logs -f
docker compose down
```
Provide commands for:

- Initial database setup.
- Applying migrations.
- Creating development seed data.
- Connecting with VS Code, DBeaver, or pgAdmin.
- Database backups.
- Database restoration.
- Running database integration tests.
Use a separate test database:

```
pharmacy_suite_test_db
```
Never run destructive tests against production data.

Do not expose PostgreSQL directly to the public internet.

Never commit actual database backups, customer data, passwords, or production credentials to GitHub.

## 9. Supabase Authentication integration
Use the following existing Supabase project:

```
SUPABASE_URL=https://ughstqmynlougwlwsbgm.supabase.co
```
Do not create a different Supabase project unless explicitly requested.

Configure Flutter using the official Supabase Flutter SDK and appropriate environment-specific public client credentials.

Implement:

- Customer registration.
- Email/password login.
- Email verification.
- Password recovery.
- Session restoration.
- Secure session handling.
- Automatic token refresh.
- Logout.
- Google Sign-In.
- Account linking where safely supported.
- Authenticated backend requests.

### Backend identity verification
Every protected API request must include the Supabase access token.

FastAPI must validate the token using Supabase's documented verification mechanism and the project's appropriate trusted keys.

Validate:

- Signature.
- Issuer.
- Audience.
- Expiration.
- User identity.
Do not accept unsigned tokens or trust client-provided user IDs.

Maintain the association between the Supabase authentication user UUID and the corresponding application profile in PostgreSQL.

Store business roles, pharmacy memberships, and permissions in PostgreSQL.

Enforce authorization on every protected endpoint.

Customers may not grant themselves owner, pharmacist, or employee permissions.

## 10. Google OAuth integration
Implement Sign in with Google using Supabase Authentication and Google OAuth 2.0 through Google Cloud.

Support:

- Android.
- iOS.
- Windows.
- Web.
Use the officially supported authentication flow for each platform.

Configure:

- Google Cloud OAuth consent configuration.
- Authorized JavaScript origins where applicable.
- Authorized redirect URIs.
- Android package name and signing certificate fingerprints where required.
- iOS bundle identifier and callback configuration.
- Flutter Web callback routing.
- Windows secure browser-based authentication and deep-link callback flow where supported.
- Supabase authentication redirect allowlist.
- Development, staging, and production URLs.
The Supabase Google OAuth callback should be verified against the project's authentication configuration:

```
https://ughstqmynlougwlwsbgm.supabase.co/auth/v1/callback
```
Create a detailed Google OAuth setup guide containing every required configuration step.

If Google OAuth credentials are missing, identify exactly what the project owner must provide through a secure configuration mechanism.

Never hardcode or commit Google OAuth client secrets or Supabase privileged keys.

Do not claim Google authentication is working until the appropriate authentication flow has been tested.

## 11. Cloudflare integration
Prepare the Flutter Web application for Cloudflare deployment.

Use Cloudflare Pages or another appropriate Cloudflare-supported static hosting solution for the compiled Flutter Web application.

Requirements:

- Production Flutter Web build.
- SPA routing and refresh support.
- Custom domain configuration.
- HTTPS.
- DNS records.
- Appropriate cache policies.
- Security headers.
- Correct API base URL configuration.
- OAuth callback compatibility.
- Environment separation.
- Web camera permission compatibility.
- Prevention of stale frontend builds and broken assets.
Host the FastAPI backend on a suitable Python/container-compatible hosting environment.

Cloudflare may securely proxy the backend or connect through an appropriately configured Cloudflare Tunnel. Do not assume static Cloudflare hosting can directly execute a conventional Python Docker backend or expose PostgreSQL.

Provide complete deployment documentation and configuration templates.

Do not purchase hosting or a domain, change production DNS, or deploy externally without the required configuration and authorization.

## 12. GitHub repository integration
Use the existing repository:

```
https://github.com/MTFOODA/Pharmacy-Suite
```
Git remote:

```
https://github.com/MTFOODA/Pharmacy-Suite.git
```
Default branch:

```
main
```
Before implementation:

- Inspect the local repository.
- Verify the remote configuration and remote history.
- Initialize Git only if required.
- Configure a comprehensive `.gitignore`.
- Inspect any existing files before modifying them.
Use meaningful Git commits for verified implementation checkpoints.

Examples:

```
docs: initialize project requirements and agent continuity
feat: configure Flutter clean architecture
feat: initialize Docker PostgreSQL environment
feat: implement FastAPI backend foundation
feat: integrate Supabase authentication
feat: implement Google OAuth authentication
feat: implement batch-based inventory management
fix: prevent duplicate inventory deductions
test: verify concurrent order reservations
ci: configure multi-platform build workflows
```
Push implementation checkpoints regularly to the authorized repository so another agent can retrieve the latest working state.

Never force-push, discard user work, or rewrite remote history.

If branch protection prevents direct pushes to `main`, use a feature branch and the appropriate pull request workflow.

Because the repository is public, strictly verify that no secrets, personal data, prescriptions, real customer records, database dumps, or sensitive configuration are included.

Before every push:

- Inspect the Git diff.
- Check staged files.
- Check for exposed secrets.
- Verify relevant tests.
- Update documentation.
- Confirm the commit and branch.
At the end of the project, verify the remote branch and report the latest successfully pushed commit SHA.

## 13. GitHub Actions CI/CD
Create workflows supporting:

- Flutter formatting and static analysis.
- Flutter unit and widget tests.
- Python linting and tests.
- PostgreSQL integration tests.
- Alembic migration verification.
- Docker image build.
- Android build.
- Flutter Web build.
- Windows build on a Windows runner.
- iOS build on an appropriate macOS runner.
- Cloudflare Web deployment when authorized and configured.
Use GitHub Secrets for sensitive deployment credentials.

Do not introduce paid infrastructure or enable production deployment automatically without the owner's approval.

## 14. Mandatory future modification policy
For every future bug fix, enhancement, or change:

- Follow the existing Clean Architecture.
- Preserve the approved Figma design.
- Update affected documentation.
- Update database migrations when the schema changes.
- Keep the full database migration artifact synchronized.
- Add meaningful Arabic Dart documentation comments, Python docstrings, and relevant SQL comments.
- Run regression tests.
- Update the implementation status.
- Update the agent handover file.
- Commit verified changes and report the commit SHA.

## 15. Execution priority
Complete the documentation and task tracking system first.

Then begin implementation in the following order:

1. Documentation and agent continuity.
2. GitHub repository initialization.
3. Flutter project foundation.
4. Docker and PostgreSQL.
5. Python FastAPI backend.
6. Database migrations.
7. Supabase Authentication.
8. Google OAuth.
9. All previously specified pharmacy and customer modules.
10. Cloudflare deployment preparation.
11. CI/CD.
12. Full security, functionality, and platform verification.
Do not consider documentation optional.

Do not stop after producing a plan. Begin actual implementation after the documentation baseline is complete, maintaining recoverable checkpoints throughout development.

The final repository must allow any authorized AI coding agent to understand, run, maintain, and continue the application without requiring the original conversation history.