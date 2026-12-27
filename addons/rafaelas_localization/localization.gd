extends Node
class_name Localization

#WARNING: MOST OF THESE COMMENTS WERE WRITTEN DURING THE INITIAL VERSION OF THE ADDON AND MAY BE OUTDATED	

# no static signals, so I have to do this:
class Updater:
	signal update()
static var updater:Updater=Updater.new()
static func connect_signal(function:Callable) -> void: updater.update.connect(function)
static func emit_update() -> void:updater.update.emit()
# this signal is emmited when the localization is loaded
# (so you can automatically update labels,buttons, etc whenever the language changes)

#you can change these if you want, I would recommend keeping the OPEN and CLOSE the same length
static var OPEN : String = "{{"
static var OPENL : int = 2 # I have these l variables, because I assume it would be more performant than to call .lenght() every time
static func set_open(open:String) -> void:
	OPEN = open
	OPENL = open.length()
static var CLOSE : String = "}}"
static var CLOSEL : int = 2 
static func set_close(close:String) -> void:
	CLOSE = close
	CLOSEL = close.length()
static var SPLIT : String = "::"
static var SPLITL : int= 2
static func set_split(split:String) -> void:
	SPLIT = split
	SPLITL = split.length()

static var USE_FALLBACK_SYSTEM = false
static var FALLBACK_LANGUAGE_ID = ""
static var CSV_IGNORE_EMPTY = true

static func load_dict(base : Dictionary, delta : Dictionary) -> Dictionary:
	for key in delta.keys():
		if base.has(key):
			if typeof(base[key]) == typeof(delta[key]):
				if typeof(base[key]) == TYPE_DICTIONARY:
					load_dict(base[key],delta[key])
				elif typeof(base[key]) == TYPE_ARRAY:
					base[key] = delta[key]
				else:
					base[key] = delta[key]
			else: base[key] = delta[key]
		else: base[key] = delta[key]
	return base

static func csv_line(line:String) -> Array:
	var r = []
	#thank you stack overflow: https://stackoverflow.com/questions/18144431/split-a-csv-where-some-entries-have-double-quotes
	var reg = RegEx.create_from_string('(?:^|,)(?=[^"]|(")?)"?((?(1)(?:[^"]|"")*|[^,"]*))"?(?=,|$)')
	for result in reg.search_all(line):
		var s = result.get_string()
		s = s.trim_prefix(",")
		s = s.trim_prefix('"')
		s = s.trim_prefix('\"')
		s = s.trim_suffix('"')
		s = s.replace('""','"')
		for i in [["\\n","\n"],["\\t","\t"]]:
			s = s.replace(i[0],i[1])
		r.append(s)
	return r
static func load_csv(lid,string:String):
	var lines = string.split("\n")
	var arr = []
	for line in lines:
		arr.append(csv_line(line))
	var top = arr.pop_front()
	var d = {}
	if !lid in top: return {}
	var p = top.find(lid)
	for line in arr:
		if line.size() == 1 or (CSV_IGNORE_EMPTY and line[p].is_empty()): continue
		recursive_set(line[0],d,line[p])
	return d

static var loc_data := {}
# you can set loc_data manually if you want,
# but there's this function here below where you can just inform the folders you localization files are located 
# and it will do it for you! (works with JSON and CSV files) (for CSV files you can ignore the id_key and loc_key arguments)
static func load_localization(lid : String,folders:=["res://localization/"],id_key:="id",loc_key:="loc") -> void: #lid = localization id / language id
	loc_data.clear()
	if USE_FALLBACK_SYSTEM and lid != FALLBACK_LANGUAGE_ID: _load_localization(FALLBACK_LANGUAGE_ID,folders,id_key,loc_key)
	_load_localization(lid,folders,id_key,loc_key)
	emit_update()
static func _load_localization(lid : String,folders:=["res://localization/"],id_key:="id",loc_key:="loc") -> void: #lid = localization id / language id
	for folder in folders:
		for f in DirAccess.get_files_at(folder):
			f = folder + f
			if f.ends_with(".json"):
				var d : Dictionary = JSON.parse_string(FileAccess.get_file_as_string(f))
				if d == null:
					push_error("unable to load localization file: %s" % f)
				if id_key.is_empty() or recursive_get(id_key,d) == lid:
					if loc_key.is_empty(): load_dict(loc_data,d)
					else: load_dict(loc_data,recursive_get(loc_key,d))
			elif f.ends_with(".csv"):
				load_dict(loc_data,load_csv(lid,FileAccess.get_file_as_string(f)))

