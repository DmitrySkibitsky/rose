# Access test databases

These files are test databases of [Jackcess](https://github.com/spannm/jackcess), a Java library
for Access files, made for testing; they are distributed under the Apache License 2.0
(`LICENSE.txt`). They are unchanged, under their upstream names, from
`src/test/resources/data/` of Jackcess' `master` branch:

| File | Upstream folder | Covers |
|------|-----------------|--------|
| `common1V1997.mdb` | `V1997` | Jet 3: code page text, every fixed type |
| `common2V2000.mdb` | `V2000` | Jet 4 (Access 2000): memos in LVAL pages |
| `common2V2003.mdb` | `V2003` | Jet 4 (Access 2003) |
| `overflowV2003.mdb` | `V2003` | rows moved to overflow pages |
| `unicodeCompV2003.mdb` | `V2003` | compressed Unicode text |
| `common1V2007.accdb` | `V2007` | ACE 12 |
| `fixedNumericV2007.accdb` | `V2007` | Decimal |
| `oldDatesV2007.accdb` | `V2007` | dates before 1899-12-30 |
| `common1V2010.accdb` | `V2010` | ACE 14 |
| `complexDataV2010.accdb` | `V2010` | attachments, multi-valued fields, version history |
| `calcFieldV2010.accdb` | `V2010` | calculated columns |
| `extDateV2019.accdb` | `V2019` | Date/Time Extended |
| `queryV1997.mdb` | `V1997` | every type of saved query, Jet 3 |
| `queryV2010.accdb` | `V2010` | every type of saved query, ACE 14 |

The expected values in the tests were read with mdbtools and checked against Jackcess' own tests;
the SQL of the saved queries is what Jackcess' `QueryTest` expects.

## SportsAdmin

`SportsAdmin/` holds files of [SportsAdmin](https://github.com/ruddj/SportsAdmin), an Access
application published under the MIT License (`SportsAdmin/License.txt`), unchanged from commit
`a5b908665035125f92e6f44a0c78f7710e82cb95`:

| Path | Upstream | Covers |
|------|----------|--------|
| `Sports.accdb` | `Sports.accdb` (SHA-256 `30cd8eef…bca7`) | 74 forms, 24 macros, as Access stores them |
| `forms/*.bas` | `Source/forms/` | each form as Access' `SaveAsText` exported it: the reference for the form reader |
| `macros/*.bas` | `Source/macros/` | each macro as `SaveAsText` exported it |
| `carnival/Demo-Sec Athletics.accdb` | `carnival/Demo-Sec Athletics.accdb` (SHA-256 `69ea8e92…b795`) | the demo data `Sports.accdb` links its tables from |

They are a third-party database, kept under the exception of the self-contained rule in
`CONTRIBUTING.md`: no file made for testing has forms, and the export is the only reference to
the format there is. `.gitattributes` keeps them byte for byte.

## Encrypted

`encrypted/` holds test databases of [Jackcess Encrypt](https://github.com/spannm/jackcess-encrypt),
Jackcess' add-on for encrypted files, under the Apache License 2.0 (`encrypted/LICENSE.txt`),
unchanged from `src/test/resources/data/` at commit `4fa151b9d12a752eca9bf903c3d8b1e2ba75dbc5`.
The passwords and rows are those its `CryptCodecProviderTest` uses:

| File | Encryption | Password |
|------|------------|----------|
| `db2007-oldenc.accdb` | RC4 CryptoAPI | `Test123` |
| `db2007-enc.accdb` | Agile, AES | `Test123` |
| `db2013-enc.accdb` | Agile, AES (Access 2013) | `1234` |
| `db-nonstandard.accdb` | Access' non-standard AES | `password` |
| `db-enc.mdb` | Jet 4 RC4 with the database's key | none |
