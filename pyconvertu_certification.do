*! version 1.5.0  29dec2026  I I Bolotov
* CERTIFICATION FILE for pyconvertu 1.5.0
* (reference values: the shared examples of the READMEs of pyconvertu 1.3.0     
* for Python, rconvertu 1.3.0, ConvertU.jl 1.1.0, and mconvertu 1.2.0)          
version 16.0
clear all
set more off

* _cert_check: convert text into each field and compare it with ref             
program define _cert_check
	args opt
	quietly levelsof field, local(fields)
	foreach s of local fields {
		preserve
		quietly keep if field == "`s'"
		quietly pyconvertu text, to(`s') generate(out) `opt'
		assert out == ref
		restore
	}
end

* _cert_error: run a command that must fail, compare its return code and the    
* last line it prints with rc and msg, and check that the data are unchanged    
program define _cert_error
	gettoken rc 0 : 0
	gettoken msg 0 : 0
	tempfile log
	quietly datasignature
	local sig `r(datasignature)' `=_N' `=c(k)'
	local ls = c(linesize)
	set linesize 255
	quietly log using `"`log'"', text replace name(_cert)
	capture noisily `0'
	local r = _rc
	quietly log close _cert
	set linesize `ls'
	assert `r' == `rc'
	mata: _L = cat(st_local("log"))
	mata: _L = select(_L, _L :!= "")
	mata: st_local("last", _L[rows(_L)])
	assert `"`macval(last)'"' == `"`macval(msg)'"'
	quietly datasignature
	assert "`r(datasignature)' `=_N' `=c(k)'" == "`sig'"
end

* _cert_print: run a command and write the lines it prints, empty ones left     
* out, to file                                                                  
program define _cert_print
	gettoken file 0 : 0
	tempfile log
	local ls = c(linesize)
	set linesize 255
	quietly log using `"`log'"', text replace name(_cert)
	noisily `0'
	quietly log close _cert
	set linesize `ls'
	mata: _L = cat(st_local("log"))
	mata: _L = select(_L, _L :!= "")
	mata: _fh = fopen(st_local("file"), "w")
	mata: for (_i = 1; _i <= rows(_L); _i++) fput(_fh, _L[_i])
	mata: fclose(_fh)
end

* example 1: names and codes to ISO 3166-1 codes (isoN as three-digit text,     
* empty for Kosovo; an unknown name is returned unchanged)                      
clear
input str8 field strL text strL ref
"iso3"    "Czechia"   "CZE"
"iso3"    "Slovaquie" "SVK"
"iso3"    "DE"        "DEU"
"iso3"    "004"       "AFG"
"iso3"    "Kosovo"    "XKX"
"iso3"    "Atlantis"  "Atlantis"
"isoN"    "Czechia"   "203"
"isoN"    "Slovaquie" "703"
"isoN"    "DE"        "276"
"isoN"    "004"       "004"
"isoN"    "Kosovo"    ""
"isoN"    "Atlantis"  "Atlantis"
"name_en" "Czechia"   "Czechia"
"name_en" "Slovaquie" "Slovakia"
"name_en" "DE"        "Germany"
"name_en" "004"       "Afghanistan"
"name_en" "Kosovo"    "Kosovo*"
"name_en" "Atlantis"  "Atlantis"
end
_cert_check

* if and in are not allowed (r(101)): a subset is converted by converting       
* all the values and replacing the subset only, as in the help file             
capture pyconvertu text in 1/2, to(iso3) generate(x)
assert _rc == 101
capture pyconvertu text if field == "iso3", to(iso3) generate(x)
assert _rc == 101
quietly pyconvertu text, to(iso3) generate(iso3)
generate strL subset = text
quietly replace subset = iso3 in 1/2
assert subset == cond(_n <= 2, ref, text)
drop iso3 subset

* example 2: names in seven languages as output and as input                    
clear
input str8 field strL text strL ref
"name_cs" "Germany"                  "Německo"
"name_cs" "Chine"                    "Čína"
"name_cs" "United States of America" "Spojené státy americké"
"name_ru" "Germany"                  "Германия"
"name_ru" "Chine"                    "Китай"
"name_ru" "United States of America" "Соединённые Штаты Америки"
"name_zh" "Germany"                  "德国"
"name_zh" "Chine"                    "中华人民共和国"
"name_zh" "United States of America" "美利坚合众国（美国）"
"iso3"    "Alemania"                 "DEU"
"iso3"    "Китай"                    "CHN"
"iso3"    "Japonsko"                 "JPN"
"iso3"    "法国"                     "FRA"
"iso3"    "مصر"                      "EGY"
"iso3"    "Deutschland"              "Deutschland"
end
_cert_check

* example 3: a decomposed accent with padding (e + U+0301, a tab), composed,    
* unaccented, and upper-case spellings, an unknown name, an empty string, and   
* a padded unknown name, which keeps its padding                                
clear
input str8 field strL text strL ref
"iso3" ""              "REU"
"iso3" "Côte d'Ivoire" "CIV"
"iso3" "Cote d'Ivoire" "CIV"
"iso3" "CÔTE D'IVOIRE" "CIV"
"iso3" "Atlantis"      "Atlantis"
"iso3" ""              ""
"iso3" " Atlantis "    " Atlantis "
end
quietly replace text = "  Re" + uchar(769) + "union" + char(9) in 1
assert ustrlen(text[1]) == 11 & text[1] != ustrnormalize(text[1], "nfc")
_cert_check

* example 4: metadata and records (250 records, sorted values, and one          
* empty isoN) and the complete record of Afghanistan                            
clear
quietly pyconvertu __info
quietly pyconvertu __classification, to(iso3) generate(iso3)
assert _N == 250
isid iso3
assert iso3[1] == "ABW" & iso3[250] == "ZWE"
local names name_en name_fr name_es name_ru name_cs name_ar name_zh
foreach s in iso2 isoN `names' {
	quietly pyconvertu iso3, to(`s') generate(`s')
}
quietly count if isoN == ""
assert r(N) == 1
assert isoN == "" if iso3 == "XKX"
preserve
quietly keep if iso3 == "AFG"
assert iso2 == "AF" & isoN == "004" & name_en == "Afghanistan"
assert name_fr == "Afghanistan (l')" & name_cs == "Afghánistán"
assert name_ru == "Афганистан" & name_zh == "阿富汗"
assert name_es == "Afganistán" & name_ar == "أفغانستان"
restore

