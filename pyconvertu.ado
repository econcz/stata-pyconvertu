*! version 1.4.2  04dec2026  I I Bolotov
program def pyconvertu
	version 16.0
	/*
		pyconvertu converts a string variable into a classification with a JSON 
		mapping of regular expressions, matched in Python (re.I, no multiline   
		flag) on the NFC form of each value without outer whitespace; the first 
		matching record wins, and a value that matches nothing, or whose field  
		is null, is returned unchanged, as is an empty string (the missing      
		value of a string variable), which is never matched. A value that is    
		not a string is stored as its compact JSON text, with numbers as        
		written in the file, as cconv stores it. By default, ISO 3166-1 codes   
		and country names in English or French are converted into the codes or  
		the names in English, French, Czech, Russian, or Chinese.               
		__classification returns the values of one field, __info prints the     
		metadata and sources, and __dump writes the data in memory (headings    
		"Data", "Metadata", and "Sources" in the first variable) as json.dump() 
		does to the JSON file in to() (from() is still accepted in place of     
		to(), as in earlier versions) through a temporary file in its folder    
		that is renamed over it, so a failed write leaves the file unchanged,   
		but never to the bundled classification, which it does not need, and a  
		record cannot have a key "metadata" or "sources". The file must be      
		UTF-8 JSON (NaN and Infinity are refused); its path and the field in    
		to() reach Python through sfi.Macro, not as Python code, so any         
		character is allowed. The options, among them one new variable in       
		generate(), are checked and the result is computed before the data are  
		changed, so after an error they are left unchanged. The file holds the  
		records, each with a key "regex", then "metadata" and "sources":        
		[                                                                       
			{                                                                   
				"regex": "^(.*afgh.*|\\s*AFG\\s*|\\s*AF\\s*|\\s*004\\s*)$",     
				"iso3": "AFG",                  # classification A              
				"name_en": "Afghanistan"        # classification B, ...         
			},                                                                  
			...,                                                                
			{"metadata": {"iso3": "ISO 3166-1 alpha-3 code", ...}},             
			{"sources": ["[https://www.iso.org/obp/ui/#search](ISO 3166-1)"]}   
		]                                                                       

		Author: Ilya Bolotov, MBA, Ph.D.                                        
		Date: 20 July 2021                                                      
	*/
	syntax 																	///
	name(name=name) [, to(string) Generate(string) replace print			///
	from(string)]
	tempvar converted
	// import classification (the file in from(), if any, for __dump): the      
	// bundled one is looked up only where it is read, never for __dump         
	local file `"`from'"'
	cap confirm variable `name'
	if trim(`"`from'"') == "" & (! _rc | inlist("`name'",					///
	   "__classification", "__info")) {
		qui findfile `"pyconvertu_classification.json"'
		local from `"`r(fn)'"'
	}
	// convert the variable to classification                                   
	cap confirm variable `name'
	if ! _rc {
		unab name : `name'					// the full variable name
		/* check options for errors                                           */
		if trim(`"`to'"') == "" {			// check for missing options
			di as err "option to() required"
			exit 198
		}
		if trim(`"`replace'`generate'`print'"') == "" {
			di as err "must specify either generate, replace, or print option"
			exit 198
		}
		cap confirm string variable `name'
		if _rc {							// a numeric variable
			di as err "type mismatch"
			exit 109
		}
		if trim(`"`print'"') == "" & trim(`"`generate'"') != "" {
			confirm new variable `generate'
			if `: word count `generate'' > 1 {	// one new variable
				di as err "too many variables specified"
				exit 103
			}
		}
		/* ado + python: l is rebuilt by each call, err is its error, if any; */
		/* the file, the field, and the variable are read with sfi.Macro      */
		python: l = _cconv_try(_cconv, json_file=Macro.getLocal('from'),	///
		        to=Macro.getLocal('to'), text=Data.get(Macro.getLocal('name')))
		if "`errc'" != "" {
			di as err `"`macval(err)'"'
			exit `errc'
		}
		if trim(`"`print'"') == "" {		// store the converted variable
			cap noi {
				qui g `converted' = ""
				python: Data.store(Macro.getLocal('converted'), None, l)
				if trim(`"`generate'"') != "" {	// generate a new variable
					g `generate' = `converted'
				}
				if trim(`"`replace'"')  != "" {	// replace the existing one
					replace `name' = `converted'
				}
			}
			if _rc {						// an error: no new variable
				local rc = _rc
				if trim(`"`generate'"') != "" cap drop `generate'
				exit `rc'
			}
		}
		else {								// print only, one item per value
			python: print(', '.join(['\`"' + x + '"\'' for x in l or ['']]))
		}
		exit 0
	}
	// save classification to a variable                                        
	if trim(`"`name'"') == "__classification" {
		/* check options for errors                                           */
		if trim(`"`to'"') == "" {
			di as err "option to() required"
			exit 198
		}
		if trim(`"`generate'`print'"') == "" {
			di as err "must specify either generate or print option"
			exit 198
		}
		if trim(`"`print'"') == "" {
			confirm new variable `generate'
			if `: word count `generate'' > 1 {	// one new variable
				di as err "too many variables specified"
				exit 103
			}
		}
		/* ado + python: l is rebuilt by each call, err is its error, if any  */
		python: l = _cconv_try(_cconv_values,								///
		        json_file=Macro.getLocal('from'), to=Macro.getLocal('to'))
		if "`errc'" != "" {
			di as err `"`macval(err)'"'
			exit `errc'
		}
		if trim(`"`print'"') == "" {		// store the classification
			local N = _N
			cap noi {
				qui g `converted' = ""
				python: Data.addObs(max(len(l) - Data.getObsTotal(), 0))
				python: Data.store(Macro.getLocal('converted'),				///
				        list(range(len(l))), l)
				g `generate' = `converted'
			}
			if _rc {						// an error: no added observations
				local rc = _rc
				if _N > `N' qui drop in `=`N' + 1'/l
				exit `rc'
			}
		}
		else {								// print only
			python: print('\`"' + '"\' \`"'.join(l) + '"\'')
		}
		exit 0
	}
	// print metadata and sources                                               
	if trim(`"`name'"') == "__info" {
		/* ado + python: l is rebuilt by each call, err is its error, if any  */
		python: l = _cconv_try(_cconv, json_file=Macro.getLocal('from'),	///
		        info=True)
		if "`errc'" != "" {
			di as err `"`macval(err)'"'
			exit `errc'
		}
		python: print(f'\n'.join([str(_cconv_drop0(x))						///
		        for x in l if x is not None]))
		exit 0
	}
	// dump a classification from data to the json file in to() (or from())     
	if trim(`"`name'"') == "__dump" {
		/* check options for errors: to(), or from() as in earlier versions   */
		if trim(`"`to'"') != "" & trim(`"`file'"') != "" {
			di as err "options to() and from() may not be combined with __dump"
			exit 198
		}
		if trim(`"`to'`file'"') == "" {
			di as err "option to() required: the JSON file to write"
			exit 198
		}
		cap preserve
		qui ds, has(type numeric)
		if trim("`r(varlist)'") != "" {		// numbers to text
			qui tostring `r(varlist)', replace force
		}
		/* ado + python: sections are read, escaped and saved in Python, but  */
		/* never to the bundled classification, the file in bundle, through   */
		/* a temporary file in the same folder renamed over the file          */
		local file `"`to'`file'"'
		local bundle
		cap qui findfile `"pyconvertu_classification.json"'
		if ! _rc local bundle `"`r(fn)'"'
		python: l = _cconv_try(_cconv_dump,									///
		        json_file=Macro.getLocal('file'),							///
		        bundle=Macro.getLocal('bundle'))
		if "`errc'" != "" {
			di as err `"`macval(err)'"'
			exit `errc'
		}
		python: print(repr(l))
		exit 0
	}
	// or display error                                                         
	di as err 																///
	"must specify either a variable, __classification, __info, or __dump"
	exit 198
end

* Python 3 code ***********                                                     
version 16.0
python:
# Stata Function Interface
from sfi import Data, Macro
# Python Modules
import errno, os
from   os        import path
from   re        import compile, match, sub, Pattern, I, error as RegexError
from   typing    import Any
from   json      import load, dumps, JSONDecodeError
from   secrets   import token_hex
from   stat      import S_IMODE, S_ISDIR, S_ISLNK, S_ISREG
from   unicodedata import normalize

class ConvertuError(Exception):
    """
    Exception class for ConvertU-related errors; rc is the return code of
    the ado (7102, or 198 for an error in the data in memory).
    """
    def __init__(self, message="An error occurred in _cconv", code=None,
                 rc=7102):
        self.message = message
        self.code    = code
        self.rc      = rc
        if code is not None:
            full_message = "{} (Code: {})".format(message, code)
        else:
            full_message = message
        Exception.__init__(self, full_message)

class _JSONNumber:
    """
    A JSON number kept as written in the file, so that it is stored and
    printed as its JSON text, as cconv does (NaN and Infinity are refused).
    """
    __slots__ = ('text',)
    def __init__(self, text):
        self.text = text
    def __repr__(self):
        return self.text
    __str__ = __repr__

def _cconv_json(v):
    """
    Return v as compact JSON, as json.dumps(v, separators=(",", ":"),
    ensure_ascii=False) writes it, with numbers as written in the file.
    """
    if  isinstance(v, str):
        return dumps(v, ensure_ascii=False)
    if  isinstance(v, dict):
        return '{' + ','.join(dumps(k, ensure_ascii=False) + ':' +
                              _cconv_json(x) for k, x in v.items()) + '}'
    if  isinstance(v, list):
        return '[' + ','.join(_cconv_json(x) for x in v) + ']'
    if  v is True:
        return 'true'
    if  v is False:
        return 'false'
    if  v is None:
        return 'null'
    return str(v)                                      # a number as written

def _cconv_text(v):
    """
    Return the text stored for a value of a field: a string as it is and any
    other value as compact JSON (_cconv_json), as cconv stores them; U+0000,
    which Stata cannot store in most strings (sfi ends the text there), is
    dropped from a string, as in cconv (compact JSON keeps its escape), and
    a lone surrogate, which Stata cannot store, becomes U+FFFD, as in cconv.
    """
    t = v.replace('\x00', '') if isinstance(v, str) else _cconv_json(v)
    return sub('[' + chr(0xD800) + '-' + chr(0xDFFF) + ']', chr(0xFFFD), t)

def _cconv_drop0(v):
    """
    Return v with U+0000 dropped from its strings, keys excepted, for
    __info, as cconv drops it from the values it prints.
    """
    if  isinstance(v, str):
        return v.replace('\x00', '')
    if  isinstance(v, dict):
        return {k: _cconv_drop0(x) for k, x in v.items()}
    if  isinstance(v, list):
        return [_cconv_drop0(x) for x in v]
    return v

def _cconv(
    json_file=None, info=False, dump=False, to='', text=None,
    *args, **kwargs
):
    """
    Convert text into a target classification using a JSON mapping, or
    return mapping/metadata (info/dump modes). Text is matched as NFC
    without outer whitespace; text that matches nothing is returned as is,
    an empty string (Stata's missing value) is never matched, and a value
    that is not a string is returned as its JSON text. U+0000 is dropped
    from the patterns and the string values (_cconv_text()), as in cconv.
    NaN, Infinity, and -Infinity, which are not JSON, make the file invalid.
    """
    # retrieve the metadata/sources and classification
    json_file = path.expanduser(json_file)
    if  not path.isfile(json_file):
        raise ConvertuError(f"Classification file not found: {json_file}")
    def constant(token):                               # NaN, Infinity
        raise ConvertuError(
            f"Invalid JSON in {json_file}: {token} is not valid JSON")
    try:                                               # read from the file
        with open(json_file, encoding="utf-8") as f:
            data = load(f, parse_int=_JSONNumber, parse_float=_JSONNumber,
                        parse_constant=constant)
    except UnicodeDecodeError:
        raise ConvertuError(f"Invalid JSON in {json_file}: not valid UTF-8")
    except JSONDecodeError as e:
        raise ConvertuError(f"Invalid JSON in {json_file}: {e}")
    except OSError as e:
        raise ConvertuError(f"Unable to read {json_file}: {e}")
    if  not isinstance(data, list):
        raise ConvertuError("Mapping JSON must be a list of objects")
    metadata                             = [
        d for d in data
        if isinstance(d, dict) and ('metadata'     in d or
                                    'sources'      in d)
    ]
    classification: list[dict[str, Any]] = [
        d for d in data
        if isinstance(d, dict) and ('metadata' not in d and
                                    'sources'  not in d)
    ]

    # return metadata/sources or classification
    if  info:
        return metadata                                # return metadata
    if  dump:
        return classification                          # return classification

    # process arguments
    if   text is None:
        items: list[str] = []
        single_input = False
    elif isinstance(text, str):
        items = [text]
        single_input = True
    elif isinstance(text, list) and all(isinstance(s, str) for s in text):
        items = text
        single_input = False
    else:
        raise ConvertuError("text must be str, list[str], or None")

    # precompile regex patterns once
    compiled: list[tuple[Pattern[str], dict[str, Any]]] = []
    for r in classification:
        p = r.get('regex')
        if  isinstance(p, str):
            p = p.replace('\x00', '')                  # U+0000 dropped
        if  to in r and isinstance(p, str) and p:
            try:
                compiled.append((compile(p, I), r))
            except RegexError:
                continue
    if  items and not compiled:
        return text if single_input else items

    # convert compiled: match Unicode NFC (e + U+0301 as U+00E9) without
    # outer whitespace, as cconv does, and keep s for the unmatched case;
    # an empty string, the missing value of a string variable, is kept
    def convert_one(s: str) -> str:
        s = str(s)
        if  s == '':                                   # missing: unchanged
            return s
        t = normalize('NFC', s).strip()                # NFC, trimmed
        for p, r in compiled:
            if  p.search(t):
                val = r.get(to)
                return s if val is None else _cconv_text(val)
        return s                                       # return original  text

    result = [convert_one(s) for s in items]
    return result[0] if single_input else result

def _cconv_values(json_file=None, to='', *args, **kwargs):
    """
    Return the values of the field to of the records as text (_cconv_text),
    sorted, for __classification: records without the field and null values
    are skipped.
    """
    return sorted(_cconv_text(x) for x in
                  [d.get(to) for d in _cconv(json_file=json_file, dump=True)
                   if  to in d] if x is not None)

def _cconv_try(f, *args, **kwargs):
    """
    Call f(*args, **kwargs) for a branch of the ado and return its result. On
    an error, its message is stored in the local macro err of the ado, its
    return code (rc of a ConvertuError, otherwise 7102) in the local macro
    errc, and None is returned, so that the result of an earlier call is
    never reused.
    """
    Macro.setLocal('err', '')
    Macro.setLocal('errc', '')
    try:
        return f(*args, **kwargs)
    except Exception as e:
        Macro.setLocal('err', str(e) or type(e).__name__)
        Macro.setLocal('errc', str(getattr(e, 'rc', 7102)))
        return None

def _cconv_dump(json_file=None, bundle='', *args, **kwargs):
    """
    Dump a classification from data in memory to a JSON file. The sections
    "Data", "Metadata" and "Sources" start where the first variable begins
    with their heading, rows with an empty first variable are skipped, and
    entries are sorted and unique, as levelsof would make them. The objects
    are built in Python as the text of json.dump(..., indent=2), which
    escapes quotes and backslashes and has no macro length limit,
    c(macrolen), and saved with _cconv_save(). Before the file is opened, a
    record with a key "metadata" or "sources", which would be read as the
    metadata or the sources, is refused (r(198)), and so is the bundled
    classification, the file in bundle, as the file to write, also through
    another path to it (os.path.samefile() of the file that the path leads
    to, _cconv_target(), so a chain of links longer than the system follows
    is caught too).
    """
    names = [Data.getVarName(i) for i in range(Data.getVarCount())]
    rows  = list(zip(*[['' if v is None else str(v)
                        for v in Data.get(var=name)] for name in names]))
    start = [i for i, r in enumerate(rows)
             if match(r'\s*(Data|Meta|Sources)', r[0])]
    data  = []
    for i, j in zip(start, start[1:] + [len(rows)]):
        sec = [r for r in rows[i:j] if r[0] != '']     # skip empty rows
        if   match(r'\s*Data',    sec[0][0]):          # Data (classification)
            keys = sec[1] if len(sec) > 1 else ()
            if  sec[2:] and {'metadata', 'sources'} & set(keys):
                raise ConvertuError('a record cannot have a {0}metadata{0} '
                                    'or {0}sources{0} key'.format(chr(96)),
                                    rc=198)
            recs = {'{' + ', '.join('"' + k + '": "' + v + '"'
                                    for k, v in zip(keys, r)) + '}': r
                    for r in sec[2:]}
            for s in sorted(recs):
                d = {}
                for k, v in zip(keys, recs[s]):
                    d[k] = v                           # last duplicate wins
                data.append(d)
        elif match(r'\s*Meta',    sec[0][0]):          # Metadata
            meta = {'"' + r[0] + '": "' + (r[1:2] or ('',))[0] + '"':
                    (r[0], (r[1:2] or ('',))[0]) for r in sec[1:]}
            d = {}
            for s in sorted(meta):
                d[meta[s][0]] = meta[s][1]             # last duplicate wins
            data.append({'metadata': d})
        elif match(r'\s*Sources', sec[0][0]):          # Sources
            data.append({'sources': sorted({
                '[' + (r[1:2] or ('',))[0] + '](' + r[0] + ')'
                for r in sec[1:]})})
    json_file = path.expanduser(json_file)
    bundle    = path.expanduser(bundle or '')
    try:                                               # the bundled file?
        same  = bundle != '' and path.samefile(_cconv_target(json_file)[0],
                                               bundle)
    except OSError:                                    # e.g., no such file
        same  = False
    if  same:
        raise ConvertuError(f"Unable to write to {json_file}: it is the "
                            "bundled classification of pyconvertu")
    _cconv_save(json_file, dumps(data, ensure_ascii=False, indent=2))
    return json_file

def _cconv_devdir(p):
    """
    Return True if the folder that holds p has a real path (strict: the
    folder exists) in /dev/ or /proc/, e.g., /dev for /dev/stdout or
    /proc/<pid>/fd for /proc/self/fd/1, whose links lead to open files or
    pipes; /dev/.. is /, so /dev/../tmp/x.json is not in /dev/.
    """
    folder = path.dirname(p) or os.curdir
    try:
        real = path.realpath(folder, strict=True)
    except TypeError:                                  # Python 3.9 or older
        real = path.realpath(folder)
    except OSError:                                    # e.g., no such folder
        return False
    return real in ('/dev', '/proc') or real.startswith(('/dev/', '/proc/'))

def _cconv_target(json_file):
    """
    Return the path that json_file leads to and whether it is written
    directly. A symbolic link is followed one link at a time, its text
    replacing the path if absolute or joined to the folder of the link if
    relative, as text, without normalization (".." and a trailing "/" are
    left to the system, which decides, e.g., that absent/../file does not
    exist when absent does not); a path that is still a link after 40 links
    raises ELOOP, and one that cannot be examined is returned as it is. The
    links are not followed from a path in a device folder (_cconv_devdir(),
    checked for the path as given and after every link), e.g., /dev/stdout:
    that path is written directly.
    """
    dest = json_file
    for hop in range(41):
        if  _cconv_devdir(dest):                       # e.g., /dev/stdout:
            return dest, True                          # written directly
        try:
            if  not S_ISLNK(os.lstat(dest).st_mode):
                return dest, False                     # not a link
        except OSError:                                # e.g., no such file
            return dest, False
        if  hop < 40:                                  # the text of the link
            dest = path.join(path.dirname(dest), os.readlink(dest))
    raise OSError(errno.ELOOP, os.strerror(errno.ELOOP))

def _cconv_save(json_file, text):
    """
    Write text to json_file as a whole or not at all: into a new temporary
    file, .<first 50 characters of the name>.<random>.tmp, in the folder of
    the file that json_file leads to (_cconv_target(): a symbolic link is
    written through and stays a link), renamed over it with os.replace().
    The path is used as the system reads it, so a path that ends in "/" or
    leads through a missing folder, e.g., a link to absent/../file, fails.
    An existing file that cannot be written, e.g., a read-only one, is
    refused, as by open(), and so is a folder. When an existing file is
    replaced, the temporary file is created owner-only (0600) and gets the
    permission bits of the file after it is written and closed; for a new
    file, it is created with 0666 less the umask, its final mode. After any
    error the temporary file is removed, the file is left as it was (or
    absent), and "Unable to write to <path>: <reason>" is raised, the
    reason naming the folder if no file can be made in it. A path in a
    device folder, e.g., /dev/stdout, also through a link, and an existing
    file that is neither a regular file nor a folder, e.g., a named pipe,
    which cannot be replaced, are written directly.
    """
    tmp = ''
    where = json_file
    try:
        text.encode('utf-8')                           # text that can be saved
        dest, direct = _cconv_target(json_file)        # a link: its target
        if  direct:                                    # e.g., /dev/stdout:
            with open(dest, 'wb') as f:                # written directly
                f.write(text.encode('utf-8'))
            return
        folder, name = path.split(dest)
        if  not name:                                  # "" or a trailing "/":
            os.stat(dest)                              # the system's reason,
            raise OSError(errno.EISDIR, os.strerror(errno.EISDIR))  # a folder
        try:
            st = os.stat(dest)
        except OSError:                                # e.g., a new file
            st = None
        mode = None
        if  st is not None:
            if  S_ISDIR(st.st_mode):
                raise OSError(errno.EISDIR, os.strerror(errno.EISDIR))
            if  not S_ISREG(st.st_mode):               # a device or a pipe:
                with open(dest, 'wb') as f:
                    f.write(text.encode('utf-8'))      # written directly
                return
            open(dest, 'ab').close()                   # refused if read-only
            mode = S_IMODE(st.st_mode)
        where = path.join(os.getcwd(), folder) if folder else os.getcwd()
        while not tmp:                                 # a new temporary file
            t = path.join(folder, '.' + name[:50] + '.' + token_hex(4) +
                          '.tmp')
            try:                                       # 0600 if it replaces
                fd  = os.open(t, os.O_WRONLY | os.O_CREAT | os.O_EXCL,
                              0o666 if mode is None else 0o600)
                tmp = t
            except FileExistsError:
                continue
        where = json_file
        with os.fdopen(fd, 'w', encoding='utf-8') as f:
            f.write(text)                              # written and closed
        if  mode is not None:
            os.chmod(tmp, mode)                        # then the file's bits
        os.replace(tmp, dest)
        tmp = ''
    except Exception as e:
        if  isinstance(e, OSError) and e.errno:        # the path, not tmp
            e = OSError(e.errno, e.strerror, where)
        raise ConvertuError(f"Unable to write to {json_file}: "
                            f"{str(e) or type(e).__name__}")
    finally:
        if  tmp:                                       # after an error
            try:
                os.remove(tmp)
            except OSError:
                pass
end