#returns available localizatons in a {id:name} format
#example:
# {
# "en":"English",
# "pt":"Português",
# }
#by default assumes {"id":"en","name":"English"} format in JSON or 
#if you localization formats is like that, all you have to do is
#get_available_localizations(array of folders containing localization)
#or just get_available_localizations() if your localizations are all located at res://localization/
#if your format is something like {"data":{"language_id":"en","language_name":"English"}}
#then you would have to call:
#get_available_localizations(localization folders array,"data.language_id","data.language_name")
static func get_available_localizations(folders:Array[String]=["res://localization/"],id_key:String="id",name_key:String="name") -> Dictionary:
	var r = {}
	for folder in folders:
		for f in DirAccess.get_files_at(folder):
			f = folder + f
			if f.ends_with("json"):
				var d : Dictionary = JSON.parse_string(FileAccess.get_file_as_string(f))
				if d == null:
					push_error("unable to load localization file: %s" % f)
				var id = recursive_get(id_key,d)
				var lname = recursive_get(name_key,d)
				if r.has(id):
					if !lname == name_key:
						r[id] = lname
				else: r[id] = lname
			elif f.ends_with("csv"):
				var lines = FileAccess.get_file_as_string(f).split("\n")
				var name_line = null
				for line in lines:
					if line.replace('"',"").begins_with(name_key):
						name_line = csv_line(line)
						break
				if name_line == null: continue
				var top = csv_line(lines[0])
				top.remove_at(0)
				name_line.remove_at(0)
				for l in top.size():
					var id = top[l]
					var lname = name_line[l]
					if r.has(id):
						if !lname == name_key:
							r[id] = lname
					else: r[id] = lname
	return r

#hope you don't ever have to modify the 2 functions below (get_leng and post_split), they are hell
static func get_leng(text:String,start) -> int:
	var c = text.find(CLOSE,start)
	if c == -1: return -1
	var ns = text.find(OPEN,start)
	var open = text.countn(OPEN,start,c)
	if open > 0:
		var last_c = c
		while true:
			for i in open:
				c = text.find(CLOSE,c+CLOSEL)
			if c == -1: return -1
			open = text.countn(OPEN,last_c,c)
			last_c = c
			if open == 0: break
	return c - start
static func post_split(text:String) -> PackedStringArray:
	var array := PackedStringArray()
	var i = 0
	var splits = []
	for x in text.count(SPLIT):
		i = text.find(SPLIT,i)
		splits.append(i)
		i += SPLITL
	var sub = []
	i=0
	if OPEN in text:
		for n in text.count(OPEN):
			i = text.find(OPEN,i)
			if i == -1: break
			var v = Vector2i(i,0)
			i+=OPENL
			var leng = get_leng(text,i)
			if leng == -1: break
			i += leng
			v.y = i
			i += CLOSEL
			sub.append(v)
	for split in splits.duplicate():
		for v : Vector2i in sub:
			if split > v.x and split < v.y:
				splits.erase(split)
				break
	var last_split = 0
	splits.append(text.length())
	for split in splits:
		array.append(text.substr(last_split,split-last_split))
		last_split = split+SPLITL
	return array

#if you have a dict (let's it's name is d)
#and d = { "test_key":"test_value", "fruit":{"banana":"Banana"}}
#if you want to get test value you can just d.get("test_key") or even d["test_key"]
#but what if you want to get "Banana"?
#you can use recursive_get("fruit.banana",d)!!!
#recursive_get was made so you can organize you localization with sub dictionaries like
#{"ui":{
#	"main_menu":{
#		"button":{
#			"new_game":"Create New Game"
#		}
#	}
#}}
static func recursive_get(id : String, dict):
	var v = dict
	for i in id.split("."):
		var typev : int = typeof(v)
		v = v.get(int(i) if typev >= TYPE_ARRAY and typev <= TYPE_PACKED_VECTOR4_ARRAY else i)
		if v == null: return id
	return v
static func recursive_set(id, dict, val) -> void:
	var v = dict
	var s = id
	if s is String or s is StringName: s = s.split(".")
	var ls = s.size()-1
	var i : int = 0
	for k in s:
		if i == ls: 
			v[k] = val
		else:
			var nv = v.get(k)
			if nv == null:
				nv = {}
				v[k] = nv
			v = nv
		i+=1