* the bundled classification: every code and every name in the seven            
* languages (English, French, Spanish, Russian, Czech, Arabic, and Chinese)     
* gives its own record, also decomposed (NFD) and padded                        
foreach s in iso2 iso3 isoN `names' {
	quietly generate strL in_d = ustrnormalize(`s', "nfd")
	quietly generate strL in_p = uchar(160) + `s' + char(9)
	foreach f in `s' in_d in_p {
		quietly pyconvertu `f', to(iso3) generate(out)
		assert out == iso3 if `s' != ""
		drop out
	}
	drop in_d in_p
}
* the look-aheads of the patterns keep rivers, cities, lakes, and gulfs from    
* matching, and a name in another language is returned unchanged                
clear
input str8 field strL text strL ref
"iso3" "Niger River"    "Niger River"
"iso3" "Mexico City"    "Mexico City"
"iso3" "Lake Chad"      "Lake Chad"
"iso3" "Gulf of Mexico" "Gulf of Mexico"
"iso3" "Río Uruguay"    "Río Uruguay"
"iso3" "Niger"          "NER"
"iso3" "Mexico"         "MEX"
"iso3" "Deutschland"    "Deutschland"
end
_cert_check

* the five ancillary classifications beside the bundled one, read with          
* from(): the number of records, and every code and every name in the seven     
* languages gives its own record (the numeric code 532 of the withdrawn ANG     
* gives its successor, XCG)                                                     
foreach a in "iso0639-2_all 487 iso2" "iso4217-2026_all 182 isoN"           ///
	"isogroups-eu_ea 28 iso2 isoN" "isogroups-imf_weo 196 iso2 isoN"           ///
	"isogroups-un_m49 251 iso2 isoN" {
	gettoken file a : a
	gettoken n codes : a
	quietly findfile `file'.json
	local from `"`r(fn)'"'
	clear
	quietly pyconvertu __classification, to(iso3) from(`"`from'"')             ///
		generate(iso3)
	assert _N == `n'
	isid iso3
	foreach s in `codes' `names' {
		quietly pyconvertu iso3, to(`s') from(`"`from'"') generate(`s')
	}
	foreach s in iso3 `codes' `names' {
		quietly pyconvertu `s', to(iso3) from(`"`from'"') generate(out)
		assert out == iso3 if `s' != "" & !("`s'" == "isoN" & iso3 == "ANG")
		assert out == "XCG" if "`s'" == "isoN" & iso3 == "ANG"
		drop out
	}
}

* example 5: panel dimensions (ISO 3166-1 alpha-3 codes for 2000-2020)          
clear
quietly pyconvertu __classification, to(iso3) generate(iso3)
quietly expand `=(2020 - 2000) + 1'
by iso3, sort: generate year = 2000 + (_n - 1)
assert _N == 250 * 21
isid iso3 year

* example 6: a classification of your own, written with __dump, to() (records,  
* metadata, and sources sorted; the bytes of json.dump(..., indent=2)) and      
* read back with from(), also by cconv if it is installed                       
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
tempfile regions old
quietly pyconvertu __dump, to(`regions')
assert _N == 9 & v1[3] == "^(.*czech.*|\s*CZE?\s*)$"

