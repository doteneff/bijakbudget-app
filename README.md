# BijakBudget (Mobile)

Family and personal budget tracker built with Flutter. Backend: `bijakbudget-api` (Go, Gin, PostgreSQL).

- [Setup and run](docs/SETUP.md)
- [What is done, what is not yet verified](docs/PROGRESS.md)
- [Design notes](docs/DESIGN.md)

## Structure

- `lib/core` models, providers, services, router, theme, shared widgets
- `lib/features` one folder per area: auth, home, transactions, categories, assets, profile
- `test` widget tests with a fake server
