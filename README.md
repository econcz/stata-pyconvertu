# pyconvertu

From/to classification converter: converts a string variable into a classification with a JSON mapping of regular expressions, by default ISO 3166-1 country codes and names in seven languages (Python 3).

[SSC](https://ideas.repec.org/c/boc/bocode/s458892.html) · [Conda](https://anaconda.org/ilyabolotov/stata-pyconvertu) · [Releases](https://github.com/econcz/stata-pyconvertu/releases) · [License](#license)

This page is the help file of the command (`help pyconvertu` in Stata). Underlined letters in the names of options are the shortest abbreviation.

## Contents

[Requirements](#requirements) · [Syntax](#syntax) · [Description](#description) · [Classification](#classification) · [Options](#options) · [Remarks](#remarks) · [Examples](#examples) · [Stored results](#stored-results) · [Warnings and troubleshooting](#warnings-and-troubleshooting) · [Limitations](#limitations) · [What's new in version 1.5.0](#whats-new-in-version-150) · [Changes in versions 1.4.6 and 1.4.4](#changes-in-versions-146-and-144) · [Changes in version 1.4.2](#changes-in-version-142) · [Author](#author) · [License](#license)

## Requirements

`pyconvertu` requires Stata 16 or later and a Python 3 installation set with `python set exec`; see `python`. The matching is performed in Python with modules of its standard library (**json**, **re**, and **unicodedata**), so no additional Python packages are needed. The examples below were run with Python 3.12; the certification file also passes with Python 3.10 and 3.14.

The command itself is installed from SSC (into the PLUS folder; see `sysdir`):

```stata
ssc install pyconvertu, replace
```

The GitHub release, with the certification file and the five ancillary classifications, is on [GitHub](https://github.com/econcz/stata-pyconvertu); copy its files into a folder on the `adopath`, e.g., the PERSONAL folder.

For version 1.5.0 from conda, run `conda install -c ilyabolotov stata-pyconvertu` in a terminal. Add the package directory to Stata's search path for the current session (replace *prefix* with the environment path):

```stata
adopath ++ "prefix/share/stata/ado"
which pyconvertu
```

## Syntax

Convert a string variable

<pre><b>pyconvertu</b> <i>varname</i><b>,</b> <b>to(</b><b><i>field</i></b><b>)</b> {<b><ins>g</ins></b><b>enerate(</b><b><i>newvar</i></b><b>)</b> | <b>replace</b> | <b>print</b>} [<b>from(</b><b><i>filename</i></b><b>)</b>]</pre>

Return the values of one field of the classification

<pre><b>pyconvertu</b> <b>__classification,</b> <b>to(</b><b><i>field</i></b><b>)</b> {<b><ins>g</ins></b><b>enerate(</b><b><i>newvar</i></b><b>)</b> | <b>print</b>} [<b>from(</b><b><i>filename</i></b><b>)</b>]</pre>

Print the metadata and sources of the classification

<pre><b>pyconvertu</b> <b>__info</b> [<b>,</b> <b>from(</b><b><i>filename</i></b><b>)</b>]</pre>

Write a classification from the data in memory to a JSON file

<pre><b>pyconvertu</b> <b>__dump,</b> <b>to(</b><b><i>filename</i></b><b>)</b></pre>

| Option | Description |
|:---|:---|
| **Classification** | |
| <code>to(<i>field</i>)</code> | Field of the classification to return, e.g., **iso3**. Required for a conversion and for `__classification`; with `__dump`, <code>to(<i>filename</i>)</code> names the JSON file to write. |
| <code>from(<i>filename</i>)</code> | Classification JSON file (default **pyconvertu_classification.json**, the bundled ISO 3166-1 classification); with `__dump`, accepted in place of `to()`, as in earlier versions. |
| **Output** | |
| \* <code><ins>g</ins>enerate(<i>newvar</i>)</code> | Store the result in a new string variable. |
| \* `replace` | Replace *varname* with the converted values. |
| \* `print` | Print the result and leave the data unchanged. |

\* One of `generate()`, `replace`, or `print` is required for a conversion, and `generate()` or `print` for `__classification`. `print` takes precedence over the other two.

*varname* must be a string variable (`str`<i>#</i> or `strL`). Any other option is an error (r(198)), and so are `if` and `in` (r(101)): a value converts in the same way in any subset, so convert all observations and use the result where needed (Example 1).

## Description

`pyconvertu` converts a string variable into a target classification with a JSON mapping of regular expressions: e.g., country names in English, French, Spanish, Russian, Czech, Arabic, or Chinese and ISO 3166-1 alpha-2, alpha-3, or numeric codes into any of these names or codes. It can also return the values of one field of the classification (`__classification`), print its metadata and sources (`__info`), and write a classification of your own from the data in memory to a JSON file (`__dump`). The matching is performed in Python; [`cconv`](https://github.com/econcz/stata-cconv) is a pure Stata (Mata) alternative that reads the same files.

Every value is matched in Unicode normalization form C (NFC) and without leading or trailing whitespace; the first record whose regular expression matches wins, and a value that matches nothing is returned unchanged, as is an empty string, the missing value of a string variable, which is never matched (see [Limitations](#limitations)).

**In plain terms.** A classification is a list of records, each with a regular expression (**regex**) and the fields to convert into, e.g., **iso3** or **name_en**. `pyconvertu` converts each value of *varname* in four steps:

1. **Clean copy.** The value is put into NFC and stripped of leading and trailing whitespace: the characters Python's `str.strip()` removes (U+0009–U+000D, U+001C–U+0020, U+0085, U+00A0, U+1680, U+2000–U+200A, U+2028, U+2029, U+202F, U+205F, and U+3000). Decomposed accents (**e** followed by U+0301) and padding therefore give the same result as the composed, trimmed text.
2. **Patterns.** Every record with a non-empty **regex** and the field `to()` is compiled once, case-insensitively (`re.I`) and without a multiline flag, so **^** and **<span>$</span>** anchor the whole value. A pattern that does not compile is skipped.
3. **First match wins.** The records are tried in the order of the file; the value of the field `to()` of the first record whose pattern matches is returned (the value itself if the field is **null**). A match of zero width, e.g., of **(?=a)**, counts.
4. **Unmatched value.** A value that matches nothing is returned unchanged, not normalized or trimmed; an empty string is not matched at all.

Three properties matter most in practice:

- **The order of the records matters.** The first matching record wins, so a broad pattern placed early takes the values of the records after it. In the bundled classification, every code and every name in the seven languages matches exactly one record, also decomposed and padded. Note that `__dump` writes the records sorted, not in the order of the data.
- **Unmatched text passes through.** The result can mix converted values and unconverted ones; compare it with the input or with the values of the field (`__classification`) to find the values that were not converted (Examples 3 and 7).
- **The patterns are Python** <code><b>re</b></code> **patterns** in every version: R and Julia run them with PCRE2 (rconvertu always sets `perl = TRUE`), [`cconv`](https://github.com/econcz/stata-cconv) with ICU, and MATLAB after a translation. A classification meant for all versions should use the portable subset described in [Classification](#classification).

When reading the results, look first at:

- **unconverted inputs**, i.e., values that are not valid codes of the target field: they matched no record, or a record whose value in the target field is **null** (Example 3); for an exact audit, convert into a field that has a distinct, non-null value in every record, such as **iso3**;
- **empty values**: the field is empty in the matched record (the numeric code of Kosovo, Example 1).

## Classification

**The bundled classification.** **pyconvertu_classification.json** is the ISO 3166-1 list of countries and territories (250 records), the same file as the default classification of [`cconv`](https://github.com/econcz/stata-cconv) and of the Python, R, Julia, and MATLAB versions:

| **iso2** | alpha-2 code, e.g., **AF** |
|:---|:---|
| **iso3** | alpha-3 code, e.g., **AFG** |
| **isoN** | numeric code, three digits as text, e.g., **004** (empty for Kosovo) |
| **name_en** | English short name, e.g., *Afghanistan* |
| **name_fr** | French short name, e.g., *Afghanistan (l')* |
| **name_es** | Spanish short name, e.g., *Afganistán* |
| **name_ru** | Russian short name, e.g., *Афганистан* |
| **name_cs** | Czech short name, e.g., *Afghánistán* |
| **name_ar** | Arabic short name, e.g., *أفغانستان* |
| **name_zh** | Chinese short name, e.g., *阿富汗* |

The regular expressions take the three codes and the names in all seven languages: English, French, Spanish, Russian, Czech, Arabic, and Chinese (with common variants such as *Ivory Coast*, *Burma*, or *Holland*). Every field is thus recognized as input and available as output; a name in another language is returned unchanged unless a pattern takes its spelling. The metadata describe the fields, and the four sources are printed by `__info` (Example 4).

**Other classifications.** Five ancillary classifications in the same format are shipped with every version and are read here with `from()`: **iso0639-2_all.json** (ISO 639 languages, 487 records), **iso4217-2026_all.json** (ISO 4217 currencies, 182, also with the number of minor units **N_minor** and the fund dummy **D_fund**), **isogroups-un_m49.json** (regions of the United Nations M49 standard, 251), **isogroups-imf_weo.json** (country groups of the International Monetary Fund, 196), and **isogroups-eu_ea.json** (European Union and euro area, 28). Their codes and their names in the seven languages are recognized in the same way, and `findfile` gives the path of one. **iso3166-1_all.json**, a copy of the bundled classification, is no longer shipped. The currency file keeps withdrawn codes for historical data (marked **†** in the names), so a conversion through a numeric code can end in another currency: **ANG** gives **532** (**isoN**), the code that ISO 4217 now assigns to **XCG**, so **532** gives **XCG** (**iso3**).

**The classification format.** A classification is a JSON array of records, each with a **regex** and any other fields, followed by one **metadata** object (descriptions of the fields) and one **sources** array:

```text
[
  {
    "regex": "^(.*afgh.*|\\s*AFG\\s*|\\s*AF\\s*|\\s*004\\s*)$",
    "iso2": "AF",
    "iso3": "AFG",
    "isoN": "004",
    "name_en": "Afghanistan",
    "name_fr": "Afghanistan (l')"
  },
  {
    "metadata": {
      "iso3": "ISO 3166-1 alpha-3 code",
      "name_en": "English short name"
    }
  },
  {
    "sources": [
      "[https://www.iso.org/obp/ui/#search](ISO 3166-1)"
    ]
  }
]
```

- **Records.** Only **regex** has a meaning; the other fields are the classifications to convert into. A record without the field `to()` is skipped for that conversion. A record cannot have a key **metadata** or **sources**: an object with one of them holds the metadata or the sources, so `__dump` refuses such a field (r(198)). Elements of the array that are not objects are ignored, and `__dump` writes objects only.
- **Metadata and sources.** One of each; `__info` prints them, one Python dictionary per line. `pyconvertu` does not validate the structure; the Python, R, Julia, and MATLAB versions do with `check_classification()`.
- **Values.** The values of the fields are usually JSON strings. A value that is not a string is stored and printed as its compact JSON text, as by [`cconv`](https://github.com/econcz/stata-cconv): a number as written in the file (e.g., **203**, **1e-09**, or **9007199254740993**), **true** or **false**, and an object or an array without spaces (e.g., **{"x":1}** or **\[1,2\]**). For a **null**, the value being converted is returned. An escaped lone surrogate (e.g., **\\ud800**), which Stata cannot store, becomes U+FFFD. An escaped U+0000 (**\\u0000**) keeps a key apart from every other key, as in [`cconv`](https://github.com/econcz/stata-cconv): **"x\\u0000"** is not **x**; both `pyconvertu` and [`cconv`](https://github.com/econcz/stata-cconv) drop it from a string value or a pattern (**"A\\u0000B"** gives **AB**) and keep it escaped in the compact JSON text of an object or an array (e.g., **{"k":"A\\u0000B"}**).
- **Files.** A classification file must be UTF-8 and valid JSON: **NaN**, **Infinity**, and **-Infinity**, which Python's `json.load()` accepts by default but which are not JSON, stop `pyconvertu` with r(7102). A key repeated in a record keeps its last value, as with `json.load()`. The path may contain any character, e.g., spaces, apostrophes, or non-ASCII letters.
- **Portable patterns.** For a file that works alike in all versions, write the characters themselves (a literal **é**, **č**, **я**, or **中**) rather than **\\xe9**, **\\u00e9**, or **\\N{...}** escapes (PCRE has no **\\u**), **\[0-9\]** rather than **\\d**, and a written-out class such as **\[^a-z0-9_À-ɏͰ-ӿḀ-ỿ\]** rather than **\\W** or **\\b**, as in the bundled files; look-aheads such as **(?!...)** work in every version (in R through PCRE2, which rconvertu always uses), and the bundled patterns stay within 2,045 bytes. Even this subset leaves differences: the engines disagree on special case folds (ICU matches **ß** with **ss** and the ligature U+FB06 with **st**), so test unusual input in each version you use.

**Writing a classification from the data.** <code>pyconvertu &#95;&#95;dump, to(<i>filename</i>)</code> writes the data in memory to *filename* in this format. The first variable holds the headings **Data**, **Metadata**, and **Sources**; each heading starts a section that ends at the next one:

- **Data**: the row after the heading holds the keys, one per variable (e.g., **regex**, **iso3**, and **region**), and each further row is a record with the values of all variables; a key cannot be **metadata** or **sources**, which would make each record the metadata or the sources when the file is read (r(198));
- **Metadata**: each row holds a field in the first variable and its description in the second;
- **Sources**: each row holds the name of a source in the first variable and its URL in the second, written as <b>&#91;</b>*URL*<b>&#93;(</b>*name*<b>)</b>.

A cell of the first variable that begins with **Data**, **Meta**, or **Sources** (after optional spaces) is a heading. Rows with an empty first variable are skipped, numeric variables are written as text (`tostring, force`), and the records, the metadata, and the sources are each sorted and made unique, as `levelsof` would make them. The objects are built in Python and saved with `json.dump(..., ensure_ascii=False, indent=2)`, which escapes quotes and backslashes itself, so a regular expression such as **\\s** needs no extra escaping, and the size of the file is not limited by `c(macrolen)`. The data in memory are left unchanged, and the name of the file is printed (Example 6). Before the file is opened, `__dump` stops with r(198) if a key of the **Data** section is **metadata** or **sources**, and with r(7102) if the file to write is the bundled **pyconvertu_classification.json**; in both cases, nothing is written.

The file is written whole or not at all: `__dump` writes the text to a new temporary file in the folder of *filename*, which must therefore be writable, and renames it over *filename* (`os.replace()`); the temporary file is named after the first 50 characters of the name, so a long name that the system allows is written too. After a failed write, e.g., on a full disk, the temporary file is removed, and an existing file keeps its bytes (r(7102)). A symbolic link is written through: the file it points to is replaced (the temporary file is made in that file's folder), and the link stays a link. Links are followed one at a time by their text (a relative text from the folder of the link), up to 40 links, and the path is used as the system reads it, without normalization: a path that ends in **/** or leads through a folder that does not exist, e.g., a link to **absent/../file**, stops with r(7102) and changes nothing. A path in a device folder (a folder whose real path is in **/dev** or **/proc**), e.g., **/dev/null** or **/dev/stdout** (also when the standard output is redirected to a file), is written directly, also through a link, and links in such a folder are not followed; so is a named pipe, as neither can be replaced. A path that only passes through **/dev**, e.g., **/dev/../tmp/x.json**, whose folder is in fact **/tmp**, is written as any other. An existing file keeps its permission bits, which the temporary file gets only after it has been written and closed (until then, only its owner can read it), and one that cannot be written, e.g., a read-only file, is refused with r(7102); a new file gets the mode 0666 less the umask. As the file is replaced, not rewritten, it belongs to the user who runs Stata, and other hard links to it keep the earlier text.

## Options

### Classification

<code>to(<i>field</i>)</code> names the field of the classification to return: in the bundled classification, **iso2**, **iso3**, **isoN**, **name_en**, **name_fr**, **name_es**, **name_ru**, **name_cs**, **name_ar**, or **name_zh**. Records without this field are skipped; if no record has it, the values are returned unchanged. `to()` is required for a conversion and for `__classification`; `__info` ignores it.

<code>to(<i>filename</i>)</code> with `__dump` names the JSON file to write, which is replaced as a whole if it exists (see [Description](#description)), unless it is the bundled classification (see `from()`); a leading **\~** is the home folder.

<code>from(<i>filename</i>)</code> names a classification JSON file to use instead of the bundled one; a leading **\~** is the home folder. With `__dump`, `from()` is accepted in place of `to()`, as in earlier versions, so that existing do-files keep working. `__dump` needs one of the two, not both (r(198) otherwise), and does not read the bundled classification, so it writes the file even when **pyconvertu_classification.json** is not on the `adopath`. `__dump` writes only the file named in `to()` (or `from()`, kept for compatibility), and never the bundled **pyconvertu_classification.json**, the file read when `from()` is not given: naming it stops `__dump` with r(7102), also through another path to it, e.g., a relative path, a symbolic link, or other letter case on a case-insensitive file system. The other files of the package, e.g., **iso4217-2026_all.json**, are not protected.

### Output

<code>generate(<i>newvar</i>)</code> stores the result in a new string variable: the converted values or, with `__classification`, the values of the field, sorted, one per observation. Observations are added if the classification has more values than the data have observations. Exactly one new variable name is allowed: two or more stop with r(103) before the data are changed.

`replace` replaces *varname* with the converted values; its storage type is promoted as needed, as by `replace`. With both `generate()` and `replace`, the new variable is generated and *varname* is replaced.

`print` prints the result instead of writing it to the data, e.g., to check it before the data are modified. A conversion prints one line with the values as compound-quoted strings separated by commas (<code>&#96;"CZE"', &#96;"SVK"'</code>), and `__classification` prints the sorted values separated by spaces (<code>&#96;"ABW"' &#96;"AFG"'</code>). Stata wraps a printed line longer than the line size (`linesize`) in the Results window and in logs, where a text log starts each continuation line with **&gt;**, so a long line, e.g., that of `__info`, is split there; the variable of `generate()` or the file itself is the reliable copy.

## Remarks

The same converter is available in Python ([pyconvertu](https://github.com/econcz/pyconvertu) 1.3.0), R ([rconvertu](https://github.com/econcz/rconvertu) 1.3.0), Julia ([ConvertU.jl](https://github.com/econcz/ConvertU.jl) 1.1.0, a port of rconvertu), and MATLAB ([mconvertu](https://github.com/econcz/mconvertu) 1.2.0, which needs base MATLAB only and also runs in GNU Octave). The MATLAB package is also available through MATLAB Central File Exchange (entry 185412) and, as `matlab-mconvertu`, in the conda channel `ilyabolotov`, as are the Python, R, and Julia versions (`pyconvertu`, `r-rconvertu`, and `julia-convertu`) and this command (`stata-pyconvertu`). Their READMEs contain the same examples with their output. In Stata, [`cconv`](https://github.com/econcz/stata-cconv) 1.2.0 converts with Mata and **libjson** instead of Python. All six share the bundled classifications and give the same results on their codes and on their names in seven languages.

A conversion of the other versions corresponds to `pyconvertu` *var*`, to() generate()`, `replace`, or `print` (`cconv` alike), their metadata to `__info`, the values of one field to `__classification`, another classification to `from()`, and the writing of a classification to `pyconvertu __dump, to()` (from the data in memory; `cconv __dump` only displays the records). Their validation (`check_classification()`) and the command line of the Python package have no Stata counterpart. An empty string is the missing value of a string variable; both commands leave it unchanged (it is never matched), as the other versions keep missing values, while a string of spaces is cleaned and matched like any other value. `to()` is required.

All versions match the NFC form of the input without outer whitespace, case-insensitively, and without a multiline flag; they take the first matching record (a zero-width match counts) and return unmatched text unchanged. They give the same results on every code and every name in the seven languages of the bundled classification and of the five ancillary ones, converted into each of their fields, in NFC, NFD, and padded form, and on unmatched text; other inputs and classifications can meet the dialect differences listed under [Limitations](#limitations). The five ancillary classifications (languages, currencies, and three sets of country groups) are shipped with every version. All versions read UTF-8 files only, refuse **NaN** and **Infinity**, which are not JSON, when reading and writing, keep the last value of a key repeated in a record, leave elements that are not objects out of a written file, and leave an existing file unchanged after a failed write. They differ in how numbers are kept: `pyconvertu` and `cconv` store a value that is not a string as its compact JSON text, with numbers as written in the file; the Python and MATLAB versions return a field value as stored (a JSON number as a number), and the R and Julia versions as text.

`pyconvertu` and [`cconv`](https://github.com/econcz/stata-cconv) give the same conversions with the bundled classification. Both skip a record without the field `to()` or with a pattern that does not compile, return the value itself for a JSON **null** and the compact JSON text of any other value that is not a string, leave an empty string unchanged, decode the JSON escapes of keys and values, read UTF-8 files only, refuse **NaN** and **Infinity**, promote the storage type with `replace`, reject unknown options, and leave the data unchanged after an error. They differ in the following:

- **print**: `pyconvertu` prints one line of compound-quoted values, while `cconv` prints one value per line;
- **\_\_classification**: `pyconvertu` sorts the values, while `cconv` keeps the order of the file;
- **\_\_info**: `pyconvertu` prints one Python dictionary per line (nothing if the file has no metadata or sources), while `cconv` prints a JSON array (an error if there is none);
- **\_\_dump**: `pyconvertu` writes a JSON file from the data in memory, while `cconv` prints the records of the classification as JSON;
- **invalid JSON**: both stop with **Invalid JSON in ...**, followed by the message of Python's **json** module in `pyconvertu` and by that of `cconv`'s own check; for **NaN**, these are **NaN is not valid JSON** and **invalid value** with its place;
- **speed**: `pyconvertu` matches every value in Python, while `cconv` converts each distinct value once with ICU; with the bundled classification, 100,000 values with five distinct ones take about 16 seconds with `pyconvertu` and 0.7 seconds with `cconv`, and 100,000 distinct values that match nothing about 32 and 98 seconds (Stata 19 MP, macOS arm64).

## Examples

Each example below is self-contained and was run with `pyconvertu` 1.5.0 (Stata 19, Python 3.12, macOS arm64); the results equal those in the READMEs of the other versions. The certification file **pyconvertu_certification.do** asserts them.

```stata
* 1. Names and codes to ISO 3166-1 codes: names in English and French,
* an alpha-2 and a numeric code, Kosovo, and an unknown name. The
* numeric codes are text with three digits (004, not 4); Kosovo has no
* ISO 3166-1 numeric code, so its isoN is empty, and its English name
* carries the footnote mark of the metadata (Kosovo*); Atlantis
* matches no record and is returned unchanged
clear
input strL text
"Czechia"
"Slovaquie"
"DE"
"004"
"Kosovo"
"Atlantis"
end
pyconvertu text, to(iso3) print
pyconvertu text, to(iso3) generate(iso3)
pyconvertu text, to(isoN) generate(isoN)
pyconvertu text, to(name_en) generate(name_en)
list

* if and in are not allowed: to convert a subset, e.g., the first two
* values, convert all of them and replace the subset only
generate strL subset = text
replace subset = iso3 in 1/2
list text subset

* replace converts in place and promotes the storage type as needed:
* the str2 codes become English names (str7), and no value is
* truncated
clear
input str2 text
"DE"
"CZ"
end
pyconvertu text, to(name_en) replace
describe text

* 2. Names in seven languages: any recognized input converts into
* them
clear
input strL text
"Germany"
"Chine"
"United States of America"
end
foreach s in name_cs name_ru name_zh {
    pyconvertu text, to(`s') generate(`s')
}
list

* as input, names in all seven languages are recognized (DEU, CHN,
* JPN, FRA, and EGY); Deutschland would be returned unchanged
clear
input strL text
"Alemania"
"Китай"
"Japonsko"
"法国"
"مصر"
end
pyconvertu text, to(iso3) print

* 3. Accents, padding, and unmatched text: a decomposed accent with
* padding (e + U+0301, a tab), composed and unaccented spellings,
* upper case, an unknown name, an empty string, and the unknown name
* with padding, which it keeps: only the copy that is matched is
* cleaned
clear
input strL text
""
"Côte d'Ivoire"
"Cote d'Ivoire"
"CÔTE D'IVOIRE"
"Atlantis"
""
" Atlantis "
end
replace text = "  Re" + uchar(769) + "union" + char(9) in 1
pyconvertu text, to(iso3) generate(iso3)
list iso3
display "[" iso3[7] "]"

* 4. Metadata and records: __info prints the metadata and the sources,
* and __classification returns the values of one field (250 records)
pyconvertu __info
clear
pyconvertu __classification, to(iso3) generate(iso3)
count

* the complete bundled classification in the data: the other fields
* converted from iso3
local fields iso2 isoN name_en name_fr name_es name_ru name_cs
local fields `fields' name_ar name_zh
foreach s of local fields {
    pyconvertu iso3, to(`s') generate(`s')
}
list if iso3 == "AFG", noobs

* 5. Panel dimensions: ISO 3166-1 alpha-3 codes for the years
* 2000-2020
clear
pyconvertu __classification, to(iso3) generate(iso3)
expand `=(2020 - 2000) + 1'
by iso3, sort: generate year = 2000 + (_n - 1)

* 6. A classification of your own: two records with a field region,
* the metadata, and the sources under the headings Data, Metadata, and
* Sources in the first variable, written to a JSON file with __dump
* (the records are sorted, so AFG comes first)
clear
input strL(v1 v2 v3)
"Data"                       ""                         ""
"regex"                      "iso3"                     "region"
"^(.*czech.*|\s*CZE?\s*)$"   "CZE"                      "Europe"
"^(.*afgh.*|\s*AFG?\s*)$"    "AFG"                      "Asia"
"Metadata"                   ""                         ""
"iso3"                       "ISO 3166-1 alpha-3 code"  ""
"region"                     "Continent"                ""
"Sources"                    ""                         ""
"UN M49"  "https://unstats.un.org/unsd/methodology/m49/"  ""
end
tempfile regions
pyconvertu __dump, to(`regions')
type `regions'

* the file is read with from(), by pyconvertu, cconv, and every other
* version
clear
input strL text
"Czechia"
"AF"
"Atlantis"
"Czech Republic"
" cz "
end
pyconvertu text, to(region) from(`regions') generate(region)
pyconvertu text, to(iso3) from(`regions') generate(iso3)
list
pyconvertu __info, from(`regions')

* 7. ISO 3166-1 alpha-3 codes to numeric codes in a dataset (where
* possible); world-d.dta comes with the wbopendata package from SSC,
* which must be installed first (ssc install wbopendata). The World
* Bank codes that are not ISO 3166-1 codes (e.g., CHI, X1) are
* returned unchanged
sysuse world-d, clear
pyconvertu countrycode, to(isoN) generate(isoN)
list countrycode if isoN == countrycode, noobs

* the same conversion in place, and printed instead of written to the
* data
pyconvertu countrycode, to(isoN) replace
sysuse world-d, clear
pyconvertu countrycode, to(isoN) print

* 8. Dotted and dotless i. An earlier, more specific country
* pattern must win over the later pattern for Guinea
clear
input strL text
"Guinea-Bİssau"
"Guinea-Bıssau"
"Guinea"
"İstanbul"
"Istanbul"
end
pyconvertu text, to(iso3) generate(code)
assert code == "GNB" in 1/2
assert code == "GIN" in 3
assert code == text in 4/5
```

The country file has no rule for the city. In a file of your own, the pattern **^istanbul<span>$</span>** matches all four initials. To distinguish *İstanbul* from *Istanbul*, put **^(?-i:İ)stanbul<span>$</span>** first, with a different result. NFC turns **I** followed by U+0307 into **İ**, but **i** followed by U+0307 remains two characters.

## Stored results

`pyconvertu` stores no results in `r()`, `e()`, or `s()`: the result is the new variable of `generate()`, the replaced *varname*, or the printed output. Results that the commands it calls leave in `r()` (e.g., `r(fn)` of `findfile`) are not results of `pyconvertu`, e.g., not counts of converted values; count them in the data instead.

## Warnings and troubleshooting

`pyconvertu` issues no warnings: a value that matches nothing is not an error and is returned unchanged, and a record whose **regex** does not compile is skipped without notice. Invalid input stops it with one of the error messages below. All options, including the rule that `generate()` names exactly one new variable, are checked and the result is computed before the data are changed, so after an error the data are left unchanged: no new variable, no added observations (those that `__classification` added before a later error are dropped), and no partial `replace`. Each call reads the file anew; the values of an earlier call are never reused.

The error messages, their meaning, and remedies:

**option to() required**

r(198). A conversion or `__classification` was requested without `to()`. *Remedy:* name the field, e.g., `to(iso3)`.

**option to() required: the JSON file to write**

r(198). `__dump` was requested without `to()` (or `from()`, accepted as in earlier versions). *Remedy:* name the file, e.g., `to(regions.json)`.

**options to() and from() may not be combined with \_\_dump**

r(198). `__dump` was given both `to()` and `from()`, so the file to write is ambiguous. *Remedy:* keep `to()`.

**a record cannot have a \`metadata\` or \`sources\` key**

r(198). A key of the **Data** section of `__dump` (the row after the heading) is **metadata** or **sources**, which would make each record of the file the metadata or the sources when it is read; nothing is written. *Remedy:* rename the field.

**must specify either generate, replace, or print option**

r(198). A conversion was requested without `generate()`, `replace`, or `print`. *Remedy:* add one of them.

**must specify either generate or print option**

r(198). `__classification` was requested without `generate()` or `print`. *Remedy:* add one of them.

**must specify either a variable, \_\_classification, \_\_info, or \_\_dump**

r(198). The first argument is neither a variable in the data nor one of the three keywords, e.g., a misspelled variable name. *Remedy:* check the name with `describe`.

**option ... not allowed**

r(198). An option that `pyconvertu` does not have, e.g., a misspelled one; earlier versions ignored it. *Remedy:* check the spelling against [Syntax](#syntax).

**type mismatch**

r(109). The variable to convert is numeric. *Remedy:* convert it with `tostring` or `decode` first.

**variable ... already defined**

r(110). `generate()` names a variable that exists. *Remedy:* choose another name or drop the variable.

**too many variables specified**

r(103). `generate()` names more than one variable, e.g., `generate(iso3 name)`; the data are left unchanged. *Remedy:* name one new variable and call `pyconvertu` once for each field.

**Classification file not found: ...**

r(7102). The file of `from()` does not exist (after a leading **\~** is expanded). *Remedy:* check the path.

**file "pyconvertu_classification.json" not found**

r(601). A conversion, `__classification`, or `__info` was requested without `from()`, and the bundled classification is not on the `adopath` (`__dump` does not need it). *Remedy:* reinstall `pyconvertu`, or name a file with `from()`.

**Unable to read ...: ...**

r(7102). The file exists but cannot be read, e.g., for lack of permission; the message of the system follows. *Remedy:* check the file.

**Invalid JSON in ...: ...**

r(7102). The file is not valid JSON, is not valid UTF-8, or contains **NaN** or **Infinity**; the message follows: that of Python's **json** module, e.g., **Expecting ',' delimiter: line 1 column 32 (char 31)**, **not valid UTF-8**, e.g., for a file saved as Latin-1 or Windows-1252, or **NaN is not valid JSON** (likewise **Infinity** and **-Infinity**). *Remedy:* correct the file at that place, or save it as UTF-8.

**Mapping JSON must be a list of objects**

r(7102). The file is valid JSON but not an array, e.g., a single record. *Remedy:* put the records, the metadata, and the sources into an array.

**Unable to write to ...: ...**

r(7102). `__dump` cannot write the file of `to()`, e.g., because its folder does not exist or is not writable (the message then names the folder, where the temporary file is made), the path ends in **/** or names a folder, more than 40 symbolic links lead to it (**Too many levels of symbolic links**), the file is read-only, or the disk is full; the message of the system follows, and an existing file keeps its bytes. If the file is the bundled classification, the message ends in **it is the bundled classification of pyconvertu**, and nothing is written. *Remedy:* check the path and its permissions, or write to another file and read it with `from()`.

## Limitations

- **Patterns, not a dictionary.** The conversion is as good as the regular expressions: a misspelling or a variant they do not cover is returned unchanged, and an ambiguous name goes to the record that takes it (*Korea* gives **KOR**, *Congo* gives **COG**). There is no fuzzy matching and no transliteration (*Chekhiya* is returned unchanged).
- **Current countries only.** The bundled classification is the current ISO 3166-1 list. Names of former countries are returned unchanged (*Czechoslovakia*, *Yugoslavia*, *USSR*) or matched to a current country where a pattern takes them (*East Germany* gives **DEU**); check historical data before converting them.
- **Seven languages.** Names in languages other than the seven (Example 2) are returned unchanged unless a pattern takes their spelling: *Litauen* gives **LTU**, *Deutschland* is returned unchanged.
- **Normalization.** Only NFC and outer whitespace are normalized; inner whitespace, punctuation, and compatibility forms (e.g., full-width letters) are left to the patterns.
- **Regular-expression dialects.** The same pattern can behave differently in Python's **re**, PCRE2 (R, Julia), ICU ([`cconv`](https://github.com/econcz/stata-cconv)), and MATLAB's **regexp**, e.g., **\\b**, **\\u** escapes, word characters, or special case folds; the portable subset of [Classification](#classification) avoids most of these differences.
- **Sorted output of \_\_dump.** `__dump` sorts the records by their text, i.e., in practice by the regular expression in the first variable, and drops duplicate rows, so the order of the rows in memory is not kept. Where it matters (overlapping patterns), make the patterns mutually exclusive or write the file in another way, e.g., with `json.dump()` in Python.
- **No validation.** `pyconvertu` does not check the structure of a classification file: a file without metadata or sources still converts, and `__info` then prints what it finds; only `__dump` refuses a key **metadata** or **sources** in a record.

## What's new in version 1.5.0

The bundled classification is the updated ISO 3166-1 list with names in seven languages: English, French, Spanish, Russian, Czech, Arabic, and Chinese. Spanish (**name_es**) and Arabic (**name_ar**) are new fields, and the regular expressions now recognize the names in all seven languages, not only the English and French ones: *Alemania*, *Германия*, *Německo*, *ألمانيا*, and *德国* all give **DEU**. The codes are the same, and every English and French name of version 1.4.6 still gives its own record. Some names follow the current sources (e.g., *Česko* is the Czech name of Czechia), and the file lists four sources.

The patterns use one syntax for all versions: literal characters instead of escapes, **\[0-9\]**, a written-out class instead of **\\W**, and look-aheads that keep names of rivers, gulfs, lakes, and cities from matching (*Niger River* and *Mexico City* are returned unchanged). They give the same results in Python's **re**, in PCRE2 (R, where `perl = TRUE` is always on, and Julia), in MATLAB and GNU Octave, and in ICU ([`cconv`](https://github.com/econcz/stata-cconv)). Five ancillary classifications in the same format are shipped with the package: languages (ISO 639), currencies (ISO 4217), and the country groups of the United Nations (M49), the International Monetary Fund, and the European Union; read them with `from()`. The syntax and the options are unchanged.

## Changes in versions 1.4.6 and 1.4.4

Version 1.4.6 gave six long country names used by the International Monetary Fund their own codes (e.g., *Mauritania, Islamic Republic of* gives **MRT**), returned the regional aggregate *Sub-Saharan Africa (excluding high income)* unchanged, and narrowed the regular expressions of six countries. Version 1.4.4 added Example 8 (a specific country rule that takes precedence, and dotted and dotless initials in a custom file) and the installation from conda to the help.

## Changes in version 1.4.2

Version 1.4.2 (previous release 1.3.2) brings `pyconvertu` in line with [`cconv`](https://github.com/econcz/stata-cconv) 1.1.2 and with the Python, R, Julia, and MATLAB versions and updates the bundled classification:

- every value is matched in NFC and without leading or trailing whitespace; a value that matches nothing is returned unchanged;
- the regular expressions are compiled with `re.I` only: the multiline flag `re.M` was dropped, so **^** and **<span>$</span>** anchor the whole value;
- `__dump` builds the JSON objects in Python and saves them with `json.dump()`: quotes and backslashes in the cells are escaped (a quote broke the file, and **\\b**, **\\f**, **\\n**, **\\r**, **\\t**, and **\\u** became JSON escapes), and the size of the file is no longer limited by `c(macrolen)`;
- `__dump` writes the file in `to()`; `from()` is still accepted in its place, as in earlier versions. Without either option, it stops with r(198) (it overwrote the bundled **pyconvertu_classification.json**), and so it does with both; it refuses to write the bundled file, through any path to it, with r(7102) and **Unable to write to ...: it is the bundled classification of pyconvertu** (`to()` or `from()` naming it replaced the file); it does not need the bundled file on the `adopath`;
- `__dump` writes the file whole or not at all, through a temporary file in its folder renamed over it, so a failed write, e.g., on a full disk, leaves an existing file unchanged (it could leave a partial file); a symbolic link is written through, followed one link at a time as the system reads it (up to 40 links), and stays a link; an existing file keeps its permission bits, which the temporary file, readable only by its owner until then, gets after the text is written; a read-only file is refused; and a path in **/dev** or **/proc** (e.g., **/dev/stdout**) and a named pipe, which cannot be replaced, are written directly;
- `__dump` stops with r(198) and **a record cannot have a \`metadata\` or \`sources\` key** when a key of the **Data** section is **metadata** or **sources** (such records were written, and every version read them back as the metadata or the sources);
- an empty string, the missing value of a string variable, is never matched and stays empty (a pattern such as **^<span>$</span>** filled it), and a file with **NaN**, **Infinity**, or **-Infinity**, which are not JSON, stops with **Invalid JSON in ...: NaN is not valid JSON** (it was accepted);
- `__classification` stops with r(7102) when the file cannot be read or is not valid (it could print or store the values of an earlier call);
- an unknown option is an error (r(198)), not ignored, and a numeric variable stops a conversion with **type mismatch** (r(109), was r(7102)); `generate()` must name exactly one new variable and is checked before the data are changed (two names left the observations added by `__classification` behind and stopped with r(103) only then), and `__classification` drops the observations it added if a later step fails; an abbreviated variable name is accepted (it stopped with r(7102));
- a value of the field `to()` that is not a string is stored as its compact JSON text, as by [`cconv`](https://github.com/econcz/stata-cconv): a number as written in the file, **true** or **false**, and an object or an array without spaces (a number or a Boolean stopped with a Python error, and an object with one key gave its key); `__classification` returns such values in the same way, and an escaped lone surrogate becomes U+FFFD (it stopped with a Python error);
- an escaped U+0000 (**\\u0000**) is dropped from a string value and a pattern, as by [`cconv`](https://github.com/econcz/stata-cconv), so **"A\\u0000B"** gives **AB** with `generate()`, `replace`, `print`, `__classification`, and `__info` (only **A** was stored, `print` stopped with a Python error, and a pattern with it matched nothing);
- `print` shows each value of a conversion as one compound-quoted item, whatever it holds: a value with two adjacent double quotes, e.g., **a""b** or the array **\["\\u0000",""\]**, was split into two items;
- the path in `from()` or `to()` and the field in `to()` reach Python through `sfi.Macro`, not as Python code, so an apostrophe in them works (it stopped with r(7102), a Python syntax error);
- a file that cannot be used stops with a specific message, **Classification file not found: ...**, **Unable to read ...: ...**, **Invalid JSON in ...: ...** (also **not valid UTF-8** for a file in another encoding), **Mapping JSON must be a list of objects**, or **Unable to write to ...: ...**, instead of **JSON file does not contain valid entry/dictionary** or a Python traceback;
- the bundled classification is the current ISO 3166-1 list with numeric codes as three-digit text (**004**, was **4**), names in English, French, Czech, Russian, and Chinese (was English and French), and seven sources (was two); the regular expressions recognize the codes and the English and French names;
- the help file was rewritten (the installation, the classification format, the currency and language classifications, the layout read by `__dump`, the stored results, the error messages, the limitations, and the license), and the certification file **pyconvertu_certification.do** was added.

## Author

**Ilya Bolotov**<br>Prague University of Economics and Business<br>Prague, Czech Republic<br>[ilya.bolotov@vse.cz](mailto:ilya.bolotov@vse.cz)

Thanks for citing this software and my works on the topic:

> Bolotov, I. (2021). PYCONVERTU: Stata module to convert a string variable into a classification from the default or user-provided JSON file with the help of Python 3 (version 1.5.0). Available from <https://ideas.repec.org/c/boc/bocode/s458892.html>.

## License

`pyconvertu` is free software under the GNU General Public License, version 3; see the file **LICENSE** at <https://github.com/econcz/stata-pyconvertu>.