* __dump writes to the file in to(), or in from() as in earlier versions;       
* without either, or with both, it is an error 198, and the bundled file is     
* never written                                                                 
quietly findfile pyconvertu_classification.json
local bundled `"`r(fn)'"'
scalar bundled = fileread(`"`bundled'"')
quietly pyconvertu __dump, from(`old')
assert fileread("`old'") == fileread("`regions'")
capture pyconvertu __dump
assert _rc == 198
capture pyconvertu __dump, to(`old') from(`regions')
assert _rc == 198
assert fileread(`"`bundled'"') == scalar(bundled)

* __dump does not need the bundled classification: with no file of the          
* package on the adopath (only BASE), to() or from() alone still writes the     
* file, and without them __dump stops with r(198), as does a name that is not   
* a variable or a keyword, while a conversion, __classification, and __info     
* without from() stop with r(601), as findfile does                             
local ado `"$S_ADO"'
global S_ADO "BASE"
capture findfile pyconvertu_classification.json
assert _rc == 601
tempfile nb1 nb2
quietly pyconvertu __dump, to(`nb1')
quietly pyconvertu __dump, from(`nb2')
assert fileread("`nb1'") == fileread("`regions'")
assert fileread("`nb2'") == fileread("`regions'")
capture pyconvertu __dump
assert _rc == 198
capture pyconvertu nonexistent, to(iso3) print
assert _rc == 198
local msg `"file "pyconvertu_classification.json" not found"'
_cert_error 601 `"`msg'"' pyconvertu v1, to(iso3) print
_cert_error 601 `"`msg'"' pyconvertu __classification, to(iso3) print
_cert_error 601 `"`msg'"' pyconvertu __info
quietly pyconvertu v1, to(region) print from(`regions')
global S_ADO `"`ado'"'
quietly findfile pyconvertu_classification.json
assert `"`r(fn)'"' == `"`bundled'"'
clear
input strL line
"["
"  {"
`"    "regex": "^(.*afgh.*|\\s*AFG?\\s*)$","'
`"    "iso3": "AFG","'
`"    "region": "Asia""'
"  },"
"  {"
`"    "regex": "^(.*czech.*|\\s*CZE?\\s*)$","'
`"    "iso3": "CZE","'
`"    "region": "Europe""'
"  },"
"  {"
`"    "metadata": {"'
`"      "iso3": "ISO 3166-1 alpha-3 code","'
`"      "region": "Continent""'
"    }"
"  },"
"  {"
`"    "sources": ["'
`"      "[https://unstats.un.org/unsd/methodology/m49/](UN M49)""'
"    ]"
"  }"
"]"
end
mata: st_strscalar("json", invtokens(st_sdata(., "line")', char(10)))
assert fileread("`regions'") == scalar(json)
clear
input str8 field strL text strL ref
"region" "Czechia"        "Europe"
"region" "AF"             "Asia"
"region" "Atlantis"       "Atlantis"
"iso3"   "Czech Republic" "CZE"
"iso3"   " cz "           "CZE"
end
_cert_check from(`regions')
clear
quietly pyconvertu __classification, to(regex) generate(regex) from(`regions')
assert regex[1] == "^(.*afgh.*|\s*AFG?\s*)$" & _N == 2
clear
input strL text
"Czechia"
"AF"
"Atlantis"
"Czech Republic"
" cz "
end
quietly pyconvertu text, to(region) generate(py) from(`regions')
capture which cconv
local rc = _rc
capture which libjson.mlib
if `rc' | _rc {
	di as txt "note: cconv or libjson not installed, cconv checks skipped"
}
else {
	quietly cconv text, to(region) generate(cc) from(`regions')
	assert py == cc
	clear
	quietly cconv __classification, to(iso3) generate(iso3) from(`regions')
	assert iso3[1] == "AFG" & iso3[2] == "CZE" & _N == 2
}

* values that are not strings: a number, true, false, an object, and an array   
* are stored as their compact JSON text, with the numbers as written in the     
* file, as cconv stores them (compared if it is installed), and null keeps      
* the value; of two equal keys, the last one counts                             
capture which cconv
local other = _rc == 0
capture which libjson.mlib
local other = `other' & _rc == 0
tempfile json7
file open fh using `"`json7'"', write text replace
file write fh `"[{"regex": "^a$", "out": 1}, {"regex": "^b$", "out": 1.5},"' _n
file write fh `"{"regex": "^c$", "out": 1e-09},"' _n
file write fh `"{"regex": "^d$", "out": true},"' _n
file write fh `"{"regex": "^e$", "out": {"x": 1, "y": [1, "a"]}},"' _n
file write fh `"{"regex": "^f$", "out": [1, 2]},"' _n
file write fh `"{"regex": "^g$", "out": null},"' _n
file write fh `"{"regex": "^h$", "out": {}}, {"regex": "^i$", "out": []},"' _n
file write fh `"{"regex": "^j$", "out": {"q": "a", "q": [1.50, -0, 1E-9]}},"' _n
file write fh `"{"regex": "^k$", "out": "first", "out": {"last": false}},"' _n
file write fh `"{"metadata": {"out": "x"}}, {"sources": ["[u](s)"]}]"' _n
file close fh
clear
input str8 field strL text strL ref
"out" "a" "1"
"out" "b" "1.5"
"out" "c" "1e-09"
"out" "d" "true"
"out" "e" `"{"x":1,"y":[1,"a"]}"'
"out" "f" "[1,2]"
"out" "g" "g"
"out" "h" "{}"
"out" "i" "[]"
"out" "j" `"{"q":[1.50,-0,1E-9]}"'
"out" "k" `"{"last":false}"'
"out" "z" "z"
end
_cert_check from(`json7')
if `other' {
	quietly pyconvertu text, to(out) generate(x1) from(`json7')
	quietly cconv text, to(out) generate(x2) from(`json7')
	assert x1 == x2
}
clear
quietly pyconvertu __classification, to(out) generate(out) from(`json7')
assert _N == 10 & out[1] == "1" & out[4] == "[1,2]" & out[6] == "true"
assert out[7] == `"{"last":false}"' & out[10] == "{}"

* a file that is not valid UTF-8 (the raw byte E9 in a value) stops with        
* r(7102) and the message below, and the data are left unchanged                
tempfile latin
mata: fh = fopen(st_local("latin"), "w")
mata: fwrite(fh, `"[{"regex": "^a$", "out": ""' + char(233) + `""}]"')
mata: fclose(fh)
clear
input strL text
"a"
end
local msg `"Invalid JSON in `latin': not valid UTF-8"'
_cert_error 7102 `"`msg'"' pyconvertu text, to(out) generate(x) from(`latin')
_cert_error 7102 `"`msg'"' pyconvertu text, to(out) replace from(`latin')
_cert_error 7102 `"`msg'"' pyconvertu text, to(out) print from(`latin')
_cert_error 7102 `"`msg'"' pyconvertu __classification, to(out)      ///
	generate(x) from(`latin')
_cert_error 7102 `"`msg'"' pyconvertu __info, from(`latin')

* NaN, Infinity, and -Infinity are not JSON: a file with one of them stops      
* with r(7102) and the message below (cconv: invalid value and its place),      
* and the data are left unchanged                                               
clear
set obs 1
generate strL text = "a"
foreach t in NaN Infinity -Infinity {
	tempfile nan
	file open fh using `"`nan'"', write text replace
	file write fh `"[{"regex": "^a$", "v": `t', "x": "A"},"' _n
	file write fh `"{"metadata": {"x": "x"}}, {"sources": ["s"]}]"' _n
	file close fh
	local msg `"Invalid JSON in `nan': `t' is not valid JSON"'
	_cert_error 7102 `"`msg'"' pyconvertu text, to(x) generate(y) from(`nan')
	_cert_error 7102 `"`msg'"' pyconvertu text, to(x) replace from(`nan')
	_cert_error 7102 `"`msg'"' pyconvertu text, to(x) print from(`nan')
	_cert_error 7102 `"`msg'"' pyconvertu __classification, to(x)            ///
		generate(y) from(`nan')
	_cert_error 7102 `"`msg'"' pyconvertu __info, from(`nan')
	if `other' {
		local msg `"Invalid JSON in `nan': invalid value: line 1 column 24"'
		_cert_error 7102 `"`msg'"' cconv text, to(x) generate(y) from(`nan')
	}
}

* an empty string, the missing value of a string variable, is never matched     
* and stays empty, also where a pattern matches an empty string, while a        
* string of spaces is cleaned and matched: with generate(), print, and          
* replace, as by cconv (compared if it is installed)                            
tempfile empty printed
file open fh using `"`empty'"', write text replace
file write fh `"[{"regex": "^$", "x": "FILLED"},"' _n
file write fh `"{"metadata": {"x": "x"}}, {"sources": ["s"]}]"' _n
file close fh
clear
input str8 field strL text strL ref
"x" ""   ""
"x" "  " "FILLED"
"x" "a"  "a"
end
assert missing(text) in 1
_cert_check from(`empty')
_cert_print `printed' pyconvertu text, to(x) print from(`empty')
mata: _L = cat(st_local("printed"))
mata: _q = (char(96) + char(34), char(34) + char(39))
mata: _s = _q[1] + _q[2] + ", " + _q[1] + "FILLED" + _q[2] + ", "
mata: assert(rows(_L) == 1 & _L[1] == _s + _q[1] + "a" + _q[2])
if `other' {
	quietly cconv text, to(x) generate(cc) from(`empty')
	assert cc == ref
}
quietly pyconvertu text, to(x) replace from(`empty')
assert text == ref

* the JSON escapes of keys are decoded: a key regex or x spelled with           
* escapes is found, as by cconv (compared if it is installed)                   
local b = char(92)
tempfile esck
file open fh using `"`esck'"', write text replace
file write fh `"[{"`b'u0072egex": "^a$", "x": "A"},"' _n
file write fh `"{"regex": "^b$", "`b'u0078": "B"},"' _n
file write fh `"{"regex": "^c$", "x": "first", "`b'u0078": "last"},"' _n
file write fh `"{"`b'u006detadata": {"x": "x"}}, {"source`b'u0073": ["s"]}]"' _n
file close fh
clear
input str8 field strL text strL ref
"x" "a" "A"
"x" "b" "B"
"x" "c" "last"
"x" "z" "z"
end
_cert_check from(`esck')
if `other' {
	quietly pyconvertu text, to(x) generate(x1) from(`esck')
	quietly cconv text, to(x) generate(x2) from(`esck')
	assert x1 == x2
}

* an escaped U+0000 keeps a key apart from every other key, as in cconv         
* (compared if it is installed): x\u0000 is not x (RIGHT), re\u0000gex is not   
* regex (a is unchanged), and meta\u0000data does not make a record the         
* metadata (RIGHT). In a value or a pattern, the escape is dropped, as by       
* cconv: A\u0000B gives AB with generate(), print, replace, and                 
* __classification, ^q\u0000$ matches q, and __info shows l\u0000x as lx        
tempfile nul1 nul2 nul3 nul4 p11 p12
file open fh using `"`nul1'"', write text replace
file write fh `"[{"regex":"a","x":"RIGHT","x`b'u0000":"WRONG"},"' _n
file write fh `"{"metadata":{"x":"x"}},{"sources":["s"]}]"' _n
file close fh
file open fh using `"`nul2'"', write text replace
file write fh `"[{"regex":"^z$","re`b'u0000gex":"a","x":"WRONG"},"' _n
file write fh `"{"metadata":{"x":"x"}},{"sources":["s"]}]"' _n
file close fh
file open fh using `"`nul3'"', write text replace
file write fh `"[{"regex":"a","x":"RIGHT","meta`b'u0000data":"m"},"' _n
file write fh `"{"metadata":{"x":"x"}},{"sources":["s"]}]"' _n
file close fh
file open fh using `"`nul4'"', write text replace
file write fh `"[{"regex":"a","x":"A`b'u0000B"},"' _n
file write fh `"{"regex":"^q`b'u0000$","x":"Q"},"' _n
file write fh `"{"metadata":{"x":"l`b'u0000x"}},{"sources":["s"]}]"' _n
file close fh
clear
set obs 1
generate strL text = "a"
local i 0
foreach f in `nul1' `nul2' `nul3' {
	local ++i
	quietly pyconvertu text, to(x) generate(p`i') from(`f')
	if `other' quietly cconv text, to(x) generate(c`i') from(`f')
}
assert p1 == "RIGHT" & p2 == "a" & p3 == "RIGHT"
if `other' assert c1 == p1 & c2 == p2 & c3 == p3
clear
input strL text
"a"
"q"
end
quietly pyconvertu text, to(x) generate(v) from(`nul4')
assert v == cond(text == "a", "AB", "Q")
_cert_print `p11' pyconvertu text, to(x) print from(`nul4')
mata: _q = (char(96) + char(34), char(34) + char(39))
mata: _s = _q[1] + "AB" + _q[2] + ", " + _q[1] + "Q" + _q[2]
mata: assert(cat(st_local("p11")) == _s)
generate strL r = text
quietly pyconvertu r, to(x) replace from(`nul4')
assert r == v
_cert_print `p12' pyconvertu __info, from(`nul4')
mata: _L = cat(st_local("p12"))
mata: assert(_L[1] == "{'metadata': {'x': 'lx'}}")
if `other' {
	quietly cconv text, to(x) generate(cv) from(`nul4')
	assert cv == v
}
clear
quietly pyconvertu __classification, to(x) generate(x) from(`nul4')
assert _N == 2 & x[1] == "AB" & x[2] == "Q"
if `other' {
	quietly cconv __classification, to(x) generate(cx) from(`nul4')
	assert cx == x
}

* a value that is an object or an array is its compact JSON text, in which      
* U+0000 stays \u0000 and a key keeps its escape, as in cconv (compared if it   
* is installed): generate(), print, and __classification (sorted, which is      
* also the order of the file here)                                              
tempfile nul5 p13 p14
file open fh using `"`nul5'"', write text replace
file write fh `"[{"regex":"a","x":{"k":"A`b'u0000B","l":["A`b'u0000B"]}},"' _n
file write fh `"{"regex":"b","x":{"k`b'u0000":"v","e":"A`b'`b'u0000B"}},"' _n
file write fh `"{"metadata":{"x":"x"}},{"sources":["s"]}]"' _n
file close fh
mata: _b = char(92)
mata: _j = `"{"k":"A"' + _b + `"u0000B","l":["A"' + _b + `"u0000B"]}"'
mata: _j = _j \ `"{"k"' + _b + `"u0000":"v","e":"A"' + _b + _b + `"u0000B"}"'
clear
input strL text
"a"
"b"
end
quietly pyconvertu text, to(x) generate(v) from(`nul5')
mata: assert(st_sdata(., "v") == _j)
_cert_print `p13' pyconvertu text, to(x) print from(`nul5')
mata: _s = _q[1] + _j[1] + _q[2] + ", " + _q[1] + _j[2] + _q[2]
mata: assert(cat(st_local("p13")) == _s)
if `other' {
	quietly cconv text, to(x) generate(cv) from(`nul5')
	assert cv == v
}
clear
quietly pyconvertu __classification, to(x) generate(x) from(`nul5')
mata: assert(st_sdata(., "x") == _j)
_cert_print `p14' pyconvertu __classification, to(x) print from(`nul5')
mata: _s = _q[1] + _j[1] + _q[2] + " " + _q[1] + _j[2] + _q[2]
mata: assert(cat(st_local("p14")) == _s)
if `other' {
	quietly cconv __classification, to(x) generate(cx) from(`nul5')
	assert cx == x
}

* print shows each value as one compound-quoted item, whatever it holds: an     
* array with "" and a""b (each was split in two), "' and '", an empty value,    
* and a missing one, as does __classification (cconv compared if installed)     
tempfile prf p15 p16
mata: _b = char(92); _d = char(34); _a = char(39)
mata: _v = `"[""' + _b + `"u0000",""]"' \ "a" + _d + _d + "b"
mata: _v = _v \ "p" + _d + _a + "q" + _a + _d + "r" \ ""
mata: _x = _v[1] \ _d :+ subinstr(_v[|2 \ 4|], _d, _b + _d) :+ _d
mata: _r = `"{"regex":"^"' :+ ("a" \ "b" \ "c" \ "d") :+ `"$","x":"' :+ _x
mata: _fh = fopen(st_local("prf"), "w"); fput(_fh, "[")
mata: for (_i = 1; _i <= 4; _i++) fput(_fh, _r[_i] + "},")
mata: fput(_fh, `"{"metadata":{"x":"x"}},{"sources":["s"]}]"'); fclose(_fh)
clear
input strL text
"a"
"b"
"c"
"d"
""
end
quietly pyconvertu text, to(x) generate(v) from(`prf')
mata: assert(st_sdata(., "v") == (_v \ ""))
_cert_print `p15' pyconvertu text, to(x) print from(`prf')
mata: _s = invtokens((_q[1] :+ (_v \ "") :+ _q[2])', ", ")
mata: assert(cat(st_local("p15")) == _s)
if `other' {
	quietly cconv text, to(x) generate(cv) from(`prf')
	assert cv == v
}
clear
quietly pyconvertu __classification, to(x) generate(x) from(`prf')
mata: assert(st_sdata(., "x") == sort(_v, 1))
_cert_print `p16' pyconvertu __classification, to(x) print from(`prf')
mata: _s = invtokens((_q[1] :+ sort(_v, 1) :+ _q[2])', " ")
mata: assert(cat(st_local("p16")) == _s)
if `other' {
	quietly cconv __classification, to(x) generate(cx) from(`prf')
	mata: assert(sort(st_sdata(., "cx"), 1) == st_sdata(., "x"))
}

* __dump refuses a key metadata or sources in the Data section with r(198)      
* before the file is opened (an existing file keeps its bytes); the same        
* names are allowed as fields of the metadata                                   
clear
input strL(v1 v2 v3)
"Data"     ""      ""
"regex"    "x"     "sources"
"^a$"      "A"     "S1"
"Metadata" ""      ""
"x"        "label" ""
"sources"  "where" ""
"Sources"  ""      ""
"s"        ""      ""
end
tempfile r1 r2
local msg = "a record cannot have a " + char(96) + "metadata" + char(96) +   ///
	" or " + char(96) + "sources" + char(96) + " key"
_cert_error 198 `"`macval(msg)'"' pyconvertu __dump, to(`r1')
capture confirm file `"`r1'"'
assert _rc == 601
file open fh using `"`r2'"', write text replace
file write fh "[]"
file close fh
quietly replace v3 = "metadata" in 2
_cert_error 198 `"`macval(msg)'"' pyconvertu __dump, to(`r2')
_cert_error 198 `"`macval(msg)'"' pyconvertu __dump, from(`r2')
assert fileread(`"`r2'"') == "[]"
drop v3
quietly pyconvertu __dump, to(`r2')
assert strpos(fileread(`"`r2'"'), `""sources": "where""') > 0

* __dump never writes the bundled classification, the file read without         
* from(): with a disposable copy of it first on the adopath, naming it in       
* to() or from(), also through a relative path, a symbolic link, a chain of     
* 36 links (more than macOS follows itself), the home folder (~), or other      
* letter case on a case-insensitive file system, stops with r(7102) before      
* anything is written; a copy of it under another name, e.g.,                   
* iso4217-2026_all.json, is not protected                                       
clear
input strL(v1 v2)
"Data"     ""
"regex"    "x"
"^a$"      "A"
"Metadata" ""
"x"        "label"
"Sources"  ""
"s"        ""
end
local pwd `"`c(pwd)'"'
tempfile g
mkdir `"`g'"'
copy `"`bundled'"' `"`g'/pyconvertu_classification.json"'
quietly adopath ++ `"`g'"'
quietly findfile pyconvertu_classification.json
local guard `"`r(fn)'"'
assert `"`guard'"' == `"`g'/pyconvertu_classification.json"'
local msg "it is the bundled classification of pyconvertu"
_cert_error 7102 `"Unable to write to `guard': `msg'"'                       ///
	pyconvertu __dump, to(`"`guard'"')
_cert_error 7102 `"Unable to write to `guard': `msg'"'                       ///
	pyconvertu __dump, from(`"`guard'"')
local f "pyconvertu_classification.json"
quietly cd `"`g'"'
_cert_error 7102 `"Unable to write to `f': `msg'"' pyconvertu __dump, to(`f')
quietly cd `"`pwd'"'
python: import os
python: from sfi import Macro
python:
def _cert_chain(d, p, n, t):
    for i in range(1, n + 1):                  # p1 -> p2 -> ... -> pn -> t
        os.symlink(p + str(i + 1) if i < n else t, os.path.join(d, p + str(i)))
def _cert_unchain(d, p, n):
    for i in range(1, n + 1):
        os.remove(os.path.join(d, p + str(i)))
end
local link `"`g'/link.json"'
capture python: os.symlink(Macro.getLocal("guard"), Macro.getLocal("link"))
if ! _rc {
	_cert_error 7102 `"Unable to write to `link': `msg'"'                    ///
		pyconvertu __dump, to(`"`link'"')
	python: _cert_chain(Macro.getLocal("g"), "b", 36, Macro.getLocal("f"))
	_cert_error 7102 `"Unable to write to `g'/b1: `msg'"'                    ///
		pyconvertu __dump, to(`"`g'/b1"')
	python: _cert_unchain(Macro.getLocal("g"), "b", 36)
}
capture python: Macro.setLocal("home", "~/" + os.path.relpath(               ///
	Macro.getLocal("g"), os.path.expanduser("~")))
if ! _rc {
	python: Macro.setLocal("homex", os.path.expanduser(Macro.getLocal("home")))
	_cert_error 7102 `"Unable to write to `homex'/`f': `msg'"'               ///
		pyconvertu __dump, to(`"`home'/`f'"')
}
local upper `"`g'/PYCONVERTU_CLASSIFICATION.JSON"'
capture confirm file `"`upper'"'
if ! _rc {
	_cert_error 7102 `"Unable to write to `upper': `msg'"'                   ///
		pyconvertu __dump, to(`"`upper'"')
}
assert fileread(`"`guard'"') == scalar(bundled)
copy `"`guard'"' `"`g'/iso4217-2026_all.json"'
quietly pyconvertu __dump, to(`"`g'/iso4217-2026_all.json"')
assert strpos(fileread(`"`g'/iso4217-2026_all.json"'), `""x": "A""') > 0
quietly adopath - `"`g'"'
quietly findfile pyconvertu_classification.json
assert `"`r(fn)'"' == `"`bundled'"'
assert fileread(`"`bundled'"') == scalar(bundled)
capture erase `"`link'"'
erase `"`g'/iso4217-2026_all.json"'
erase `"`guard'"'
rmdir `"`g'"'

* __dump writes the file whole or not at all, through a temporary file in its   
* folder renamed over it (os.replace()): (a) a failure after the temporary file 
* was written (here, os.replace() is replaced for the test by _cert_full(),     
* which raises the error of a full disk) leaves an existing file unchanged,     
* creates no new file, and leaves no temporary file, and so does a folder in    
* which the temporary file cannot be made while the file itself is writable     
* (the message then names the folder); (b) a symbolic link is written through   
* and stays a link, also in a read-only folder; (c) a read-only file is refused 
* and unchanged; (d) an existing file keeps its permission bits, and a new one  
* gets those of open(); (e) a device, /dev/null, which cannot be replaced, is   
* written directly, also through a link, which stays a link; (f) with the       
* umask 022, the temporary file that replaces a file of mode 0600 has mode      
* 0600 while it holds the text (os.chmod() is replaced by _cert_probe(), which  
* records the mode without changing it, and os.replace() by _cert_hold(),       
* which records it and fails as _cert_full()), and that of a new file 0644      
* (0666 less the umask); (g) a path that only passes through /dev,              
* /dev/../<folder>/old.json, goes through the temporary file (os.replace() is   
* reached); (h) /dev/stdout, while the standard output of Stata is redirected   
* to a regular file or to a pipe (_cert_stdout), and a link to it are written   
* directly, as /dev is a device folder; (i) a link in a device folder is not    
* followed: with os.path.realpath() replaced by _cert_proc(), which gives       
* /proc/self/fd as the real path of the folder fd, fd/1, a link to old.json,    
* is written directly (os.replace() is not reached), and without it, the link   
* is followed (os.replace() is reached). The files are named relative to their  
* folder, which keeps the messages short. Skipped: (b) and the links of (e),    
* (h), and (i) where no link can be made, (c) to (i) and the folder of (a) on   
* Windows, and the folder of (a) and (c) where chmod does not take the access   
* away, e.g., for root                                                          
python:
def _cert_full(*args, **kwargs):
    raise OSError(28, os.strerror(28))
def _cert_msg(f, e, p):
    Macro.setLocal("msg", "Unable to write to {0}: {1}".format(
                   Macro.getLocal(f), OSError(e, os.strerror(e), p)))
def _cert_dir(d):
    Macro.setLocal("left", " ".join(sorted(os.listdir(Macro.getLocal(d)))))
def _cert_mode(f):
    Macro.setLocal("mode", oct(os.stat(Macro.getLocal(f)).st_mode & 0o777))
_cert_seen = []
def _cert_probe(f, *args, **kwargs):
    st = os.stat(f)
    _cert_seen.append(oct(st.st_mode & 0o777) + ":" + str(st.st_size > 0))
def _cert_hold(f, *args, **kwargs):
    _cert_probe(f)
    _cert_full()
def _cert_got():
    Macro.setLocal("seen", " ".join(_cert_seen))
    del _cert_seen[:]
def _cert_redirect():                          # file and kind: locals
    global _cert_fd
    f = Macro.getLocal("file")
    fd = os.open(f, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o644)
    r = -1
    if  Macro.getLocal("kind") == "pipe":      # the pipe is read into f
        os.close(fd)
        r, fd = os.pipe()
    try:
        save = os.dup(1)
    except OSError:                            # no standard output
        save = -1
    os.dup2(fd, 1)
    os.close(fd)
    _cert_fd = (save, r)
def _cert_restore():
    save, r = _cert_fd
    f = Macro.getLocal("file")
    if  save < 0:
        os.close(1)
    else:
        os.dup2(save, 1)
        os.close(save)
    if  r >= 0:                                # no writer left: all is read
        with open(f, "wb") as g:
            g.write(os.read(r, 65536))
        os.close(r)
_cert_realpath = os.path.realpath
def _cert_proc(p, *args, **kwargs):
    q = _cert_realpath(p, *args, **kwargs)
    return "/proc/self/fd" if q == _cert_realpath("fd") else q
end
* _cert_stdout: run __dump with to(dest) while the standard output of Stata is  
* redirected to file (kind file) or to a pipe read into file (kind pipe); the   
* Python code of a program has its own namespace, so the functions are called   
* in __main__                                                                   
program define _cert_stdout
	args file kind dest
	python: __import__("__main__")._cert_redirect()
	capture pyconvertu __dump, to(`"`dest'"')
	local rc = _rc
	python: __import__("__main__")._cert_restore()
	exit `rc'
end
clear
input strL(v1 v2)
"Data"     ""
"regex"    "x"
"^a$"      "A"
"Metadata" ""
"x"        "label"
"Sources"  ""
"s"        ""
end
tempfile w ref
quietly pyconvertu __dump, to(`ref')
mkdir `"`w'"'
local pwd `"`c(pwd)'"'
quietly cd `"`w'"'
local f "old.json"
local n "new.json"
file open fh using `"`f'"', write text replace
file write fh "ORIGINAL"
file close fh
python: _cert_replace = os.replace
python: os.replace = _cert_full
python: _cert_msg("f", 28, Macro.getLocal("f"))
_cert_error 7102 `"`macval(msg)'"' pyconvertu __dump, to(`"`f'"')
python: _cert_msg("n", 28, Macro.getLocal("n"))
_cert_error 7102 `"`macval(msg)'"' pyconvertu __dump, to(`"`n'"')
python: os.replace = _cert_replace
assert fileread(`"`f'"') == "ORIGINAL"
capture confirm file `"`n'"'
assert _rc == 601
python: _cert_dir("w")
assert `"`left'"' == "old.json"
local t "target.json"
local l "ro/link.json"
mkdir ro
copy `"`f'"' `"`t'"'
capture python: os.symlink(os.path.abspath(Macro.getLocal("t")),            ///
	Macro.getLocal("l"))
if ! _rc {
	if c(os) != "Windows" python: os.chmod("ro", 0o555)
	quietly pyconvertu __dump, to(`"`l'"')
	python: Macro.setLocal("link", str(int(os.path.islink(                  ///
		Macro.getLocal("l")))))
	assert `link' == 1 & fileread(`"`t'"') == fileread(`"`ref'"')
	python: os.chmod("ro", 0o755)
	python: os.remove(Macro.getLocal("l"))
}
rmdir ro
if c(os) != "Windows" {
	local d "nw"
	local f2 "nw/old.json"
	mkdir `"`d'"'
	copy `"`f'"' `"`f2'"'
	python: os.chmod(Macro.getLocal("d"), 0o555)
	capture mata: fclose(fopen(st_local("d") + "/probe.json", "w"))
	if _rc {
		python: _cert_msg("f2", 13, os.path.dirname(os.path.realpath(        ///
			Macro.getLocal("f2"))))
		_cert_error 7102 `"`macval(msg)'"' pyconvertu __dump, to(`"`f2'"')
		assert fileread(`"`f2'"') == "ORIGINAL"
		python: _cert_dir("d")
		assert `"`left'"' == "old.json"
	}
	else erase `"`d'/probe.json"'
	python: os.chmod(Macro.getLocal("d"), 0o755)
	erase `"`f2'"'
	rmdir `"`d'"'
	local r "readonly.json"
	copy `"`f'"' `"`r'"'
	python: os.chmod(Macro.getLocal("r"), 0o444)
	capture mata: fclose(fopen(st_local("r"), "a"))
	if _rc {
		python: _cert_msg("r", 13, Macro.getLocal("r"))
		_cert_error 7102 `"`macval(msg)'"' pyconvertu __dump, to(`"`r'"')
		python: _cert_mode("r")
		assert fileread(`"`r'"') == "ORIGINAL" & "`mode'" == "0o444"
	}
	python: os.chmod(Macro.getLocal("r"), 0o644)
	erase `"`r'"'
	python: os.chmod(Macro.getLocal("f"), 0o604)
	quietly pyconvertu __dump, to(`"`f'"')
	python: _cert_mode("f")
	assert fileread(`"`f'"') == fileread(`"`ref'"') & "`mode'" == "0o604"
	quietly pyconvertu __dump, to(`"`n'"')
	python: _cert_mode("n")
	python: _u = os.umask(0); _ = os.umask(_u)
	python: Macro.setLocal("umode", oct(0o666 - (0o666 & _u)))
	assert fileread(`"`n'"') == fileread(`"`ref'"') & "`mode'" == "`umode'"
	erase `"`n'"'
	quietly pyconvertu __dump, to("/dev/null")
	capture python: os.symlink("/dev/null", "null.json")
	if ! _rc {
		quietly pyconvertu __dump, to("null.json")
		python: Macro.setLocal("link", str(int(os.path.islink("null.json"))))
		assert `link' == 1
		python: os.remove("null.json")
	}
	file open fh using `"`f'"', write text replace
	file write fh "ORIGINAL"
	file close fh
	python: os.chmod(Macro.getLocal("f"), 0o600)
	python: _cert_umask = os.umask(0o022)
	python: _cert_chmod = os.chmod
	python: os.chmod = _cert_probe
	python: os.replace = _cert_hold
	python: _cert_msg("f", 28, Macro.getLocal("f"))
	_cert_error 7102 `"`macval(msg)'"' pyconvertu __dump, to(`"`f'"')
	python: _cert_got()
	local seen1 "`seen'"
	python: _cert_msg("n", 28, Macro.getLocal("n"))
	_cert_error 7102 `"`macval(msg)'"' pyconvertu __dump, to(`"`n'"')
	python: _cert_got()
	python: os.chmod = _cert_chmod
	python: os.replace = _cert_replace
	python: _ = os.umask(_cert_umask)
	assert "`seen1'" == "0o600:True 0o600:True" & "`seen'" == "0o644:True"
	python: _cert_mode("f")
	assert fileread(`"`f'"') == "ORIGINAL" & "`mode'" == "0o600"
	capture confirm file `"`n'"'
	assert _rc == 601
	python: Macro.setLocal("dd", "/dev/.." + os.path.join(os.getcwd(),       ///
		Macro.getLocal("f")))
	python: os.replace = _cert_hold
	capture pyconvertu __dump, to(`"`dd'"')
	local rc = _rc
	python: os.replace = _cert_replace
	python: _cert_got()
	assert `rc' == 7102 & "`seen'" == "0o600:True"
	assert fileread(`"`f'"') == "ORIGINAL"
	quietly pyconvertu __dump, to(`"`dd'"')
	python: _cert_mode("f")
	assert fileread(`"`f'"') == fileread(`"`ref'"') & "`mode'" == "0o600"
	tempfile so
	foreach k in file pipe {
		_cert_stdout `"`so'"' `k' "/dev/stdout"
		assert fileread(`"`so'"') == fileread(`"`ref'"')
	}
	capture python: os.symlink("/dev/stdout", "out.json")
	if ! _rc {
		_cert_stdout `"`so'"' file "out.json"
		python: Macro.setLocal("link", str(int(os.path.islink("out.json"))))
		assert `link' == 1 & fileread(`"`so'"') == fileread(`"`ref'"')
		python: os.remove("out.json")
	}
	mkdir fd
	capture python: os.symlink("../" + Macro.getLocal("f"), "fd/1")
	if ! _rc {
		file open fh using `"`f'"', write text replace
		file write fh "ORIGINAL"
		file close fh
		python: os.replace = _cert_hold
		capture pyconvertu __dump, to("fd/1")
		local rc = _rc
		python: os.path.realpath = _cert_proc
		capture pyconvertu __dump, to("fd/1")
		local rc2 = _rc
		python: os.path.realpath = _cert_realpath; os.replace = _cert_replace
		python: _cert_got()
		assert `rc' == 7102 & `rc2' == 0 & wordcount("`seen'") == 1
		python: Macro.setLocal("link", str(int(os.path.islink("fd/1"))))
		assert `link' == 1 & fileread(`"`f'"') == fileread(`"`ref'"')
		python: os.remove("fd/1")
	}
	rmdir fd
}
python: _cert_dir("w")
assert `"`left'"' == "old.json target.json"
erase `"`f'"'
erase `"`t'"'
quietly cd `"`pwd'"'
rmdir `"`w'"'

* __dump uses the path as the system reads it: a symbolic link is followed      
* one link at a time by its text (a relative text from the folder of the        
* link), without normalization, up to 40 links. So a link to absent/../victim,  
* where absent does not exist, stops with r(7102) (no temporary file can be     
* made in absent/..), and so do victim/ and a link to victim/ (Not a            
* directory); victim is left unchanged, and no temporary file is left. A        
* chain of 32 or 40 links is written through and stays a link; 41 links stop    
* with r(7102) (Too many levels of symbolic links). The temporary file is       
* named after the first 50 characters of the name, so a name of 248 letters,    
* or of 82 Chinese characters (246 bytes), is written. Skipped on Windows       
python:
import errno
def _cert_links():
    os.symlink("absent/../victim", "link")
    os.symlink("victim/", "slash")
    _cert_chain(".", "c", 41, "target")
def _cert_islink(f):
    Macro.setLocal("link", str(int(os.path.islink(Macro.getLocal(f)))))
end
if c(os) != "Windows" {
	tempfile p
	mkdir `"`p'"'
	local pwd `"`c(pwd)'"'
	quietly cd `"`p'"'
	file open fh using victim, write text replace
	file write fh "ORIGINAL"
	file close fh
	python: _cert_links()
	local l "link"
	python: _cert_msg("l", errno.ENOENT,                                     ///
		os.path.join(os.getcwd(), "absent", ".."))
	_cert_error 7102 `"`macval(msg)'"' pyconvertu __dump, to(`l')
	local v "victim/"
	python: _cert_msg("v", errno.ENOTDIR, Macro.getLocal("v"))
	_cert_error 7102 `"`macval(msg)'"' pyconvertu __dump, to(`v')
	local s "slash"
	python: _cert_msg("s", errno.ENOTDIR, Macro.getLocal("s"))
	_cert_error 7102 `"`macval(msg)'"' pyconvertu __dump, to(`s')
	python: _cert_islink("l")
	assert `link' == 1 & fileread("victim") == "ORIGINAL"
	foreach c in c10 c2 c1 {
		file open fh using target, write text replace
		file write fh "ORIGINAL"
		file close fh
		if "`c'" == "c1" {
			python: _cert_msg("c", errno.ELOOP, Macro.getLocal("c"))
			_cert_error 7102 `"`macval(msg)'"' pyconvertu __dump, to(`c')
			assert fileread("target") == "ORIGINAL"
		}
		else {
			quietly pyconvertu __dump, to(`c')
			assert fileread("target") == fileread(`"`ref'"')
		}
		python: _cert_islink("c")
		assert `link' == 1
	}
	local a = "a" * 248
	local u = ustrunescape("\u6f22") * 82
	foreach n in a u {
		quietly pyconvertu __dump, to(`"``n''"')
		assert fileread(`"``n''"') == fileread(`"`ref'"')
		erase `"``n''"'
	}
	python: os.remove("link"); os.remove("slash"); _cert_unchain(".", "c", 41)
	python: _cert_dir("p")
	assert `"`left'"' == "target victim"
	erase victim
	erase target
	quietly cd `"`pwd'"'
	rmdir `"`p'"'
}

* a path with an apostrophe, a space, and a non-ASCII letter (O'Brien ž.json)   
* and a field with an apostrophe are read as they are; an integer beyond 2^53   
* and the other numbers are stored as written                                   
local dir = c(tmpdir)
local f `"`dir'/O'Brien ž.json"'
file open fh using `"`f'"', write text replace
file write fh `"[{"regex": "^a$", "out": "A", "bin": 9007199254740993,"' _n
file write fh `" "frac": 1.2345678901234567, "tiny": 1e-09,"' _n
file write fh `" "slash": "</script>", "dash-key": "1", "dashKey": "2"},"' _n
file write fh `" {"regex": "^b$", "out": "B", "extra": "kept"},"' _n
file write fh `" {"metadata": {"out": "classification"}},"' _n
file write fh `" {"sources": ["internal"]}]"' _n
file close fh
clear
input strL text
"a"
"b"
"z"
end
local i 0
foreach s in out bin frac tiny slash dash-key it's {
	local ++i
	quietly pyconvertu text, to(`s') generate(v`i') from("`f'")
}
assert v1 == cond(text == "z", "z", upper(text)) & v7 == text
assert v2 == cond(text == "a", "9007199254740993", text)
assert v3 == cond(text == "a", "1.2345678901234567", text)
assert v4 == cond(text == "a", "1e-09", text)
assert v5 == cond(text == "a", "</script>", text)
assert v6 == cond(text == "a", "1", text)
quietly pyconvertu __info, from("`f'")
quietly pyconvertu __classification, to(extra) print from("`f'")
local g `"`dir'/O'Brien ž dump.json"'
quietly pyconvertu __dump, to("`g'")
assert fileread("`g'") == "[]"
erase "`g'"
erase "`f'"

* generate() takes one new variable: two names stop a conversion and            
* __classification with r(103) before the data are changed, and an error after  
* __classification added observations (here, no room for the new variable)      
* drops them                                                                    
clear
input str2 text
"AF"
end
local msg "too many variables specified"
_cert_error 103 "`msg'" pyconvertu text, to(iso3) generate(z1 z2)
_cert_error 103 "`msg'" pyconvertu text, to(iso3) generate(z1 z2) replace
_cert_error 103 "`msg'" pyconvertu __classification, to(iso3) generate(z1 z2)
local k = c(maxvar) - c(k) - 1
mata: (void) st_addvar("byte", "v" :+ strofreal(1..`k'))
capture pyconvertu __classification, to(iso3) generate(z)
assert _rc == 900 & _N == 1 & c(k) == c(maxvar) - 1
capture pyconvertu text, to(iso3) generate(z)
assert _rc == 900 & _N == 1 & c(k) == c(maxvar) - 1
drop v1
capture pyconvertu text, to(iso3) generate(z) replace
assert _rc == 900 & _N == 1 & c(k) == c(maxvar) - 2 & text == "AF"
assert "`: type text'" == "str2"

* repeated values, a value with other padding or case, and truncated or         
* lengthened names: the first matching record wins, an unmatched                
* value keeps its own padding, and each value gives the result it gives alone   
* (cconv converts each distinct value once); cconv gives the same               
* results on every English name cut to 3 to 6 letters, also in lower case       
* and padded                                                                    
clear
input str8 field strL text strL ref
"iso3" "Atlantis"   "Atlantis"
"iso3" " Atlantis " " Atlantis "
"iso3" "Atlantis"   "Atlantis"
"iso3" "AF"         "AFG"
"iso3" " af"        "AFG"
"iso3" "Mozam"      "MOZ"
"iso3" "Turkme"     "TKM"
"iso3" "Tuvalux"    "TUV"
"iso3" "Mauritania, Islamic Republic of" "MRT"
"iso3" "Palau, Republic of" "PLW"
"iso3" "Nauru, Republic of" "NRU"
"iso3" "Equatorial Guinea, Republic of" "GNQ"
"iso3" "Liechtenstein, Principality of" "LIE"
"iso3" "Aruba, Kingdom of the Netherlands" "ABW"
"iso3" "Sub-Saharan Africa (excluding high income)" "Sub-Saharan Africa (excluding high income)"
"iso3" "Western Sahara" "ESH"
"iso3" "Západní Sahara" "ESH"
"iso3" "Litva" "LTU"
"iso3" "Austrálie" "AUS"
"iso3" "Utd. Kingdom" "GBR"
"iso3" "Guinea Bissau" "GNB"
"iso3" "Kingdom of the Netherlands" "NLD"
"iso3" "Saudi Arabia, Kingdom of" "SAU"
"iso3" "Litauen" "LTU"
"iso3" "Austràlia" "AUS"
"iso3" "Sahara Zachodnia" "ESH"
"iso3" "Ukingo wa Magharibi na Ukanda wa Gaza wa Palestina" "PSE"
"iso3" "Mozam"      "MOZ"
"iso3" "AF"         "AFG"
end
_cert_check
if `other' {
	clear
	quietly pyconvertu __classification, to(name_en) generate(name)
	quietly expand 4
	bysort name: generate strL text = usubstr(name, 1, 2 + _n)
	quietly expand 2, generate(dup)
	quietly replace text = " " + lower(text) + char(9) if dup
	quietly pyconvertu text, to(iso3) generate(x1)
	quietly cconv text, to(iso3) generate(x2)
	assert x1 == x2
}

* errors (no to(), no output option, not a variable or a keyword, an unknown    
* option, a file that does not exist, invalid JSON, a JSON object, a numeric    
* variable, and an existing variable); an error leaves the data unchanged,      
* __classification never reuses an earlier call, and names may be abbreviated   
clear
input strL text
"Czechia"
end
generate num = 1
tempfile none bad obj
file open fh using `"`bad'"', write text replace
file write fh `"[{"regex": "^a$", "iso3": "AAA""' _n
file close fh
file open fh using `"`obj'"', write text replace
file write fh `"{"regex": "^a$", "iso3": "AAA"}"' _n
file close fh
capture pyconvertu text, generate(x)
assert _rc == 198
capture pyconvertu text, to(iso3)
assert _rc == 198
capture pyconvertu __classification, to(iso3)
assert _rc == 198
capture pyconvertu nonexistent, to(iso3) print
assert _rc == 198
capture pyconvertu text, to(iso3) print nonexistent
assert _rc == 198
capture pyconvertu __info, nonexistent
assert _rc == 198
quietly pyconvertu tex, to(iso3) generate(x)
assert x == "CZE"
drop x
quietly datasignature
local sig `r(datasignature)'
foreach f in `none' `bad' `obj' {
	quietly pyconvertu __classification, to(iso3) print
	capture pyconvertu __classification, to(iso3) print from(`f')
	assert _rc == 7102
	capture pyconvertu __classification, to(iso3) generate(x) from(`f')
	assert _rc == 7102
	capture pyconvertu text, to(iso3) print from(`f')
	assert _rc == 7102
	capture pyconvertu text, to(iso3) generate(x) replace from(`f')
	assert _rc == 7102
	capture pyconvertu __info, from(`f')
	assert _rc == 7102
	quietly datasignature
	assert "`r(datasignature)'" == "`sig'" & _N == 1
	capture confirm new variable x
	assert _rc == 0
}
capture pyconvertu num, to(iso3) print
assert _rc == 109
capture pyconvertu text, to(iso3) generate(num)
assert _rc == 110
di as res _n "pyconvertu: all certification checks passed"
