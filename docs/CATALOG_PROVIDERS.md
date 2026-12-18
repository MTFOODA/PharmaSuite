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

| Candidate/source class | Official documentation | Egyptian medicine authority | Current decision |
| --- | --- | --- | --- |
| Egyptian Drug Authority | [EDA official site](https://edaegypt.gov.eg/) | Potentially authoritative regulatory information; a documented public API, access terms, and programmatic permission have not been verified. | No adapter or scraping. Obtain written authorization and API documentation from EDA. |
| Supplier/manufacturer catalog | Provider must supply its official integration guide and agreement. | May establish a supplier's own products but does not independently establish national registration or a pharmacy's legal dispensing authority. | Support a controlled, attributable import only after license, fields, update rules, and retention rights are reviewed. |
| Licensed pharmaceutical-data provider | Provider must supply official API documentation and a contract. | Coverage and regulatory authority vary and must be independently assessed for Egypt. | No provider selected; request Arabic/barcode coverage, source provenance, allowed use, costs, and update guarantees. |
| Open Food Facts | [API documentation](https://openfoodfacts.github.io/openfoodfacts-server/api/) | Food-oriented, not an authoritative Egyptian drug or medicine registry. | Not used for medicine identity, eligibility, price, or availability. Any future non-medicine use requires license and field review. |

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
