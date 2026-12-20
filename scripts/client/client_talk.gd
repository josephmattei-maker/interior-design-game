# What a client says at the door, and how they bargain over the fee. Words and numbers live in
# data/client_talk.tres.
class_name ClientTalk
extends Resource

## %s is the client's name, then their story.
@export var greeting := "Hello, I'm %s. %s"
## %s is the fee for a five star house.
@export var offer := "I can pay up to %s if you do it beautifully. Deal?"
@export var fair := "Fair? Let's say %s, then."
@export var accept := "Deal. %s it is. The lot is yours."
@export var counter := "That's steep. %s is the most I can do."
@export var refuse := "No, that's far too much. Another day, maybe."
@export var finished := "We love the house! Come in any time."
## What you can ask over the offer, as shares of it.
@export var asks: Array[float] = [1.15, 1.35]
## The most a client will go to, over their first offer: a base, and what adds to it.
@export var limit := 1.05
@export var per_job := 0.02
@export var most_from_jobs := 0.2
## A budget from this much on is open handed.
@export var rich_budget := 12000
@export var rich_extra := 0.1
@export var picky_extra := 0.15
## Some clients are softer than others, by up to this much.
@export var spread := 0.15


## The highest share of their first offer this client will pay.
func ceiling(brief: ClientBrief, jobs_done: int) -> float:
	var found := limit + minf(per_job * jobs_done, most_from_jobs)
	found += spread * float(String(brief.id).hash() % 100) / 100.0
	if brief.budget >= rich_budget:
		found += rich_extra
	if brief.pay_scale > 1.0:
		found += picky_extra
	return found
