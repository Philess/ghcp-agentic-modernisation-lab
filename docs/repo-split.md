# Export the Order Service repositories

The public hosting account or organization is still to be decided with Nabil
and Philippe. Until then, the workshop repository remains the source of truth
for both applications.

## Extract and review locally

Use PowerShell 7+, Git, and [`git-filter-repo`](https://github.com/newren/git-filter-repo)
available as `git filter-repo`. Run the following from the workshop repository
root, with the fully up-to-date `main` checked out after the split is merged
and in a full (not shallow) clone:

```powershell
./scripts/Export-OrderService.ps1 -Component backend -OutputDirectory ../order-service-backend
./scripts/Export-OrderService.ps1 -Component frontend -OutputDirectory ../order-service-frontend
```

Both output paths must be new. The script clones the current committed branch
locally and rewrites only the new clone. It uses both the old and new paths to
preserve relevant history from before the move, includes the MIT license, and
places the selected application's files at the root on `main`. Commit IDs
change; unrelated branches and tags are not exported. There are no remotes in
the outputs unless specified.

Inspect each output with `git log --oneline` and `git ls-tree --name-only HEAD`.
Check that the log includes the original Order Service addition as well as
later changes, and follow each exported README to verify it on its own.

## Publish once the host is agreed

1. Agree on the public hosting account or organization and repository names.
   Review the exported history for anything that should not be published; the
   backend is an intentionally outdated lab baseline, not a production app.
2. Create two empty public repositories (do not initialize them with a README,
   license, or `.gitignore`). If exporting again, supply `-TargetRemote <url>`
   to configure `origin` in each fresh output. For already reviewed local
   outputs, use `git remote add origin <url>` in each instead.
3. In each output, verify `git remote -v`, then explicitly run
   `git push -u origin main`. The extraction script does not connect to or push
   to that remote.
4. In the GitHub Copilot App, create one Project and add both GitHub repositories
   to it. Run the two apps from their respective checkouts. The frontend still
   defaults to the local backend at `http://localhost:8080`; set `ORDER_API_URL`
   to target a different backend.