static func recursive_has(id : String, dict):
	var v = dict
	for i in id.split("."):
		if !v.has(i): return false
		v = v[i]
		if v == null: return id.ends_with(i)
	return true
static var mget = []
#maybe get returns a different value depending on what the value begins with
# (if value is not a String it will just be returned)
# if it doesn't begin with anything special, then it will just return the value
static func maybe_get(value,dict:Dictionary,default=value):
	if !value is String: return value
	if value.begins_with("$"): return recursive_get(value.trim_prefix("$"),dict)
	if value.begins_with(OPEN): return Localization.process_text(value,dict)
	for m in mget:
		if value.begins_with(m[0]): return m[1].call(value.trim_prefix(m[0]),dict,default)
	return default
#here you can register custom mget functions
#example:
#register_mget("@",func(value,dict,default): 
#	return recursive_get(value,dict) if recursive_has(value,dict) else recursive_get(value,global_args)
#)
static func register_mget(begins_with:String,f:Callable) -> void:
	mget.append([begins_with,f])
#so here's what this is all about! Localization!
static func localize(id,args:={}) -> String:
	var text = recursive_get(id,loc_data)
	if text is Array: text = text.pick_random()
	return process_text(text,args)
#and this is where the text functions get processed!
#more on functions below!
static func process_text(text : String, args : Dictionary) -> String:
	while OPEN in text:
		var start = text.find(OPEN) + OPENL
		var leng = get_leng(text,start)
		if leng == -1: break
		var code = text.substr(start,leng)
		var value = from_code(code,args)
		text = text.left(start-OPENL) + value + text.right(text.length()-(start+leng+2))
	return text

