# Open catalog attribution and reuse

## Egyptian Drug Database community candidates

Egyptian Drug Database (`eg-drugs`) by Mahmoud Mohamed:
https://github.com/mahmoudfalous/eg-drugs

Candidate data is reused under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/),
as stated by the directly retrieved current LICENSE-DATA. The Supabase snapshot
uses revision `64660b26950a13289d43107a42e4b075bbb73be5`; runtime API results may
reflect a newer revision. The app displays source name, record URL and license.
Changes: fields selected/renamed, unverified source claims separated, clinical
descriptions omitted, no origin/registration/eligibility/official price inferred.
This attribution does not imply endorsement or independent verification.

## Bundled interface typography

Manrope, DM Sans and Noto Sans Arabic are bundled from the official Google Fonts
repository under SIL Open Font License 1.1. Each font's license is retained in
`frontend/greencare/assets/fonts`. Rendering makes no font-provider requests.

## Open Beauty Facts

GreenCare's public reference catalog currently contains community product
records from **Open Beauty Facts**. The application shows each record's source
name, canonical product URL, and `ODbL 1.0 / DbCL 1.0` notice. No product photos
are imported or displayed by this integration.

- [Open Beauty Facts](https://world.openbeautyfacts.org/)
- [Official license guide](https://openfoodfacts.github.io/openfoodfacts-server/api/tutorials/license-be-on-the-legal-side/)
- [Open Database License 1.0](https://opendatacommons.org/licenses/odbl/1-0/)
- [Database Contents License 1.0](https://opendatacommons.org/licenses/dbcl/1-0/)

The imported reference dataset and adaptations of those reference records are
made available under ODbL 1.0 / DbCL 1.0. Original records remain accessible
through their source URLs. The imported dataset can also be retrieved in pages
through `greencare.browse_reference_catalog` or by public read of
`greencare.global_products` under its source-specific RLS policy. Use the public
publishable configuration described in `ENVIRONMENT_SETUP.md`; no private key is
needed. Queries and exports must retain this attribution and license notice.

Pharmacy-owned prices, costs, inventory and customer records are separate from
the open reference dataset and are never returned by public catalog browsing.
Synchronization does not update pharmacy listings. Imported country tags are
community claims, not independent verification of Egyptian availability, origin,
registration, eligibility or medical accuracy. These records remain unverified
and do not establish medicine identity. No regulated medicine provider is live.

Open Food Facts is documented as another possible source, but its endpoint
returned an access restriction in this environment; no food records were
imported and no access controls were bypassed.
