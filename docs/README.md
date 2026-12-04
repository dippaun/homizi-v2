# HOMIZI handoff

Start with `HOMIZI_SPEC.md`. It has the flow, screens, matching engine and database.

| File | What it is |
|---|---|
| `HOMIZI_SPEC.md` | The one spec: overview, keep-current-design list, flow per role, screen specs, matching engine, DB schema, open questions |
| `db/homizi_schema.sql` | Postgres / Supabase schema (13 tables, enums, indexes, RLS). Also inside the spec |
| `diagrams/homizi_design_flow.png` / `.pdf` | The final flow diagram (use the PDF to zoom) |
| `diagrams/flow2.dot` | Source of the flow diagram (Graphviz) |
| `diagrams/homizi_db_design.png` / `.pdf` | The database design image |
| `db/homizi_profile_extras.sql` | Small add-on for the profile pages: up to 6 photos and 3 prompt answers per person (apply only after Deep says yes) |
| `designs/profiles/` | Profile page designs for Tenant, Owner, PG owner and Broker: own page (Edit, View) and visitor view, plus a README mapping each section to its columns |

Items marked "(Homizi suggestion)" in the spec are not Deep's wording and can be changed.