# here below are the functions that get called by the from_code function
# if you write {{do_thing::argument1::argument2}} then the "do_thing" function will be called 
# (assuming there's a function with that name)
# you can use Localization.register_function(id,function) to add a function!
# functions take two parameters "post" and "args" (in that order)
# -----------------------------------------------------------------------
# post is everything past the first "::"
# so in {{do_thing::argument1::argument2}}, it would be "argument1::argument2"
# but how do you separate argument1 from argument2?
# you can call Localization.post_split(post)!
# why not just use post.split("::")? because with that you are unable to have functions inside functions!
# an example: {{do_thing::argument1::{{do_thing2::argument2}}}}
# the post = argument1::{{do_thing2::argument2}}
# post with post_split =  ["argument1","{{do_thing2::argument2}}"]
# post with normal split = ["argument1","{{do_thing2","argument2}}"]
# -----------------------------------------------------------------------
# args is global_args + whatever you put in the args when calling the localize function
# (you can call localize without informing the args parameter, in which case it will just be an empty dictionary)
static var f : Dictionary[StringName,Callable]= {
		"#" : func(post:String,args:Dictionary): # comment function
			return "",
		"%" : func(post:String,args:Dictionary):
			var s = post_split(post)
			var v = maybe_get(maybe_get(s[0],args),args)
			return s[1] % v if s.size() == 2 else "%s" % v,
		"bbcode" : func(post:String,args:Dictionary):
			var x := post_split(post)
			if (x[0].contains(" ") and !x[0].contains("=")) or (x[0].contains(" ") and x[0].find(" ") < x[0].find("=")):
				var x2 = x[0].split(" ")
				return "[%s %s]%s[/%s]" % [x2[0],maybe_get(x[0].trim_prefix(x2[0]+" "),args),x[1],x2[0]]
			var x2 := x[0].split("=")
			if x2.size() == 2: return "[%s=%s]%s[/%s]" % [x2[0],maybe_get(x2[1],args),x[1],x2[0]]
			return "[%s]%s[/%s]" % [x[0],x[1],x[0]],
		"b" : func(post:String,args:Dictionary):
			return "[b]%s[/b]" % maybe_get(post,args),
		"i" : func(post:String,args:Dictionary):
			return "[i]%s[/i]" % maybe_get(post,args),
		"u" : func(post:String,args:Dictionary):
			return "[u]%s[/u]" % maybe_get(post,args),
		"s" : func(post:String,args:Dictionary):
			return "[s]%s[/s]" % maybe_get(post,args),
		"cap" : func(post:String,args:Dictionary):
			return process_text(maybe_get(post,args),args).capitalize(),
		"compare" : func(post:String,args:Dictionary):
			var c = post_split(post)
			var v = maybe_get(c[0],args)
			var compare = maybe_get(c[2],args)
			if compare is String: c[2].to_float() if c[2].is_valid_float() else c[2].to_int() if c[2].is_valid_int() else c[2]
			var r = false
			match maybe_get(c[1],args):
				">": r = v > compare
				"<": r = v < compare
				">=": r = v >= compare
				"<=": r = v <= compare
				"==": r = v == compare
				"!=": r = v != compare
			if r: return c[3]
			return c[4] if c.size() == 5 else "",
		"if" : func(post:String,args:Dictionary):
			var x := post_split(post)
			var i = maybe_get(maybe_get(x[0],args),args)
			if i is String: i = i == "true"
			if bool(i): return x[1]
			return x[2] if x.size() == 3 else "",
		"has" : func(post:String,args:Dictionary):
			var x := post_split(post)
			if recursive_has(maybe_get(x[0],args),args): return x[1]
			return x[2] if x.size() == 3 else "",	
		"loc" : func(post:String,args:Dictionary):
			return localize(maybe_get(post,args),args),
		"locarr": func(post:String,args:Dictionary):
			var s = post_split(post)
			var loc_id = s[0]
			var g = s[1]
			var arr = maybe_get(g,args)
			var split
			if s.size() == 3:
				split = s[2]
			else:
				g = s[2]
				split = s[3]
			var t = ""
			if arr is Array:
				var size = arr.size()
				for i in size:
					if i != 0: t += split
					t += localize(loc_id,{g:arr[i],"args":args})
			return t,
		"locdict": func(post:String,args:Dictionary):
			var s = post_split(post)
			var loc_id = s[0]
			var dict = maybe_get(maybe_get(s[1],args),args)
			var n0 = s[2]
			var n1 = s[3]
			var split = s[4]
			var t = ""
			if dict is Dictionary:
				var i := 0
				for k in dict:
					if i != 0: t += split
					t += localize(loc_id,{n0:k,n1:dict[k],"args":args})
					i+=1
			return t,
		"locmap" : func(post:String,args:Dictionary):
			var s = post_split(post)
			var v = ""
			for a in s:
				var last = a==s[s.size()-1]
				v+= str(maybe_get(a,args))
				if !last: v+="."
			return localize(v,args),
		"quote" : func(post:String,args:Dictionary):
			return "\"%s\"" % post,
		"random" : func(post:String,args:Dictionary):
			var x = post_split(post)
			return Array(x).pick_random(),
		"range" : func(post:String,args:Dictionary):
			var x := post_split(post)
			var v = maybe_get(maybe_get(x[0],args),args)
			x.remove_at(0)
			for x2 in x:
				var y = x2.split("--")
				if y.size() == 1: return y[0]
				if v <= float(maybe_get(y[0],args)): return y[1]
			return "",
		"repeat" : func(post:String,args:Dictionary):
			var x := post_split(post)
			var a = int(maybe_get(x[0],args))
			return x[1].repeat(a),
		"map" : func(post:String,args:Dictionary):
			var x := post_split(post)
			var v = maybe_get(maybe_get(x[0],args),args)
			v = str(v)
			x.remove_at(0)
			for x2 in x:
				var y = x2.split("--")
				if y.size() == 1: return y[0]
				if v == str(maybe_get(y[0],args)): return y[1]
			return "",
		"arg" : func(post:String,args:Dictionary):
			var s = Localization.post_split(post)
			var a = s[0]
			var v 
			if s.size() > 2:
				s.remove_at(0)
				var g = s[0]
				s.remove_at(0)
				for i in s.size():
					g+=Localization.maybe_get(s[i],args)
				v = Localization.maybe_get(g,args)
			else: v = Localization.maybe_get(s[1],args)
			args[a] = v
			return ""
}
# remember to make sure you function takes the parameters post and args
static func register_function(id:StringName,function:Callable) -> void: f[id] = function
# if you don't want any of my premade functions, you can remove them all with this
static func clear_functions() -> void: f.clear()

static func from_code(code : String, args : Dictionary = {}) -> String:
	var divide : int = code.find(SPLIT)
	if divide == -1: return "%s" % maybe_get(code,args)
	var pre : String = code.substr(0,divide)
	divide += SPLITL
	var post : String = code.substr(divide, code.length()-divide)
	assert(f.has(pre),"ERROR: MISSING FUNCTION '%s'" % pre)
	return f[pre].call(post,args)
