# Every letter the mailbox can hold, as "From|what it says". {name} is the client's first name.
class_name MailBook
extends Resource

## Post addressed to one client, by client id.
@export var to_client: Dictionary = {}
## What a client writes to you once their home is finished, by client id.
@export var thanks: Dictionary = {}
## Post for the other clients, by their job: "Ada, the baker" gets the "baker" letters.
@export var by_job: Dictionary = {}
@export var junk: PackedStringArray = []
