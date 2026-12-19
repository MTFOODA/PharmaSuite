# Catalog provider assessment

## Current integration status

### New Egyptian community reference — 2026-12-19

The current upstream [eg-drugs README](https://github.com/mahmoudfalous/eg-drugs)
and [data license](https://github.com/mahmoudfalous/eg-drugs/blob/main/LICENSE-DATA)
now document a free public REST API and CC BY 4.0 commercial/noncommercial data
reuse. Older cached web content showed different restrictions; implementation
was based on the directly retrieved current files. A bounded live request to
`/v1/search?q=concor&page=1&limit=2` returned two records with pagination.
The upstream documents Arabic/English/ingredient/barcode search, record details,
barcode lookup, no API-key requirement, CORS and 60 requests/minute/IP. These are
provider claims; no uptime guarantee, independently verified update SLA or
official Egyptian regulatory status was established.

`EgyptianReferenceRepository` is now registered in runtime DI. Choose Medicine
and submit a name, ingredient or barcode. Requests are serialized at a
conservative interval, coalesced and cached for five minutes (32 pages). Results
are explicitly unverified community candidates, not store products. Clinical
descriptions/warnings are not imported or displayed. Company data is not promoted
to verified manufacturer/origin. No prices or registration/eligibility claims
are asserted by the adapter; pharmacist confirmation remains required.

`scripts/sync_egyptian_catalog.ps1` synchronized **1,000** candidates at revision
`64660b26950a13289d43107a42e4b075bbb73be5`. Supabase holds bilingual names and
separate raw source claims for ingredients, company, barcode, unit count and
claimed prices. Claims are not normalized into verified clinical or official-price
fields. Identity is provider + external record ID, preserving distinct package/
strength/formulation rows instead of merging names. Re-sync updates reference
metadata only. Existing public medicine restrictions and pharmacy prices/stock
were preserved. Upstream collection provenance, barcode/package correctness,
actual Egypt availability, manufacturer origin and price freshness are still
unverified. This is **not** an EDA or licensed-distributor feed.

Rx/OTC eligibility, official medicine prices, verified imported/local origin,
regulated-device/supplement coverage and licensed product images still need
authoritative evidence or an authorized supplier import. They remain incomplete.

**Open Beauty Facts is integrated:** one bounded Egypt-filtered API page yielded
39 named products, imported by `scripts/sync_open_catalog.ps1` into Supabase.
The runtime reads them through `browse_reference_catalog`, with source URLs
and ODbL/DbCL attribution. Missing-name/non-Egypt records were skipped. All
records remain unverified; source tags do not verify availability, manufacturing
origin, registration or eligibility. No photos, prices or stock were imported.
See `THIRD_PARTY_NOTICES.md`. Synchronization is explicit/manual, not scheduled.

Open Food Facts requests failed: first a connection failure, then an explicit
provider access-restriction page. No bypass or import was attempted after that
response. It remains authorized-in-principle but inactive in public browsing.
No Egyptian medicine registry or licensed distributor feed is integrated.

The configured project has not supplied a licensed Egyptian drug catalog,
provider agreement, API credentials, or documented import file. Provider
coverage, Arabic content, legal product status, prices, eligibility, rate
limits, and permitted retention are consequently **unverified**. Do not import
or publish products on the assumption that an undocumented endpoint or public
search site is an authorized source.

## Provider evaluation required before integration

Checked 2026-12-18; this is a partial assessment, not an exhaustive provider
survey. Apart from the open cosmetics integration described above, sources
remain candidates without a contracted integration. Absence of public documentation is not proof that no private API
exists.

| Candidate/source class | Official documentation | Egyptian medicine authority | Current decision |
| --- | --- | --- | --- |
| Egyptian Drug Authority | [Official registered-product search](https://eservices.edaegypt.gov.eg/EDASearch/SearchRegDrugs.aspx), linked from the [EDA site](https://edaegypt.gov.eg/). | The human-facing form exposes trade name, registration number, applicant and generic name, with human, biological, herbal, veterinary, biocide, cosmetic and complementary categories. It presents a CAPTCHA; actual coverage, accessibility, update frequency and regulatory interpretation were not verified. | No documented public API, terms, credentials or limits identified. Do not bypass CAPTCHA or scrape; seek permission and a documented feed. |
| EDA medical-device services | [Official service portal](https://medevice.edaegypt.gov.eg/) | Lists device registration/import services, not an evidenced public product catalog. Egyptian device coverage is unverified. | Request authorized product-data access; no API, license or rate limits verified. |
| EDA cosmetics portal | [EgyCosm](https://egycosma.edaegypt.gov.eg/), linked from EDA. | The retrieved page is an application shell; product coverage, APIs and terms could not be verified. | No adapter; request documented access and reuse terms. |
| GS1 Egypt | [GS1 Egypt](https://gs1eg.org/) | Describes pharmacy location identifiers and pharmaceutical traceability; barcode assignment alone does not establish medicine registration or availability. | Ask GS1 about licensed product-data access, Egyptian coverage, fees, limits and API terms; none verified here. |
| Ibnsina Pharma | [Official distributor site](https://ibnsina-pharma.com/) and [customer services](https://ibnsina-pharma.com/services-categories/customer-services/) | Egyptian pharmaceutical/cosmetics distributor with pharmacy ordering services and claimed nationwide coverage; supplier roster includes multinational manufacturers. No public catalog API/feed, data reuse license, credentials or limits were verified. Verify relevant establishment license through [EDA license search](https://eservices.edaegypt.gov.eg/EDASearch/SearchLicences.aspx). | Strong supplier-feed candidate, not an independently verified national registry. Negotiate a licensed feed and confirm SKU coverage, Arabic fields, price/image rights, updates and redistribution terms. |
| Supplier/manufacturer catalog | Provider must supply its official integration guide and agreement. | May establish a supplier's own products but does not independently establish national registration or a pharmacy's legal dispensing authority. | Support a controlled, attributable import only after license, fields, update rules, and retention rights are reviewed. |
| Licensed pharmaceutical-data provider | Provider must supply official API documentation and a contract. | Coverage and regulatory authority vary and must be independently assessed for Egypt. | No provider selected; request Arabic/barcode coverage, source provenance, allowed use, costs, and update guarantees. |
| Open Food Facts | [API documentation](https://openfoodfacts.github.io/openfoodfacts-server/api/), [data and reuse terms](https://world.openfoodfacts.org/data), [Egypt country page](https://eg.openfoodfacts.org/). | At research time, the Egypt site displayed **4,942 products**. Arabic UI exists; completeness of Arabic product fields varies. Community food data, not an authoritative medicine registry. Read calls require a descriptive User-Agent; documented limits are 15 product lookups/minute/IP and 10 searches/minute/IP. Bulk exports are available. | Practical supplementary food/sweetener candidate without a read API key. ODbL/DbCL database obligations and CC-BY-SA image attribution/share-alike apply; third-party image rights may differ. No medicine registration inference. Integration still requires an enforceable rate limiter, attribution, and legal review. |
| Open Beauty Facts | [Data and exports](https://world.openbeautyfacts.org/data), [Egypt country facet](https://world.openbeautyfacts.org/facets/countries/Egypt). | At research time, the Egypt facet displayed **258 products**. Arabic field completeness is unknown. Supplementary cosmetics data only. | ODbL/DbCL and CC-BY-SA image terms apply; deployment-specific API limits and current API behavior were not independently verified. No adapter. |
| Barcode Lookup | [API docs](https://www.barcodelookup.com/api), [terms](https://www.barcodelookup.com/terms-and-conditions). | Paid API; pricing starts at 5,000 calls/month. Terms cap usage at 100 calls/minute without written consent. May provide product name, brand, ingredients, images and prices; actual Egyptian/Arabic coverage not verified. | No credentials or contract. Terms require returned data, caches and backups to be deleted on termination; no third-party rights to images/descriptions are granted. Not suitable for persistence/display until contract and rights are reviewed. |
| UPCitemdb | [API docs](https://www.upcitemdb.com/wp/docs/main/development/getting-started/), [terms](https://www.upcitemdb.com/terms). | GTIN lookup API; free Explorer allows 100 combined requests/day, paid plans use credentials and plan-specific burst limits. Egyptian coverage and Arabic support are unknown. | No credentials or redistribution approval. Terms limit the service license to the customer’s operations and make the customer responsible for third-party IP; obtain explicit SaaS redistribution/image rights first. |

**Integration status: Open Beauty Facts synchronization and runtime browsing work.** EDA is
the authoritative medicine-registration lead but has no verified public API.
Ibnsina and other licensed distributors/manufacturers are the priority for
operational Egyptian SKU feeds. Open Food Facts and Open Beauty Facts offer
measured supplementary Egypt coverage for food/sweeteners and cosmetics, not
medicine-registration evidence. Barcode Lookup and UPCitemdb require licensing
and Egyptian coverage checks before use. No availability, medicine
verification, Arabic support or image rights are inferred from a barcode alone.

## Adapter acceptance criteria

Before creating a live adapter, document and verify the official API, permitted
commercial use, authentication and secret handling, coverage, exact fields,
Arabic support, barcode and pagination behavior, rate limits, costs, retention,
and provenance. Do not scrape restricted sites or silently fall back to
simulated results. Persist provider identity and external reference alongside
the product; synchronization must never overwrite pharmacy-owned selling
prices, listings, categories, or stock.

Unverified medicine records remain drafts and cannot be published. A
provider/import failure must be surfaced as an explicit error, not represented
as a successful search with invented results.

## Owner configuration needed

- Name and written authorization for an Egyptian pharmaceutical catalog or
  supplier source.
- Its current official API/import documentation, commercial-use license, and
  support contact.
- Credentials supplied through a private runtime secret mechanism only if the
  selected provider requires them. Never commit credentials or put them in
  Flutter.
- Legal/clinical approval of which source fields may establish medicine
  identity, registration, and dispensing eligibility.
