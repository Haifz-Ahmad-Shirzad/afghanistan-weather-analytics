# Safe migration

1. Preserve a separate backup of the original DWProject folder and database backups. Do not execute warehouse scripts against the completed database.
2. Clone this repository into a NEW folder, not the original project directory.
3. Copy reviewed SQL, Python source, diagrams and documentation into matching folders. Preserve execution order and historical migrations. Do not copy virtual environments, credentials, raw bulk data, backups or private documents.
4. Review git status and staged diffs before committing. Inspect configuration and connection strings for secrets and machine-specific paths. The ignore rules deliberately exclude CSV and XLSX files; review and explicitly allow small public reference datasets or approved reports individually.
5. Document missing staging operations and test reproducibility in a separate disposable database after defense. Do not claim clean-install success until verified.
6. Export approved analytical summaries and reconcile against the original warehouse before building the online demo.
