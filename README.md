# Rafaela's Localization System

In most of my Godot projects through the years I have used variations of the same Localization system.
So I thought, "If I'm gonna put this in all of my projects, wouldn't it be easier to just make it an Addon?"

This is my first ever Addon, so feedback is very appreciated! (Please be kind, though!)

There are comments on the code explaining how it works and an example in the demo folder (you can try it on the web, here: https://rafaelaoverflow.github.io/localization_addon_example.html) , but here's an overview:


## Localization

<details><summary><h3>Loading Localization Data</h3></summary> 

You can set the localization data manually

	Localization.loc_data = {localization data inside here}

Or use the very handy Localization.load_localization method! It works for both JSON and CSV files!

	Localization.load_localization(language id, array of folders where localization is located (default = ["res://localization/"]))
<details><summary><h4>JSON</h4></summary> 
By default it will expect a format like this:

	{
		"id":language id here,
		"loc":{
			localization data here
		}
	}
But what if your files are organized like this?

	{
		"info":{
			"id":language id here
		}
		"data":{
			localization data
		}
	}
Then you can: 

	Localization.load_localization(language id, array with localizations folder, "info.id","data")

However, what if instead of having the language id in your localization file, each language has a folder? And also the files are like this?

	{
		localization data
	}
Then you should:

	Localization.load_localization("",\[localization folder of the language you want\],"","")
</details>
<details><summary><h4>CSV</h4></summary> 
By default it will expect a format like this:

	| keys                | en        | pt            |
	|---------------------|-----------|---------------|
	| name                | English   | Português     |

Important to note that, different from the JSON, it doesn't matter what you put in the loc_key parameter of the load_localization function, since the first line will always be used for the language ids. You are still able to change the name_key parameter in the get_available_localization functions though.

An example:

	| keys                       | en                          | pt                                |
	|----------------------------|-----------------------------|-----------------------------------|
	| name                       | English                     | Português                         |
	| ui.main_menu.new_game      | New Game                    | Novo Jogo                         |
	| ui.main_menu.load_game     | Load Game                   | Carregar Jogo                     |
	| ui.pause_menu.quit_to_main | Quit to Main Menu           | Voltar ao Menu Principal          |
	| dialogue.tutorial.0        | Hi! You can press A to Jump | Oi! Tu podes apertar A para pular |

You may have noticed the periods in some of the localization keys, you can use those to insert them into dictionaries when it gets loaded. The way loc_data would end up with the aforementioned example would be (assuming English is the selected language):

	{
		"ui" : {
			"main_menu" : {
				"new_game" : "New Game",
				"load_game" : "Load Game"
			},
			"pause_menu" : {
				"quit_to_main" : "Quit to Main Menu"
			},

		},
		"dialogue" : {
			"tutorial" : {
				"0" : "Hi! You can press A to Jump"
			}
		}
	}

</details>
</details>
<details><summary><h3>Localization.localize</h3></summary>

Here is where the magic happens.

You can call with just the id: 

	Localization.localize("ui.main_menu.button.new_game")
Or with arguments as well: 

	Localization.localize("ui.hud.health_display",{"hp":50})

Let's say your localization data is like this:

	{
		"nothing":"nothing"
		"show_number":"{{$number}}",
		"animal":"{{locmap::animal_map::animal}}"
		"animal_map":{
			"cow":"cow",
			"sheep":"sheep"
		}
	}
Then:

	Localization.localize("nothing") -> "nothing"
	Localization.localize("show_number",{"number":5}) -> "5"
	Localization.localize("animal",{"animal":"cow"}) -> "cow"
</details>
<details><summary><h3>Auto Update Localization</h3></summary>

When you use Localization.load_localization, after it finishes it calls Localization.emit_update() which emits a signal.
You can connect a function to the signal with Localization.connect_signal(function).

So you could have a script like this:

	extends Control

	@onready var new_game_button = $VBoxContainer/NewGameButton

	func _ready():
		Localization.connect_signal(update_localization)

	func update_localization() -> void:
		new_game_button.text = Localization.localize("ui.main_menu.")
And it will automatically update when the language is changed!
You can also manually call Localization.emit_update() any time you want!

You can also use the Localizer node. More about it on its own section!

</details>
<details><summary><h3>Text Functions</h3></summary>

Here's the most fun part!
You already seem some ("%" and "locmap") at the Localization.localize section.
Basically, when you call localize, it doesn't return the raw localization text, it processes it first.
During processing it replaces your functions with its return.
A function starts with "{{" and ends with "}}" and you can even have functions inside functions!

	Localization.process_text("{{bbcode::font_size=50::{{bbcode::color=red::test}}}}") -> "[font_size=50][color=red]test[/color][/font_size]"
A function's arguments are split with "::"

if you don't like "{{", "::" and "}}", then you can:

	Localization.set_open(replacement for "{{")
	Localization.set_close(replacement for "}}")
	Localization.set_split(replacement for "::")

You can add your own functions if you want (you can see how in the section after this one).
Here are the functions that come with the addon:

#### \#
This always returns an empty string ("")
So you can use it to write comments on the text:

	"test blah blah {{#::nobody will be able to see this}}blah" -> "test blah blah blah"
	"Hi! Press A to jump!{{#::TODO: make tutorial dialogue more subtle}}" -> "Hi! Press A to jump!"

#### %

	args = {"value":5.5}
	"{{%::$value}}" -> "%s" % value -> "5.5" (you can do {{$value}} for the same result)
	"{{%::$value::%d}}" -> "%d" % value -> "5"

#### bbcode
(Remember to enable BBCode on the RichTextLabel)

	"{{bbcode::b::test}}" -> "[b]test[/b]" (same result as using {{b::test}})
	"{{bbcode::color=red::test}}" -> "[color=red]test[/color]"
	args = {"size":30}
	"{{bbcode::font_size=$size::test}}" -> "[font_size=30]test[/font_size]"
#### b, i, u and s

b makes text **bold**

	"{{b::text}}" -> "[b]text[/b]"
i makes text *italic*

	"{{i::text}}" -> "[i]text[/i]"
u makes text <u>underlined</u>

	"{{u::text}}" -> "[u]text[/u]"
s makes text ~~strikethrough~~

	"{{s::text}}" -> "[s]text[/s]"

#### cap
Capitalizes

	"{{cap::test}}" -> "Test"

#### compare

	args = {"value":5}
	"{{compare::$value::==::5::Yes::No}}" -> "Yes"
	"{{compare::$value::==::6::Yes::No}}" -> "No"
	"{{compare::$value::!=::5::Yes::No}}" -> "No"
	"{{compare::$value::!=::6::Yes::No}}" -> "Yes"
	"{{compare::$value::>=::5::Yes::No}}" -> "Yes"
	"{{compare::$value::>=::6::Yes::No}}" -> "No"
	"{{compare::$value::>::5::Yes::No}}" -> "No"
	"{{compare::$value::>::4::Yes::No}}" -> "Yes"
	"{{compare::$value::<=::5::Yes::No}}" -> "Yes"
	"{{compare::$value::<=::4::Yes::No}}" -> "No"
	"{{compare::$value::<::5::Yes::No}}" -> "No"
	"{{compare::$value::<::6::Yes::No}}" -> "Yes"

#### if

	args = {"value":true}
	"{{if::$value::Yes}}" -> "Yes"
	"{{if::$value::Yes::No}}" -> "Yes"
	args = {"value":false}
	"{{if::$value::Yes}}" -> ""
	"{{if::$value::Yes::No}}" -> "No"

#### has

	args = {"dict":{"value":67}}
	"{{has::dict.value::Yes}}" -> "Yes"
	"{{has::dict.value::Yes::No}}" -> "Yes"
	args = {"dict":{"not_the_value":67}}
	"{{has::dict.value::Yes}}" -> ""
	"{{has::dict.value::Yes::No}}" -> "No"

#### loc

	loc_data = {
		"thing": "the thing"
		"things":{
			"0":"thing 0",
			"1":"thing 1",
			"%":"thing {{%::thing}}"
		}
	}
	"{{loc::thing}}" -> localizes thing -> "the thing"
	"{{loc::things.0}}" -> localizes things.0 -> "thing 0"
	args = {"loc_id":"things.%","thing":5}
	"{{loc::$loc_id}}" -> localizes things.% -> "thing {{%::thing}}" -> "thing 5"

#### locmap

	loc_data = {
		"animal_map":{
			"cow":"The Cow",
			"sheep":"The Sheep"
		}
	}
	args = {"animal":"cow"}
	"{{locmap::animal_map::$animal}}" -> localizes animal_map.cow -> "The Cow"
	loc_data = {
		"cow":{
			"sound":"moo"
		},
		"sheep":{
			"sound":"bah"
		}
	}
	args = {"animal":"cow"}
	"{{locmap::$animal::sound}}" -> localizes cow.sound -> "moo"
	loc_data = {
		"animal_map" : {
			"cow":{
				"sound":"moo"
			},
			"sheep":{
				"sound":"bah"
			}
		}
	}
	args = {"animal":"cow"}
	"{{locmap::animal_map::$animal::sound}}" -> localizes animal_map.cow.sound -> "moo"

#### locarr

	loc_data = {
		"person_desc": "Name: {{$person.name}} | Age: {{$person.age}}" 
	}
	args = {
		"people" = [
			{"name":"John","age":20},
			{"name":"Rafaela","age":22}
		]
	}
	"{{locarr::person_desc::$people::person::\n}}" -> "Name: John | Age: 20\nName: Rafaela | Age: 22"

#### locdict

	loc_data = {
		"person_desc": "Name: {{$name}} | Age: {{$age}}" 
	}
	args = {
		"people" = {
			"John":20,
			"Rafaela":22
		}
	}
	"{{locdict::person_desc::$people::name::age::\n}}" -> "Name: John | Age: 20\nName: Rafaela | Age: 22"

#### map

	args = {"animal":"cow"}
	"{{map::$animal::cow--moo::chicken--noise chicken makes}}" -> "moo"

#### quote

	"{{quote::test}}" -> "\"test\""

#### random

	"{{random::Italy::France::Türkiye}}" -> could be any of these: "Italy", "France" or "Türkiye"

#### range

	args = {"value":50}
	"{{range::$value::20--A::40--B::50--C::60--D::E}}" -> "C"
	args = {"value":51}
	"{{range::$value::20--A::40--B::50--C::60--D::E}}" -> "D"
	args = {"value":61}
	"{{range::$value::20--A::40--B::50--C::60--D::E}}" -> "E"
	args = {"value":0}
	"{{range::$value::20--A::40--B::50--C::60--D::E}}" -> "A"

#### arg

Potentially one of the most powerful text functions, though it doesn't affect the text directly, instead it adds (or replaces) values to the arguments dictionary which can then be used by other text functions. Example:

	args = {"amount":5}
	"{{arg::plural::{{map::$amount::1--false::true}}}}There {{if::$plural::were::was}} {{$amount}} car{{if::$plural::s}} sold." -> "There were 5 cars."
	args = {"amount":1}
	"{{arg::plural::{{map::$amount::1--false::true}}}}There {{if::$plural::were::was}} {{$amount}} car{{if::$plural::s}} sold." -> "There was 1 car."

</details>
<details><summary><h3>Adding Custom Functions</h3></summary>

You can use Localization.register_function to add a custom function.

	Localization.register_function(function id, function)

It's important to remember that the function always takes two parameters: post and args
Post is everything after the first split ("::") so the post of "{{bbcode::font_size=50::text}}", would be "font_size=50::text"
Args is the arguments you used when calling Localization.localize plus the global arguments

	Localization.localize(localization id, dictionary containing the arguments (AKA args) here)
	(Doing Localization.localize(localization id) is the same as Localization.localize(localization id, {}))

To add a global argument you can:

	Localization.add_global_arg(argument id, argument)

#### RECURSIVE GET AND MAYBE GET

Let's say we want to make a function that returns PI multiplied by a value:

	Localization.register_function("pitimes", func(post,args):
		return "%s" % (PI*post.to_float())
	)
	Localization.process_text("{{pitimes::5}}") -> "15.708"
But what if we want to get the value from an argument?

	Localization.register_function("pitimes", func(post,args):
		post = Localization.recursive_get(post,args)
		if post is String: post = post.to_float()
		return "%s" % (PI*post)
	)
Why recursive_get instead of simply args.get(post)?

	with normal get you can only do this:
	Localization.process_text("{{pitimes::value}}",{"value":5}) -> "15.708"
	with recursive_get you can also do this:
	Localization.process_text("{{pitimes::test.value}}",{"test":{"value":5}}) -> "15.708"
Okay, but what if sometimes I want to get the value from an argument and sometimes just get a value I wrote?

	Localization.register_function("pitimes", func(post,args):
		post = Localization.maybe_get(post,args)
		if post is String: post = post.to_float()
		return "%s" % (PI*post)
	)
	Localization.process_text("{{pitimes::5}}") -> "15.708"
	Localization.process_text("{{pitimes::$value}}",{"value":5}) -> "15.708"
	Localization.process_text("{{pitimes::$test.value}}",{"test":{"value":5}}) -> "15.708"
(It is recommended to always use maybe_get instead of recursive_get for your function, for the sake of standardization)

#### POST SPLITTING

Let's say you want a function that repeats something a certain amount of times:

	Localization.register_function("repeat",func(post,args):
		var x = Localization.post_split(post)
		var text = Localization.maybe_get(x[0],args)
		var amount = Localization.maybe_get(x[1],args)
		if amount is String: amount = amount.to_int()
		return text[0].repeat(amount)
	)
	Localization.process_text("{{repeat::test::2}}") -> "testtest"
	Localization.process_text("{{repeat::$0::$1}}",{"0":"test","1":2}) -> "testtest"
	Localization.process_text("{{repeat::{{pitimes::5}}::2}}") -> "15.70815.708"
Now, why didn't I use the default split function?

	"{{repeat::{{pitimes::5}}::2}}" -> post = {{pitimes::5}}::2
	post.split(Localization.SPLIT) -> ["{{pitimes",    "5}}",    "2"] WRONG, BREAKS THINGS
	Localization.post_split(post) -> ["{{pitimes::5}}",    "2"] CORRECT, WORKS PERFECTLY

#### Recommendation

I would recommend you register functions before loading localization if you don't want a bunch of ERROR: MISSING FUNCTION on your games text!
You could do something like this:

	func _ready() -> void:
		initialize_localization()

	func initialize_localization() -> void:
		Localization.register_function(id, function)
		Localization.register_function(id2, function2)
		Localization.register_function(id3, function3)
		Localization.register_function(id4, function4)
		Localization.register_function(id5, function5)
		Localization.add_global_arg("main",self)
		Localization.load_localization(language_id)

</details>

## 
<details><summary><h2>Localizer</h2></summary>

A simple node that automatically updates the localization of nodes, and an editor dock to make its use simpler.

#### Using The Localizer Node Through the Editor Dock

You will notice a button labeled "Localizer" on your editor, among buttons such as "Output", "Debugger", "Shader Editor", etc.

Once you press the Localizer button it will open the Localizer Dock, which will have a button to add a Localizer node if your scene doesn't have one (the Localizer node must be a child of the scene's root for it to be detected).

