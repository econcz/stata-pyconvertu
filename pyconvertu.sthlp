{smcl}
{* *! version 1.5.0  29dec2026}{...}
{viewerjumpto "Syntax" "pyconvertu##syntax"}{...}
{viewerjumpto "Description" "pyconvertu##description"}{...}
{viewerjumpto "Classification" "pyconvertu##classification"}{...}
{viewerjumpto "Options" "pyconvertu##options"}{...}
{viewerjumpto "Remarks" "pyconvertu##remarks"}{...}
{viewerjumpto "Examples" "pyconvertu##examples"}{...}
{viewerjumpto "Stored results" "pyconvertu##results"}{...}
{viewerjumpto "Warnings and troubleshooting" "pyconvertu##warnings"}{...}
{viewerjumpto "Limitations" "pyconvertu##limitations"}{...}
{viewerjumpto "What's new" "pyconvertu##whatsnew"}{...}

{title:Title}
{phang}
{cmd:pyconvertu} {hline 2} From/to classification converter: converts a
string variable into a classification with a JSON mapping of regular
expressions, by default ISO 3166-1 country codes and names in seven
languages (Python 3)

{title:Requirements}

{phang}
{cmd:pyconvertu} requires Stata 16 or later and a Python 3 installation set
with {cmd:python set exec}; see {helpb python}. The matching is performed in
Python with modules of its standard library ({bf:json}, {bf:re}, and
{bf:unicodedata}), so no additional Python packages are needed. The examples
below were run with Python 3.12; the certification file also passes with
Python 3.10 and 3.14.{p_end}

{phang}
The command itself is installed from SSC (into the PLUS folder; see
{helpb sysdir}):{p_end}

{phang}
{cmd:. ssc install pyconvertu, replace}{p_end}

{phang}
The GitHub release, with the certification file and the five ancillary
classifications, is on
{browse "https://github.com/econcz/stata-pyconvertu":GitHub}; copy its files
into a folder on the {helpb adopath}, e.g., the PERSONAL folder.{p_end}

{pstd}
For version 1.5.0 from conda, run
{cmd:conda install -c ilyabolotov stata-pyconvertu}
in a terminal. Add the package directory to Stata's search path for
the current session (replace {it:prefix} with the environment path):
{p_end}

{phang}
{cmd:. adopath ++ "prefix/share/stata/ado"}{p_end}

{phang}
{cmd:. which pyconvertu}{p_end}

{marker syntax}{...}
{title:Syntax}

{pstd}
Convert a string variable

{p 8 17 2}
{cmd:pyconvertu} {varname}{cmd:,} {opt to(field)}
{c -(}{opth g:enerate(newvar)} | {opt replace} | {opt print}{c )-}
[{opt from(filename)}]

{pstd}
Return the values of one field of the classification

{p 8 17 2}
{cmd:pyconvertu} {cmd:__classification,} {opt to(field)}
{c -(}{opth g:enerate(newvar)} | {opt print}{c )-}
[{opt from(filename)}]

{pstd}
Print the metadata and sources of the classification

{p 8 17 2}
{cmd:pyconvertu} {cmd:__info} [{cmd:,} {opt from(filename)}]

{pstd}
Write a classification from the data in memory to a JSON file

{p 8 17 2}
{cmd:pyconvertu} {cmd:__dump,} {opt to(filename)}

{synoptset 22 tabbed}{...}
{synopthdr}
{synoptline}

{syntab:Classification}
{synopt :{opt to(field)}}Field of the classification to return, e.g.,
        {bf:iso3}. Required for a conversion and for
        {cmd:__classification}; with {cmd:__dump}, {opt to(filename)} names
        the JSON file to write.{p_end}
{synopt :{opt from(filename)}}Classification JSON file (default
        {bf:pyconvertu_classification.json}, the bundled ISO 3166-1
        classification); with {cmd:__dump}, accepted in place of
        {opt to()}, as in earlier versions.{p_end}

{syntab:Output}
{p2coldent :* {opth g:enerate(newvar)}}Store the result in a new string
        variable.{p_end}
{p2coldent :* {opt replace}}Replace {varname} with the converted
        values.{p_end}
{p2coldent :* {opt print}}Print the result and leave the data
        unchanged.{p_end}

