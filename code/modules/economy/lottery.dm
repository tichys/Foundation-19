// Morale scratchcards: a small account-based lottery money sink. Scratch in-hand;
// it withdraws a fixed cost from the holder's ID account and rolls a weighted
// prize, depositing any winnings back to the same account.
#define LOTTERY_TICKET_COST 25

/obj/item/lottery_ticket
	name = "morale scratchcard"
	desc = "A Foundation morale scratchcard. Scratch it in-hand to reveal your prize. Each play costs 25 credits from your ID account."
	icon = 'icons/obj/bureaucracy.dmi'
	icon_state = "paper"
	w_class = ITEM_SIZE_SMALL
	/// Has this card been played already?
	var/scratched = FALSE
	/// The payout from this card, if any.
	var/prize = 0

/obj/item/lottery_ticket/attack_self(mob/user)
	if(!ishuman(user))
		to_chat(user, SPAN_WARNING("You fumble with \the [src]."))
		return
	if(scratched)
		if(prize > 0)
			to_chat(user, SPAN_NOTICE("This card is already scratched — it paid out [prize] [GLOB.using_map.local_currency_name]."))
		else
			to_chat(user, SPAN_NOTICE("This card is already scratched — it was a loser."))
		return

	var/mob/living/carbon/human/H = user
	var/obj/item/card/id/I = H.GetIdCard()
	var/datum/money_account/A = I ? get_account(I.associated_account_number) : null
	if(!A)
		to_chat(user, SPAN_WARNING("You need a registered ID account to play."))
		return
	if(A.get_balance() < LOTTERY_TICKET_COST)
		to_chat(user, SPAN_WARNING("You need at least [LOTTERY_TICKET_COST] [GLOB.using_map.local_currency_name] on your account to play."))
		return

	A.withdraw(LOTTERY_TICKET_COST, "Morale scratchcard", "lottery")

	var/roll = rand(1, 1000)
	prize = 0
	if(roll == 1000)
		prize = 5000
	else if(roll >= 990)
		prize = 500
	else if(roll >= 950)
		prize = 100
	else if(roll >= 850)
		prize = 25
	else if(roll >= 700)
		prize = 10
	scratched = TRUE

	if(prize > 0)
		A.deposit(prize, "Morale scratchcard winnings", "lottery")
		playsound(user, 'sounds/machines/twobeep.ogg', 40, 1)
		H.visible_message(
			SPAN_NOTICE("[H] scratches off a morale scratchcard and wins [prize] [GLOB.using_map.local_currency_name]!"),
			SPAN_NOTICE("You win [prize] [GLOB.using_map.local_currency_name]!"))
	else
		to_chat(user, SPAN_NOTICE("You scratch off the card... nothing. Better luck next time."))
