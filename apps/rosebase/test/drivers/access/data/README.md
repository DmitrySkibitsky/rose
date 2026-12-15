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