If you have a Localizer node, it will show a plus button, which you can press to add new localization targets (nodes). Once you add a node to the targets, it will show up in the dock, with spaces to set which property of the node will be getting localized and the localization's id.

So, for example, you may have a NewGameButton node, which you target, and set the property to "text" and the localization id to "ui.main_menu.new_game". It doesn't end here though, you can actually localize multiple properties!

By pressing the "Add Property" button, you will be able to have more properties be localized (such as have a button with both its "text" and "tooltip_text" properties localized!).

If you don't want a property to be localize anymore, you can use the "Remove" button beside the property. Or if you want a node to no longer be localized, you can press the "Remove" below the node's name.

![Localizer Dock Example Image](./localizer_dock_example.png)

#### Using The Localizar Manually (unnecessary)

	It exports a dictionary where the keys are nodes and the values are PackedStringArrays.

	Let's say you have a button. You have localization for its "text" variable and for its "tooltip_text" variable.
	The id of the text localization is "ui.button" and the id of the tooltip_text localization is "ui.tooltip.button".
	Then you: 

	-Add a Localizer node to the scene

	-Add the button as a key

	-Then you insert in the array "text", "ui.button", "tooltip_text" and "ui.tooltip.button" (it's always the name of a variable followed by a localization id)

	-It is done (don't forget to press "Add Key/Value Pair")

</details>

## 
<details><summary><h2>FAQ</h2></summary>

#### Why use this over the default Godot Localization System?
I can see a few reasons:

-The "text function feature"

-If you use JSON, you can organize your localization data with sub dictionaries, example:

	{
		"ui":{
			"main_menu":{
				"button": {
					"new_game":"New Game"
				},
				"title":"Game Title"
			}
		},
		"dialogue":{
			"john":{
				"first_time_meeting":{
					"0":"I don't think I've seen you before, who are you?"
				}
			}
		},
		etc.
	}

	You can get the localization in sub dictionaries by using "."
	In this case, this: Localization.localize("ui.main_menu.button.new_game")
	Would return: "New Game"

-If you prefer using JSON files, this Addon was initially made with JSON in mind! However, it now also fully supports CSV! If using any other format, you will have to make your own function to load the localization data (because Localization.load_localization expects files to be in either a JSON or a CSV format), more info about this on the "Loading Localization Data" section!


</details>

##

<br>
<br>
