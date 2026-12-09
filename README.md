# Digital Library

**Live demo: https://gerardrecinto.github.io/digital-library/**

A Rails 8 and PostgreSQL catalog with full-text search and facets, plus a legacy-to-new migration that proves every record arrived intact. All data is invented.

## What it shows

- **Rails app end to end:** models, check constraints, a search trigger, a catalog with facets and pagination, JSON and HTML, accessible markup.
- **A migration you can verify:** `legacy:import` cleans and loads the old flat export, rejects what it should not guess at, and is safe to run twice. `legacy:verify` re-reads the database and checks it against the source: every row migrated or listed as rejected, no strays, no duplicates, and each record still hashes to the SHA-256 taken at import.
- **Tests that try to break it:** RSpec for the normalizer, importer, verifier, search ranking, facets, hostile input and the database constraints themselves.
- **CI and deploy:** GitLab CI and GitHub Actions run lint, Brakeman, bundler-audit, the specs and the import check. Multi-stage Dockerfile (non-root), Kubernetes manifests validated with kubeconform, and a migration Job that runs as a pre-deploy hook.

## Run it

```sh
git clone https://github.com/gerardrecinto/digital-library
cd digital-library
docker compose up
```

That prepares the database, loads 56 synthetic legacy rows, imports and verifies them (you will see 3 rejects and 3 warnings on purpose), and serves http://localhost:3000. Try `harbor`, `"fishing boats"` or `fishing -ferry`.

Tests:

```sh
docker compose run --rm -e RAILS_ENV=test web bash -c "bin/rails db:create db:schema:load && bundle exec rspec"
```

## How the migration works

```
legacy.items  ->  Normalizer  ->  works + collections  ->  Verifier
 (flat export)    reject, warn     digest per record       counts, orphans,
                  clean fields     upsert by legacy id     digests, duplicates
```

- Rejected, not guessed: a blank title, a missing item number or an unknown type code never becomes a work. The reason is in `tmp/migration_report.json`.
- Warned, kept: an unreadable date, an invalid MD5 or an unknown rights code loads with the bad value dropped and a warning.
- `DRY_RUN=1 bin/rails legacy:import` runs the whole thing and rolls it back.
- `legacy:verify` exits 1 on any mismatch, so a pipeline stops there.

## Limits

- Search is PostgreSQL full-text with Blacklight-style facets written by hand. It is not Blacklight, Solr or Samvera/Hyrax.
- No authentication, file storage or RDF/linked-data model. It is a catalog read path and a migration, not a repository.
- The GitLab pipeline is written to GitLab syntax and matches the GitHub workflow, but has not run on a GitLab instance. The Kubernetes manifests pass kubeconform and have not been applied to a cluster.
- Records are synthetic. The import check proves the code moves data faithfully; it says nothing about any real collection.

## Layout

| Path | What |
|---|---|
| `app/models`, `db/migrate` | Works, collections, constraints, search trigger |
| `app/controllers/catalog_controller.rb` | Search, facets, pagination |
| `app/services/legacy/` | Normalizer, importer, verifier, canonical digest |
| `lib/tasks/legacy.rake` | `legacy:import`, `legacy:verify` |
| `spec/` | RSpec suite |
| `k8s/`, `Dockerfile` | Image, Deployment, Service, migration Job |
| `.gitlab-ci.yml`, `.github/workflows/ci.yml` | Pipelines |
| `docs/` | The Pages demo and its data export |
