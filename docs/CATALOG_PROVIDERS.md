# Catalog provider assessment

## Current integration status

No external catalog provider is integrated. The database contains an
independently managed `global_products` reference catalog, source provenance
records, global barcodes, and pharmacy-owned product listings. Local products
can be developed without claiming that public or foreign data is an
authoritative Egyptian medicine source.

The configured project has not supplied a licensed Egyptian drug catalog,
provider agreement, API credentials, or documented import file. Provider
coverage, Arabic content, legal product status, prices, eligibility, rate
limits, and permitted retention are consequently **unverified**. Do not import
or publish products on the assumption that an undocumented endpoint or public
search site is an authorized source.

## Provider evaluation required before integration

Checked 2026-12-18; this is a partial assessment, not an exhaustive provider
survey. None of the following sources has been integrated or contractually
approved. Absence of public documentation is not proof that no private API
exists.

| Candidate/source class | Official documentation | Egyptian medicine authority | Current decision |
| --- | --- | --- | --- |
| Egyptian Drug Authority | [Official registered-product search](https://eservices.edaegypt.gov.eg/EDASearch/SearchRegDrugs.aspx), linked from the [EDA site](https://edaegypt.gov.eg/). | The human-facing form exposes trade name, registration number, applicant and generic name, with human, biological, herbal, veterinary, biocide, cosmetic and complementary categories. It presents a CAPTCHA; actual coverage, accessibility, update frequency and regulatory interpretation were not verified. | No documented public API, terms, credentials or limits identified. Do not bypass CAPTCHA or scrape; seek permission and a documented feed. |
| EDA medical-device services | [Official service portal](https://medevice.edaegypt.gov.eg/) | Lists device registration/import services, not an evidenced public product catalog. Egyptian device coverage is unverified. | Request authorized product-data access; no API, license or rate limits verified. |
| EDA cosmetics portal | [EgyCosm](https://egycosma.edaegypt.gov.eg/), linked from EDA. | The retrieved page is an application shell; product coverage, APIs and terms could not be verified. | No adapter; request documented access and reuse terms. |
| GS1 Egypt | [GS1 Egypt](https://gs1eg.org/) | Describes pharmacy location identifiers and pharmaceutical traceability; barcode assignment alone does not establish medicine registration or availability. | Ask GS1 about licensed product-data access, Egyptian coverage, fees, limits and API terms; none verified here. |
| Supplier/manufacturer catalog | Provider must supply its official integration guide and agreement. | May establish a supplier's own products but does not independently establish national registration or a pharmacy's legal dispensing authority. | Support a controlled, attributable import only after license, fields, update rules, and retention rights are reviewed. |
| Licensed pharmaceutical-data provider | Provider must supply official API documentation and a contract. | Coverage and regulatory authority vary and must be independently assessed for Egypt. | No provider selected; request Arabic/barcode coverage, source provenance, allowed use, costs, and update guarantees. |
| Open Food Facts | [API documentation](https://openfoodfacts.github.io/openfoodfacts-server/api/), [data and reuse terms](https://world.openfoodfacts.org/data). | Community food data, not an authoritative Egyptian drug registry. The Egypt country page returned HTTP 503; actual current Egyptian coverage was not verified. | Read API needs an identifying User-Agent; documentation states 15 product lookups and 10 searches per minute per IP, and cautions against search-as-you-type. ODbL/DbCL data and CC-BY-SA images require review and attribution/share-alike compliance. Not integrated or used for medicine verification. |
| Open Beauty Facts | [Official data page](https://world.openbeautyfacts.org/data) | Cosmetics candidate; the page was inaccessible due to a transport failure during this check. Egyptian coverage is unknown. | API, current license, limits and permitted use remain unverified; no adapter. |

Supplier-specific licensed datasets, food/supplement barcodes, orthopedic
supports, glucometers and other devices still need a practical Egyptian-market
coverage and field-level assessment. No availability, medicine verification,
Arabic support or image rights are inferred from a barcode alone.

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