{synoptline}
{p2colreset}{...}
{p 4 6 2}
* One of {opt generate()}, {opt replace}, or {opt print} is required for a
conversion, and {opt generate()} or {opt print} for {cmd:__classification}.
{opt print} takes precedence over the other two.{p_end}
{p 4 6 2}
{varname} must be a string variable ({cmd:str}{it:#} or {cmd:strL}). Any
other option is an error (r(198)), and so are {cmd:if} and {cmd:in}
(r(101)): a value converts in the same way in any subset, so convert all
observations and use the result where needed (Example 1).{p_end}

{marker description}{...}
{title:Description}

{pstd}
{cmd:pyconvertu} converts a string variable into a target classification with
a JSON mapping of regular expressions: e.g., country names in English, French,
Spanish, Russian, Czech, Arabic, or Chinese and ISO 3166-1 alpha-2, alpha-3,
or numeric codes into any of these names or codes. It can also return the
values of one field of the classification ({cmd:__classification}), print its
metadata and sources ({cmd:__info}), and write a classification of your own
from the data in memory to a JSON file ({cmd:__dump}). The matching is
performed in Python; {helpb cconv} is a pure Stata (Mata) alternative that
reads the same files.

{pstd}
Every value is matched in Unicode normalization form C (NFC) and without
leading or trailing whitespace; the first record whose regular expression
matches wins, and a value that matches nothing is returned unchanged, as is
an empty string, the missing value of a string variable, which is never
matched (see {help pyconvertu##limitations:Limitations}).

{pstd}
{bf:In plain terms.} A classification is a list of records, each with a
regular expression ({bf:regex}) and the fields to convert into, e.g.,
{bf:iso3} or {bf:name_en}. {cmd:pyconvertu} converts each value of
{varname} in four steps:

{p 8 11 2}
1. {bf:Clean copy.} The value is put into NFC and stripped of leading and
trailing whitespace: the characters Python's {cmd:str.strip()} removes
(U+0009{hline 1}U+000D, U+001C{hline 1}U+0020, U+0085, U+00A0, U+1680,
U+2000{hline 1}U+200A, U+2028, U+2029, U+202F, U+205F, and U+3000).
Decomposed accents ({bf:e} followed by U+0301) and padding therefore give the
same result as the composed, trimmed text.{p_end}
{p 8 11 2}
2. {bf:Patterns.} Every record with a non-empty {bf:regex} and the field
{opt to()} is compiled once, case-insensitively ({cmd:re.I}) and without a
multiline flag, so {bf:^} and {bf:$} anchor the whole value. A pattern that
does not compile is skipped.{p_end}
{p 8 11 2}
3. {bf:First match wins.} The records are tried in the order of the file;
the value of the field {opt to()} of the first record whose pattern matches
is returned (the value itself if the field is {bf:null}). A match of zero
width, e.g., of {bf:(?=a)}, counts.{p_end}
{p 8 11 2}
4. {bf:Unmatched value.} A value that matches nothing is returned unchanged,
not normalized or trimmed; an empty string is not matched at all.{p_end}

{pstd}
Three properties matter most in practice:

{phang2}{c -} {bf:The order of the records matters.} The first matching record
wins, so a broad pattern placed early takes the values of the records after
it. In the bundled classification, every code and every name in the seven
languages matches exactly one record, also decomposed and padded. Note that
{cmd:__dump} writes the records sorted, not in the order of the data.{p_end}
{phang2}{c -} {bf:Unmatched text passes through.} The result can mix
converted values and unconverted ones; compare it with the input or with the
values of the field ({cmd:__classification}) to find the values that were
not converted (Examples 3 and 7).{p_end}
{phang2}{c -} {bf:The patterns are Python {cmd:re} patterns} in every version:
R and Julia run them with PCRE2 (rconvertu always sets {cmd:perl = TRUE}),
{helpb cconv} with ICU, and MATLAB after a translation. A classification meant
for all versions should use the portable subset described in
{help pyconvertu##classification:Classification}.{p_end}

{pstd}
When reading the results, look first at:

{phang2}{c -} {bf:unconverted inputs}, i.e., values that are not valid codes
of the target field: they matched no record, or a record whose value in the
target field is {bf:null} (Example 3); for an exact audit, convert into a
field that has a distinct, non-null value in every record, such as
{bf:iso3};{p_end}
{phang2}{c -} {bf:empty values}: the field is empty in the matched record
(the numeric code of Kosovo, Example 1).{p_end}

{marker classification}{...}
{title:Classification}

{pstd}
{bf:The bundled classification.} {bf:pyconvertu_classification.json} is the
ISO 3166-1 list of countries and territories (250 records), the same file as
the default classification of {helpb cconv} and of the Python, R, Julia, and
MATLAB versions:

{p2colset 9 21 23 2}{...}
{p2col :{bf:iso2}}alpha-2 code, e.g., {bf:AF}{p_end}
{p2col :{bf:iso3}}alpha-3 code, e.g., {bf:AFG}{p_end}
{p2col :{bf:isoN}}numeric code, three digits as text, e.g., {bf:004} (empty
for Kosovo){p_end}
{p2col :{bf:name_en}}English short name, e.g., {it:Afghanistan}{p_end}
{p2col :{bf:name_fr}}French short name, e.g., {it:Afghanistan (l')}{p_end}
{p2col :{bf:name_es}}Spanish short name, e.g., {it:Afganistán}{p_end}
{p2col :{bf:name_ru}}Russian short name, e.g., {it:Афганистан}{p_end}
{p2col :{bf:name_cs}}Czech short name, e.g., {it:Afghánistán}{p_end}
{p2col :{bf:name_ar}}Arabic short name, e.g., {it:أفغانستان}{p_end}
{p2col :{bf:name_zh}}Chinese short name, e.g., {it:阿富汗}{p_end}
{p2colreset}{...}

{pstd}
The regular expressions take the three codes and the names in all seven
languages: English, French, Spanish, Russian, Czech, Arabic, and Chinese (with
common variants such as {it:Ivory Coast}, {it:Burma}, or {it:Holland}). Every
field is thus recognized as input and available as output; a name in another
language is returned unchanged unless a pattern takes its spelling. The
metadata describe the fields, and the four sources are printed by {cmd:__info}
(Example 4).

{pstd}
{bf:Other classifications.} Five ancillary classifications in the same format
are shipped with every version and are read here with {opt from()}:
{bf:iso0639-2_all.json} (ISO 639 languages, 487 records),
{bf:iso4217-2026_all.json} (ISO 4217 currencies, 182, also with the number of
minor units {bf:N_minor} and the fund dummy {bf:D_fund}),
{bf:isogroups-un_m49.json} (regions of the United Nations M49 standard, 251),
{bf:isogroups-imf_weo.json} (country groups of the International Monetary
Fund, 196), and {bf:isogroups-eu_ea.json} (European Union and euro area, 28).
Their codes and their names in the seven languages are recognized in the same
way, and {helpb findfile} gives the path of one. {bf:iso3166-1_all.json}, a
copy of the bundled classification, is no longer shipped. The currency file
keeps withdrawn codes for historical data (marked {bf:†} in the names), so a
conversion through a numeric code can end in another currency: {bf:ANG} gives
{bf:532} ({bf:isoN}), the code that ISO 4217 now assigns to {bf:XCG}, so
{bf:532} gives {bf:XCG} ({bf:iso3}).

{pstd}
{bf:The classification format.} A classification is a JSON array of
records, each with a {bf:regex} and any other fields, followed by one
{bf:metadata} object (descriptions of the fields) and one {bf:sources}
array:

        [
          {c -(}
            "regex": "^(.*afgh.*|\\s*AFG\\s*|\\s*AF\\s*|\\s*004\\s*)$",
            "iso2": "AF",
            "iso3": "AFG",
            "isoN": "004",
            "name_en": "Afghanistan",
            "name_fr": "Afghanistan (l')"
          {c )-},
          {c -(}
            "metadata": {c -(}
              "iso3": "ISO 3166-1 alpha-3 code",
              "name_en": "English short name"
            {c )-}
          {c )-},
          {c -(}
            "sources": [
              "[https://www.iso.org/obp/ui/#search](ISO 3166-1)"
            ]
          {c )-}
        ]

{phang2}{c -} {bf:Records.} Only {bf:regex} has a meaning; the other fields
are the classifications to convert into. A record without the field
{opt to()} is skipped for that conversion. A record cannot have a key
{bf:metadata} or {bf:sources}: an object with one of them holds the metadata
or the sources, so {cmd:__dump} refuses such a field (r(198)). Elements of
the array that are not objects are ignored, and {cmd:__dump} writes objects
only.{p_end}
{phang2}{c -} {bf:Metadata and sources.} One of each; {cmd:__info} prints
them, one Python dictionary per line. {cmd:pyconvertu} does not validate the
structure; the Python, R, Julia, and MATLAB versions do with
{cmd:check_classification()}.{p_end}
{phang2}{c -} {bf:Values.} The values of the fields are usually JSON
strings. A value that is not a string is stored and printed as its compact
JSON text, as by {helpb cconv}: a number as written in the file (e.g.,
{bf:203}, {bf:1e-09}, or {bf:9007199254740993}), {bf:true} or {bf:false},
and an object or an array without spaces (e.g., {bf:{c -(}"x":1{c )-}} or
{bf:[1,2]}). For a {bf:null}, the value being converted is returned. An
escaped lone surrogate (e.g., {bf:\ud800}), which Stata cannot store,
becomes U+FFFD. An escaped U+0000 ({bf:\u0000}) keeps a key apart from every
other key, as in {helpb cconv}: {bf:"x\u0000"} is not {bf:x}; both
{cmd:pyconvertu} and {helpb cconv} drop it from a string value or a pattern
({bf:"A\u0000B"} gives {bf:AB}) and keep it escaped in the compact JSON text
of an object or an array (e.g., {bf:{c -(}"k":"A\u0000B"{c )-}}).{p_end}
{phang2}{c -} {bf:Files.} A classification file must be UTF-8 and valid
JSON: {bf:NaN}, {bf:Infinity}, and {bf:-Infinity}, which Python's
{cmd:json.load()} accepts by default but which are not JSON, stop
{cmd:pyconvertu} with r(7102). A key repeated in a record keeps its last
value, as with {cmd:json.load()}. The path may contain any character, e.g.,
spaces, apostrophes, or non-ASCII letters.{p_end}
{phang2}{c -} {bf:Portable patterns.} For a file that works alike in all
versions, write the characters themselves (a literal {bf:é}, {bf:č}, {bf:я}, or
{bf:中}) rather than {bf:\xe9}, {bf:\u00e9}, or {bf:\N{c -(}...{c )-}} escapes
(PCRE has no {bf:\u}), {bf:[0-9]} rather than {bf:\d}, and a written-out class
such as {bf:[^a-z0-9_À-ɏͰ-ӿḀ-ỿ]} rather than {bf:\W} or {bf:\b}, as in the
bundled files; look-aheads such as {bf:(?!...)} work in every version (in R
through PCRE2, which rconvertu always uses), and the bundled patterns stay
within 2,045 bytes. Even this subset leaves differences: the engines disagree on
special case folds (ICU matches {bf:ß} with {bf:ss} and the ligature U+FB06 with
{bf:st}), so test unusual input in each version you use.{p_end}

{pstd}
{bf:Writing a classification from the data.} {cmd:pyconvertu __dump,}
{opt to(filename)} writes the data in memory to {it:filename} in this
format. The first variable holds the headings {bf:Data}, {bf:Metadata}, and
{bf:Sources}; each heading starts a section that ends at the next one:

{p 8 10 2}
{c -} {bf:Data}: the row after the heading holds the keys, one per variable
(e.g., {bf:regex}, {bf:iso3}, and {bf:region}), and each further row is a
record with the values of all variables; a key cannot be {bf:metadata} or
{bf:sources}, which would make each record the metadata or the sources when
the file is read (r(198));{p_end}
{p 8 10 2}
{c -} {bf:Metadata}: each row holds a field in the first variable and its
description in the second;{p_end}
{p 8 10 2}
{c -} {bf:Sources}: each row holds the name of a source in the first variable
and its URL in the second, written as
{bf:[}{it:URL}{bf:](}{it:name}{bf:)}.{p_end}

{pstd}
A cell of the first variable that begins with {bf:Data}, {bf:Meta}, or
{bf:Sources} (after optional spaces) is a heading. Rows with an empty first
variable are skipped, numeric variables are written as text
({cmd:tostring, force}), and the records, the metadata, and the sources are
each sorted and made unique, as {helpb levelsof} would make them. The
objects are built in Python and saved with
{cmd:json.dump(..., ensure_ascii=False, indent=2)}, which escapes quotes and
backslashes itself, so a regular expression such as {bf:\s} needs no extra
escaping, and the size of the file is not limited by {cmd:c(macrolen)}. The
data in memory are left unchanged, and the name of the file is printed
(Example 6). Before the file is opened, {cmd:__dump} stops with r(198) if a
key of the {bf:Data} section is {bf:metadata} or {bf:sources}, and with
r(7102) if the file to write is the bundled
{bf:pyconvertu_classification.json}; in both cases, nothing is written.

{pstd}
The file is written whole or not at all: {cmd:__dump} writes the text to a
new temporary file in the folder of {it:filename}, which must therefore be
writable, and renames it over {it:filename} ({cmd:os.replace()}); the
temporary file is named after the first 50 characters of the name, so a
long name that the system allows is written too. After a failed write,
e.g., on a full disk, the temporary file is removed, and an existing file
keeps its bytes (r(7102)). A symbolic link is written through: the file it
points to is replaced (the temporary file is made in that file's folder),
and the link stays a link. Links are followed one at a time by their text
(a relative text from the folder of the link), up to 40 links, and the path
is used as the system reads it, without normalization: a path that ends in
{bf:/} or leads through a folder that does not exist, e.g., a link to
{bf:absent/../file}, stops with r(7102) and changes nothing. A path in a
device folder (a folder whose real path is in {bf:/dev} or {bf:/proc}),
e.g., {bf:/dev/null} or {bf:/dev/stdout} (also when the standard output is
redirected to a file), is written directly, also through a link, and links
in such a folder are not followed; so is a named pipe, as neither can be
replaced. A path that only passes through {bf:/dev}, e.g.,
{bf:/dev/../tmp/x.json}, whose folder is in fact {bf:/tmp}, is written as
any other. An existing file keeps its permission bits, which the temporary
file gets only after it has been written and closed (until then, only its
owner can read it), and one that cannot be written, e.g., a read-only
file, is refused with r(7102); a new file gets the mode 0666 less the
umask. As the file is replaced, not rewritten, it belongs to the user who
runs Stata, and other hard links to it keep the earlier text.

{marker options}{...}
{title:Options}

{dlgtab:Classification}

{phang}
{opt to(field)} names the field of the classification to return: in the
bundled classification, {bf:iso2}, {bf:iso3}, {bf:isoN}, {bf:name_en},
{bf:name_fr}, {bf:name_es}, {bf:name_ru}, {bf:name_cs}, {bf:name_ar}, or
{bf:name_zh}. Records without this field are skipped; if no record has it, the
values are returned unchanged. {opt to()} is required for a conversion and for
{cmd:__classification}; {cmd:__info} ignores it.

{phang}
{opt to(filename)} with {cmd:__dump} names the JSON file to write, which is
replaced as a whole if it exists (see
{help pyconvertu##description:Description}), unless it is the bundled
classification (see {opt from()}); a leading {bf:~} is the home folder.

{phang}
{opt from(filename)} names a classification JSON file to use instead of the
bundled one; a leading {bf:~} is the home folder. With {cmd:__dump},
{opt from()} is accepted in place of {opt to()}, as in earlier versions, so
that existing do-files keep working. {cmd:__dump} needs one of the two, not
both (r(198) otherwise), and does not read the bundled classification, so it
writes the file even when {bf:pyconvertu_classification.json} is not on the
{helpb adopath}. {cmd:__dump} writes only the file named in {opt to()} (or
{opt from()}, kept for compatibility), and never the bundled
{bf:pyconvertu_classification.json}, the file read when {opt from()} is not
given: naming it stops {cmd:__dump} with r(7102), also through another path
to it, e.g., a relative path, a symbolic link, or other letter case on a
case-insensitive file system. The other files of the package, e.g.,
{bf:iso4217-2026_all.json}, are not protected.

{dlgtab:Output}

{phang}
{opth generate(newvar)} stores the result in a new string variable: the
converted values or, with {cmd:__classification}, the values of the field,
sorted, one per observation. Observations are added if the classification
has more values than the data have observations. Exactly one new variable
name is allowed: two or more stop with r(103) before the data are
changed.

{phang}
{opt replace} replaces {varname} with the converted values; its storage type
is promoted as needed, as by {helpb replace}. With both {opt generate()}
and {opt replace}, the new variable is generated and {varname} is
replaced.

{phang}
{opt print} prints the result instead of writing it to the data, e.g., to
check it before the data are modified. A conversion prints one line with the
values as compound-quoted strings separated by commas
({cmd:`"CZE"', `"SVK"'}), and {cmd:__classification} prints the sorted
values separated by spaces ({cmd:`"ABW"' `"AFG"'}). Stata wraps a printed
line longer than the line size ({helpb linesize}) in the Results window and
in logs, where a text log starts each continuation line with {bf:>}, so a
long line, e.g., that of {cmd:__info}, is split there; the variable of
{opt generate()} or the file itself is the reliable copy.

{marker remarks}{...}
{title:Remarks}

{pstd}
The same converter is available in Python
({browse "https://github.com/econcz/pyconvertu":pyconvertu} 1.3.0), R
({browse "https://github.com/econcz/rconvertu":rconvertu} 1.3.0),
Julia ({browse "https://github.com/econcz/ConvertU.jl":ConvertU.jl} 1.1.0,
a port of rconvertu), and MATLAB
({browse "https://github.com/econcz/mconvertu":mconvertu} 1.2.0, which
needs base MATLAB only and also runs in GNU Octave). The MATLAB package is
also available through MATLAB Central File Exchange (entry 185412)
and, as {cmd:matlab-mconvertu}, in the conda channel {cmd:ilyabolotov}, as
are the Python, R, and Julia versions ({cmd:pyconvertu},
{cmd:r-rconvertu}, and {cmd:julia-convertu}) and this command
({cmd:stata-pyconvertu}). Their READMEs contain the same examples with their
output. In Stata, {helpb cconv}
1.2.0 converts with Mata and {bf:libjson} instead of Python. All six share
the bundled classifications and give the same results on their codes and on
their names in seven languages.

{pstd}
A conversion of the other versions corresponds to
{cmd:pyconvertu} {it:var}{cmd:, to() generate()}, {opt replace}, or
{opt print} ({cmd:cconv} alike), their metadata to {cmd:__info}, the values
of one field to {cmd:__classification}, another classification to
{opt from()}, and the writing of a classification to
{cmd:pyconvertu __dump, to()} (from the data in memory; {cmd:cconv __dump}
only displays the records). Their validation ({cmd:check_classification()})
and the command line of the Python package have no Stata counterpart. An
empty string is the missing value of a string variable; both commands leave
it unchanged (it is never matched), as the other versions keep missing
values, while a string of spaces is cleaned and matched like any other
value. {opt to()} is required.

{pstd}
All versions match the NFC form of the input without outer whitespace,
case-insensitively, and without a multiline flag; they take the first
matching record (a zero-width match counts) and return unmatched text
unchanged. They give the same results on every code and every name in the
seven languages of the bundled classification and of the five ancillary
ones, converted into each of their fields, in NFC, NFD, and padded form, and
on unmatched text; other inputs and classifications can meet the dialect
differences listed under {help pyconvertu##limitations:Limitations}. The
five ancillary classifications (languages, currencies, and three sets of
country groups) are shipped with every version. All versions read
UTF-8 files only, refuse {bf:NaN} and {bf:Infinity}, which are not JSON,
when reading and writing, keep the last value of a key repeated in a record,
leave elements that are not objects out of a written file, and leave an
existing file unchanged after a failed write. They differ in how numbers are
kept: {cmd:pyconvertu} and {cmd:cconv} store a
value that is not a string as its compact JSON text, with numbers as written
in the file; the Python and MATLAB versions return a field value as stored
(a JSON number as a number), and the R and Julia versions as text.

{pstd}
{cmd:pyconvertu} and {helpb cconv} give the same conversions with the
bundled classification. Both skip a record without the field {opt to()}
or with a pattern that does not compile, return the value itself for a JSON
{bf:null} and the compact JSON text of any other value that is not a string,
leave an empty string unchanged, decode the JSON escapes of keys and values,
read UTF-8 files only, refuse {bf:NaN} and {bf:Infinity}, promote the
storage type with {opt replace}, reject unknown options, and leave the data
unchanged after an error. They differ in the following:

{phang2}{c -} {bf:print}: {cmd:pyconvertu} prints one line of
compound-quoted values, while {cmd:cconv} prints one value per line;{p_end}
{phang2}{c -} {bf:__classification}: {cmd:pyconvertu} sorts the values,
while {cmd:cconv} keeps the order of the file;{p_end}
{phang2}{c -} {bf:__info}: {cmd:pyconvertu} prints one Python dictionary per
line (nothing if the file has no metadata or sources), while {cmd:cconv}
prints a JSON array (an error if there is none);{p_end}
{phang2}{c -} {bf:__dump}: {cmd:pyconvertu} writes a JSON file from the data
in memory, while {cmd:cconv} prints the records of the classification as
JSON;{p_end}
{phang2}{c -} {bf:invalid JSON}: both stop with {bf:Invalid JSON in ...},
followed by the message of Python's {bf:json} module in {cmd:pyconvertu} and
by that of {cmd:cconv}'s own check; for {bf:NaN}, these are
{bf:NaN is not valid JSON} and {bf:invalid value} with its place;{p_end}
{phang2}{c -} {bf:speed}: {cmd:pyconvertu} matches every value in Python,
while {cmd:cconv} converts each distinct value once with ICU; with the bundled
classification, 100,000 values with five distinct ones take about 16 seconds
with {cmd:pyconvertu} and 0.7 seconds with {cmd:cconv}, and 100,000 distinct
values that match nothing about 32 and 98 seconds (Stata 19 MP, macOS
arm64).{p_end}

{marker examples}{...}
{title:Examples}

{pstd}
Each example below is self-contained and was run with {cmd:pyconvertu} 1.5.0
(Stata 19, Python 3.12, macOS arm64); the results equal those in the READMEs
of the other versions. The certification file
{bf:pyconvertu_certification.do} asserts them.

        * 1. Names and codes to ISO 3166-1 codes: names in English and French,
        * an alpha-2 and a numeric code, Kosovo, and an unknown name. The
        * numeric codes are text with three digits (004, not 4); Kosovo has no
        * ISO 3166-1 numeric code, so its isoN is empty, and its English name
        * carries the footnote mark of the metadata (Kosovo*); Atlantis
        * matches no record and is returned unchanged
        {cmd:. clear}
        {cmd:. input strL text}
        {cmd:  "Czechia"}
        {cmd:  "Slovaquie"}
        {cmd:  "DE"}
        {cmd:  "004"}
        {cmd:  "Kosovo"}
        {cmd:  "Atlantis"}
        {cmd:  end}
        {cmd:. pyconvertu text, to(iso3) print}
        {cmd:. pyconvertu text, to(iso3) generate(iso3)}
        {cmd:. pyconvertu text, to(isoN) generate(isoN)}
        {cmd:. pyconvertu text, to(name_en) generate(name_en)}
        {cmd:. list}

        * if and in are not allowed: to convert a subset, e.g., the first two
        * values, convert all of them and replace the subset only
        {cmd:. generate strL subset = text}
        {cmd:. replace subset = iso3 in 1/2}
        {cmd:. list text subset}

        * replace converts in place and promotes the storage type as needed:
        * the str2 codes become English names (str7), and no value is
        * truncated
        {cmd:. clear}
        {cmd:. input str2 text}
        {cmd:  "DE"}
        {cmd:  "CZ"}
        {cmd:  end}
        {cmd:. pyconvertu text, to(name_en) replace}
        {cmd:. describe text}

        * 2. Names in seven languages: any recognized input converts into
        * them
        {cmd:. clear}
        {cmd:. input strL text}
        {cmd:  "Germany"}
        {cmd:  "Chine"}
        {cmd:  "United States of America"}
        {cmd:  end}
        {cmd:. foreach s in name_cs name_ru name_zh {c -(}}
        {cmd:.     pyconvertu text, to(`s') generate(`s')}
        {cmd:. {c )-}}
        {cmd:. list}

        * as input, names in all seven languages are recognized (DEU, CHN,
        * JPN, FRA, and EGY); Deutschland would be returned unchanged
        {cmd:. clear}
        {cmd:. input strL text}
        {cmd:  "Alemania"}
        {cmd:  "Китай"}
        {cmd:  "Japonsko"}
        {cmd:  "法国"}
        {cmd:  "مصر"}
        {cmd:  end}
        {cmd:. pyconvertu text, to(iso3) print}

        * 3. Accents, padding, and unmatched text: a decomposed accent with
        * padding (e + U+0301, a tab), composed and unaccented spellings,
        * upper case, an unknown name, an empty string, and the unknown name
        * with padding, which it keeps: only the copy that is matched is
        * cleaned
        {cmd:. clear}
        {cmd:. input strL text}
        {cmd:  ""}
        {cmd:  "Côte d'Ivoire"}
        {cmd:  "Cote d'Ivoire"}
        {cmd:  "CÔTE D'IVOIRE"}
        {cmd:  "Atlantis"}
        {cmd:  ""}
        {cmd:  " Atlantis "}
        {cmd:  end}
        {cmd:. replace text = "  Re" + uchar(769) + "union" + char(9) in 1}
        {cmd:. pyconvertu text, to(iso3) generate(iso3)}
        {cmd:. list iso3}
        {cmd:. display "[" iso3[7] "]"}

        * 4. Metadata and records: __info prints the metadata and the sources,
        * and __classification returns the values of one field (250 records)
        {cmd:. pyconvertu __info}
        {cmd:. clear}
        {cmd:. pyconvertu __classification, to(iso3) generate(iso3)}
        {cmd:. count}

        * the complete bundled classification in the data: the other fields
        * converted from iso3
        {cmd:. local fields iso2 isoN name_en name_fr name_es name_ru name_cs}
        {cmd:. local fields `fields' name_ar name_zh}
        {cmd:. foreach s of local fields {c -(}}
        {cmd:.     pyconvertu iso3, to(`s') generate(`s')}
        {cmd:. {c )-}}
        {cmd:. list if iso3 == "AFG", noobs}

        * 5. Panel dimensions: ISO 3166-1 alpha-3 codes for the years
        * 2000-2020
        {cmd:. clear}
        {cmd:. pyconvertu __classification, to(iso3) generate(iso3)}
        {cmd:. expand `=(2020 - 2000) + 1'}
        {cmd:. by iso3, sort: generate year = 2000 + (_n - 1)}

        * 6. A classification of your own: two records with a field region,
        * the metadata, and the sources under the headings Data, Metadata, and
        * Sources in the first variable, written to a JSON file with __dump
        * (the records are sorted, so AFG comes first)
        {cmd:. clear}
        {cmd:. input strL(v1 v2 v3)}
        {cmd:  "Data"                       ""                         ""}
        {cmd:  "regex"                      "iso3"                     "region"}
        {cmd:  "^(.*czech.*|\s*CZE?\s*)$"   "CZE"                      "Europe"}
        {cmd:  "^(.*afgh.*|\s*AFG?\s*)$"    "AFG"                      "Asia"}
        {cmd:  "Metadata"                   ""                         ""}
        {cmd:  "iso3"                       "ISO 3166-1 alpha-3 code"  ""}
        {cmd:  "region"                     "Continent"                ""}
        {cmd:  "Sources"                    ""                         ""}
        {cmd:  "UN M49"  "https://unstats.un.org/unsd/methodology/m49/"  ""}
        {cmd:  end}
        {cmd:. tempfile regions}
        {cmd:. pyconvertu __dump, to(`regions')}
        {cmd:. type `regions'}

        * the file is read with from(), by pyconvertu, cconv, and every other
        * version
        {cmd:. clear}
        {cmd:. input strL text}
        {cmd:  "Czechia"}
        {cmd:  "AF"}
        {cmd:  "Atlantis"}
        {cmd:  "Czech Republic"}
        {cmd:  " cz "}
        {cmd:  end}
        {cmd:. pyconvertu text, to(region) from(`regions') generate(region)}
        {cmd:. pyconvertu text, to(iso3) from(`regions') generate(iso3)}
        {cmd:. list}
        {cmd:. pyconvertu __info, from(`regions')}

        * 7. ISO 3166-1 alpha-3 codes to numeric codes in a dataset (where
        * possible); world-d.dta comes with the wbopendata package from SSC,
        * which must be installed first (ssc install wbopendata). The World
        * Bank codes that are not ISO 3166-1 codes (e.g., CHI, X1) are
        * returned unchanged
        {cmd:. sysuse world-d, clear}
        {cmd:. pyconvertu countrycode, to(isoN) generate(isoN)}
        {cmd:. list countrycode if isoN == countrycode, noobs}

        * the same conversion in place, and printed instead of written to the
        * data
        {cmd:. pyconvertu countrycode, to(isoN) replace}
        {cmd:. sysuse world-d, clear}
        {cmd:. pyconvertu countrycode, to(isoN) print}

        * 8. Dotted and dotless i. An earlier, more specific country
        * pattern must win over the later pattern for Guinea
        {cmd:. clear}
        {cmd:. input strL text}
        {cmd:  "Guinea-Bİssau"}
        {cmd:  "Guinea-Bıssau"}
        {cmd:  "Guinea"}
        {cmd:  "İstanbul"}
        {cmd:  "Istanbul"}
        {cmd:  end}
        {cmd:. pyconvertu text, to(iso3) generate(code)}
        {cmd:. assert code == "GNB" in 1/2}
        {cmd:. assert code == "GIN" in 3}
        {cmd:. assert code == text in 4/5}

{pstd}
The country file has no rule for the city. In a file of your own, the
pattern {bf:^istanbul$} matches all four initials. To distinguish
{it:İstanbul} from {it:Istanbul}, put {bf:^(?-i:İ)stanbul$} first, with a
different result. NFC turns {bf:I} followed by U+0307 into {bf:İ}, but
{bf:i} followed by U+0307 remains two characters.

{marker results}{...}
{title:Stored results}

{pstd}
{cmd:pyconvertu} stores no results in {cmd:r()}, {cmd:e()}, or {cmd:s()}:
the result is the new variable of {opt generate()}, the replaced
{varname}, or the printed output. Results that the commands it calls leave
in {cmd:r()} (e.g., {cmd:r(fn)} of {helpb findfile}) are not results of
{cmd:pyconvertu}, e.g., not counts of converted values; count them in the
data instead.

{marker warnings}{...}
{title:Warnings and troubleshooting}

{pstd}
{cmd:pyconvertu} issues no warnings: a value that matches nothing is not an
error and is returned unchanged, and a record whose {bf:regex} does not
compile is skipped without notice. Invalid input stops it with one of the
error messages below. All options, including the rule that {opt generate()}
names exactly one new variable, are checked and the result is computed
before the data are changed, so after an error the data are left unchanged:
no new variable, no added observations (those that {cmd:__classification}
added before a later error are dropped), and no partial {opt replace}. Each
call reads the file anew; the values of an earlier call are never reused.

{pstd}
The error messages, their meaning, and remedies:

{phang}{bf:option to() required}{p_end}
{pmore}r(198). A conversion or {cmd:__classification} was requested without
{opt to()}. {it:Remedy:} name the field, e.g., {cmd:to(iso3)}.{p_end}

{phang}{bf:option to() required: the JSON file to write}{p_end}
{pmore}r(198). {cmd:__dump} was requested without {opt to()} (or
{opt from()}, accepted as in earlier versions). {it:Remedy:} name the file,
e.g., {cmd:to(regions.json)}.{p_end}

{phang}{bf:options to() and from() may not be combined with __dump}{p_end}
{pmore}r(198). {cmd:__dump} was given both {opt to()} and {opt from()}, so
the file to write is ambiguous. {it:Remedy:} keep {opt to()}.{p_end}

{phang}{bf:a record cannot have a `metadata` or `sources` key}{p_end}
{pmore}r(198). A key of the {bf:Data} section of {cmd:__dump} (the row after
the heading) is {bf:metadata} or {bf:sources}, which would make each record
of the file the metadata or the sources when it is read; nothing is written.
{it:Remedy:} rename the field.{p_end}

{phang}{bf:must specify either generate, replace, or print option}{p_end}
{pmore}r(198). A conversion was requested without {opt generate()},
{opt replace}, or {opt print}. {it:Remedy:} add one of them.{p_end}

{phang}{bf:must specify either generate or print option}{p_end}
{pmore}r(198). {cmd:__classification} was requested without
{opt generate()} or {opt print}. {it:Remedy:} add one of them.{p_end}

{phang}{bf:must specify either a variable, __classification, __info, or}
{bf:__dump}{p_end}
{pmore}r(198). The first argument is neither a variable in the data nor one
of the three keywords, e.g., a misspelled variable name.
{it:Remedy:} check the name with {helpb describe}.{p_end}

{phang}{bf:option ... not allowed}{p_end}
{pmore}r(198). An option that {cmd:pyconvertu} does not have, e.g., a
misspelled one; earlier versions ignored it. {it:Remedy:} check the
spelling against {help pyconvertu##syntax:Syntax}.{p_end}

{phang}{bf:type mismatch}{p_end}
{pmore}r(109). The variable to convert is numeric. {it:Remedy:} convert it
with {helpb tostring} or {helpb decode} first.{p_end}

{phang}{bf:variable ... already defined}{p_end}
{pmore}r(110). {opt generate()} names a variable that exists.
{it:Remedy:} choose another name or drop the variable.{p_end}

{phang}{bf:too many variables specified}{p_end}
{pmore}r(103). {opt generate()} names more than one variable, e.g.,
{cmd:generate(iso3 name)}; the data are left unchanged. {it:Remedy:} name
one new variable and call {cmd:pyconvertu} once for each field.{p_end}

{phang}{bf:Classification file not found: ...}{p_end}
{pmore}r(7102). The file of {opt from()} does not exist (after a leading
{bf:~} is expanded). {it:Remedy:} check the path.{p_end}

{phang}{bf:file "pyconvertu_classification.json" not found}{p_end}
{pmore}r(601). A conversion, {cmd:__classification}, or {cmd:__info} was
requested without {opt from()}, and the bundled classification is not on the
{helpb adopath} ({cmd:__dump} does not need it). {it:Remedy:} reinstall
{cmd:pyconvertu}, or name a file with {opt from()}.{p_end}

{phang}{bf:Unable to read ...: ...}{p_end}
{pmore}r(7102). The file exists but cannot be read, e.g., for lack of
permission; the message of the system follows. {it:Remedy:} check the
file.{p_end}

{phang}{bf:Invalid JSON in ...: ...}{p_end}
{pmore}r(7102). The file is not valid JSON, is not valid UTF-8, or contains
{bf:NaN} or {bf:Infinity}; the message follows: that of Python's {bf:json}
module, e.g., {bf:Expecting ',' delimiter: line 1 column 32 (char 31)},
{bf:not valid UTF-8}, e.g., for a file saved as Latin-1 or Windows-1252, or
{bf:NaN is not valid JSON} (likewise {bf:Infinity} and {bf:-Infinity}).
{it:Remedy:} correct the file at that place, or save it as UTF-8.{p_end}

{phang}{bf:Mapping JSON must be a list of objects}{p_end}
{pmore}r(7102). The file is valid JSON but not an array, e.g., a single
record. {it:Remedy:} put the records, the metadata, and the sources into
an array.{p_end}

{phang}{bf:Unable to write to ...: ...}{p_end}
{pmore}r(7102). {cmd:__dump} cannot write the file of {opt to()}, e.g.,
because its folder does not exist or is not writable (the message then
names the folder, where the temporary file is made), the path ends in
{bf:/} or names a folder, more than 40 symbolic links lead to it
({bf:Too many levels of symbolic links}), the file is read-only, or the
disk is full; the message of the system follows, and an existing file
keeps its bytes. If the file is the bundled classification, the message
ends in {bf:it is the bundled classification of pyconvertu}, and nothing
is written. {it:Remedy:} check the path and its permissions, or write to
another file and read it with
{opt from()}.{p_end}

{marker limitations}{...}
{title:Limitations}

{phang}{c -} {bf:Patterns, not a dictionary.} The conversion is as good as
the regular expressions: a misspelling or a variant they do not cover is
returned unchanged, and an ambiguous name goes to the record that takes it
({it:Korea} gives {bf:KOR}, {it:Congo} gives {bf:COG}). There is no fuzzy
matching and no transliteration ({it:Chekhiya} is returned
unchanged).{p_end}
{phang}{c -} {bf:Current countries only.} The bundled classification is the
current ISO 3166-1 list. Names of former countries are returned unchanged
({it:Czechoslovakia}, {it:Yugoslavia}, {it:USSR}) or matched to a current
country where a pattern takes them ({it:East Germany} gives {bf:DEU}); check
historical data before converting them.{p_end}
{phang}{c -} {bf:Seven languages.} Names in languages other than the seven
(Example 2) are returned unchanged unless a pattern takes their spelling:
{it:Litauen} gives {bf:LTU}, {it:Deutschland} is returned unchanged.{p_end}
{phang}{c -} {bf:Normalization.} Only NFC and outer whitespace are
normalized; inner whitespace, punctuation, and compatibility forms (e.g.,
full-width letters) are left to the patterns.{p_end}
{phang}{c -} {bf:Regular-expression dialects.} The same pattern can behave
differently in Python's {bf:re}, PCRE2 (R, Julia), ICU ({helpb cconv}), and
MATLAB's {bf:regexp}, e.g., {bf:\b}, {bf:\u} escapes, word characters, or
special case folds; the portable subset of
{help pyconvertu##classification:Classification} avoids most of these
differences.{p_end}
{phang}{c -} {bf:Sorted output of __dump.} {cmd:__dump} sorts the records
by their text, i.e., in practice by the regular expression in the first
variable, and drops duplicate rows, so the order of the rows in memory is
not kept. Where it matters (overlapping patterns), make the patterns
mutually exclusive or write the file in another way, e.g., with
{cmd:json.dump()} in Python.{p_end}
{phang}{c -} {bf:No validation.} {cmd:pyconvertu} does not check the
structure of a classification file: a file without metadata or sources still
converts, and {cmd:__info} then prints what it finds; only {cmd:__dump}
refuses a key {bf:metadata} or {bf:sources} in a record.{p_end}

{marker whatsnew}{...}
{title:What's new in version 1.5.0}

{pstd}
The bundled classification is the updated ISO 3166-1 list with names in seven
languages: English, French, Spanish, Russian, Czech, Arabic, and Chinese.
Spanish ({bf:name_es}) and Arabic ({bf:name_ar}) are new fields, and the
regular expressions now recognize the names in all seven languages, not only
the English and French ones: {it:Alemania}, {it:Германия}, {it:Německo},
{it:ألمانيا}, and {it:德国} all give {bf:DEU}. The codes are the same, and every
English and French name of version 1.4.6 still gives its own record. Some
names follow the current sources (e.g., {it:Česko} is the Czech name of
Czechia), and the file lists four sources.

{pstd}
The patterns use one syntax for all versions: literal characters instead of
escapes, {bf:[0-9]}, a written-out class instead of {bf:\W}, and look-aheads
that keep names of rivers, gulfs, lakes, and cities from matching
({it:Niger River} and {it:Mexico City} are returned unchanged). They give the
same results in Python's {bf:re}, in PCRE2 (R, where {cmd:perl = TRUE} is
always on, and Julia), in MATLAB and GNU Octave, and in ICU ({helpb cconv}).
Five ancillary classifications in the same format are shipped with the
package: languages (ISO 639), currencies (ISO 4217), and the country groups of
the United Nations (M49), the International Monetary Fund, and the European
Union; read them with {opt from()}. The syntax and the options are unchanged.

{title:Changes in versions 1.4.6 and 1.4.4}

{pstd}
Version 1.4.6 gave six long country names used by the International Monetary
Fund their own codes (e.g., {it:Mauritania, Islamic Republic of} gives
{bf:MRT}), returned the regional aggregate
{it:Sub-Saharan Africa (excluding high income)} unchanged, and narrowed the
regular expressions of six countries. Version 1.4.4 added Example 8 (a
specific country rule that takes precedence, and dotted and dotless initials
in a custom file) and the installation from conda to the help.

{title:Changes in version 1.4.2}

{pstd}
Version 1.4.2 (previous release 1.3.2) brings {cmd:pyconvertu} in line with
{helpb cconv} 1.1.2 and with the Python, R, Julia, and MATLAB versions and
updates the bundled classification:

{p 8 10 2}
- every value is matched in NFC and without leading or trailing whitespace;
a value that matches nothing is returned unchanged;{p_end}
{p 8 10 2}
- the regular expressions are compiled with {cmd:re.I} only: the multiline
flag {cmd:re.M} was dropped, so {bf:^} and {bf:$} anchor the whole
value;{p_end}
{p 8 10 2}
- {cmd:__dump} builds the JSON objects in Python and saves them with
{cmd:json.dump()}: quotes and backslashes in the cells are escaped (a quote
broke the file, and {bf:\b}, {bf:\f}, {bf:\n}, {bf:\r}, {bf:\t}, and
{bf:\u} became JSON escapes), and the size of the file is no longer limited
by {cmd:c(macrolen)};{p_end}
{p 8 10 2}
- {cmd:__dump} writes the file in {opt to()}; {opt from()} is still accepted
in its place, as in earlier versions. Without either option, it stops with
r(198) (it overwrote the bundled {bf:pyconvertu_classification.json}), and
so it does with both; it refuses to write the bundled file, through any
path to it, with r(7102) and
{bf:Unable to write to ...: it is the bundled classification of}
{bf:pyconvertu} ({opt to()} or {opt from()} naming it replaced the
file); it does not need the bundled file on the {helpb adopath};{p_end}
{p 8 10 2}
- {cmd:__dump} writes the file whole or not at all, through a temporary file
in its folder renamed over it, so a failed write, e.g., on a full disk,
leaves an existing file unchanged (it could leave a partial file); a
symbolic link is written through, followed one link at a time as the
system reads it (up to 40 links), and stays a link; an existing file keeps
its permission bits, which the temporary file, readable only by its owner
until then, gets after the text is written; a read-only file is refused;
and a path in {bf:/dev} or {bf:/proc} (e.g., {bf:/dev/stdout}) and a named
pipe, which cannot be replaced, are written directly;{p_end}
{p 8 10 2}
- {cmd:__dump} stops with r(198) and
{bf:a record cannot have a `metadata` or `sources` key} when a key of the
{bf:Data} section is {bf:metadata} or {bf:sources} (such records were written,
and every version read them back as the metadata or the sources);{p_end}
{p 8 10 2}
- an empty string, the missing value of a string variable, is never matched
and stays empty (a pattern such as {bf:^$} filled it), and a file with
{bf:NaN}, {bf:Infinity}, or {bf:-Infinity}, which are not JSON, stops with
{bf:Invalid JSON in ...: NaN is not valid JSON} (it was
accepted);{p_end}
{p 8 10 2}
- {cmd:__classification} stops with r(7102) when the file cannot be read or
is not valid (it could print or store the values of an earlier call);{p_end}
{p 8 10 2}
- an unknown option is an error (r(198)), not ignored, and a numeric
variable stops a conversion with {bf:type mismatch} (r(109), was r(7102));
{opt generate()} must name exactly one new variable and is checked before
the data are changed (two names left the observations added by
{cmd:__classification} behind and stopped with r(103) only then), and
{cmd:__classification} drops the observations it added if a later step
fails; an abbreviated variable name is accepted (it stopped with
r(7102));{p_end}
{p 8 10 2}
- a value of the field {opt to()} that is not a string is stored as its
compact JSON text, as by {helpb cconv}: a number as written in the file,
{bf:true} or {bf:false}, and an object or an array without spaces (a number
or a Boolean stopped with a Python error, and an object with one key gave
its key); {cmd:__classification} returns such values in the same way, and
an escaped lone surrogate becomes U+FFFD (it stopped with a Python
error);{p_end}
{p 8 10 2}
- an escaped U+0000 ({bf:\u0000}) is dropped from a string value and a
pattern, as by {helpb cconv}, so {bf:"A\u0000B"} gives {bf:AB} with
{opt generate()}, {opt replace}, {opt print}, {cmd:__classification}, and
{cmd:__info} (only {bf:A} was stored, {opt print} stopped with a Python
error, and a pattern with it matched nothing);{p_end}
{p 8 10 2}
- {opt print} shows each value of a conversion as one compound-quoted item,
whatever it holds: a value with two adjacent double quotes, e.g., {bf:a""b}
or the array {bf:["\u0000",""]}, was split into two items;{p_end}
{p 8 10 2}
- the path in {opt from()} or {opt to()} and the field in {opt to()} reach
Python through {cmd:sfi.Macro}, not as Python code, so an apostrophe in
them works (it stopped with r(7102), a Python syntax error);{p_end}
{p 8 10 2}
- a file that cannot be used stops with a specific message,
{bf:Classification file not found: ...}, {bf:Unable to read ...: ...},
{bf:Invalid JSON in ...: ...} (also {bf:not valid UTF-8} for a file in
another encoding), {bf:Mapping JSON must be a list of objects}, or
{bf:Unable to write to ...: ...}, instead of
{bf:JSON file does not contain valid entry/dictionary} or a Python
traceback;{p_end}
{p 8 10 2}
- the bundled classification is the current ISO 3166-1 list with numeric
codes as three-digit text ({bf:004}, was {bf:4}), names in English, French,
Czech, Russian, and Chinese (was English and French), and seven sources (was
two); the regular expressions recognize the codes and the English and French
names;{p_end}
{p 8 10 2}
- the help file was rewritten (the installation, the classification format,
the currency and language classifications, the layout read by
{cmd:__dump}, the stored results, the error messages, the limitations, and
the license), and the certification file {bf:pyconvertu_certification.do}
was added.{p_end}

{title:Author}

{pstd}
{bf:Ilya Bolotov}
{break}Prague University of Economics and Business
{break}Prague, Czech Republic
{break}{browse "mailto:ilya.bolotov@vse.cz":ilya.bolotov@vse.cz}

{pstd}
    Thanks for citing this software and my works on the topic:

{p 8 8 2}
Bolotov, I. (2021). PYCONVERTU: Stata module to convert a string variable
    into a classification from the default or user-provided JSON file with
    the help of Python 3 (version 1.5.0). Available from
    {browse "https://ideas.repec.org/c/boc/bocode/s458892.html"}.

{title:License}

{pstd}
{cmd:pyconvertu} is free software under the GNU General Public License,
version 3; see the file {bf:LICENSE} at
{browse "https://github.com/econcz/stata-pyconvertu"}.{p_end}

